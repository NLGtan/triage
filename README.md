# 📧 Triage — Work Email Notifier (Flutter + n8n + AI)

**Triage** is a focused email notification and management application designed to help professionals handle work emails efficiently. It combines an n8n webhook system with an **on-device AI analyzer** to automatically filter, summarize, and prioritize your incoming communications without ever opening your main inbox.

---

## 🚀 Purpose of the App

The goal of Triage is to reduce inbox anxiety and distractions. By delegating the initial sorting of emails to n8n and an on-device AI agent (**OpenRouter / GPT-4o-mini**), Triage acts as a highly-curated, secondary inbox. It guarantees that when your phone buzzes, it's an actionable item, allowing you to handle it immediately (Reply/Delete/Mark as Read) and get back to what you were doing.

---

## 🛠️ Tech Stack

- **Frontend Core**: [Flutter](https://flutter.dev/) (Dart)
- **UI/UX**: Minimalist **Light Theme**, [Sora](https://fonts.google.com/specimen/Sora) typography via `google_fonts`, custom Cupertino-style transition animations.
- **Backend & Orchestration**: [n8n](https://n8n.io/) (handles Gmail polling and webhooks).
- **On-Device AI**: OpenRouter API (`gpt-4o-mini`) via the local `AIAnalyzerService`.
- **Push Notifications**: Firebase Cloud Messaging (`firebase_messaging`), `flutter_local_notifications`.
- **Storage**: `shared_preferences` (for caching notification history locally and holding the AI API key).
- **Networking**: `http` (for triggering n8n webhook interactions and AI API calls).

---

## ✨ Features

- **On-Device AI Triage**: Every incoming notification silently wakes the app in the background, pings OpenRouter (GPT-4o-mini), and automatically assigns an **actionable summary**, a **priority level** (High, Normal, Low), and a contextual **subcategory** (e.g., HR, Bank, Invoice).
- **Advanced UI/UX**: Distinct category badges, priority colors, and smoothly animated swipe-to-delete cards with instant **UNDO** functionality. Fluid animated filter pills allow instantaneous sorting by category.
- **Quick Actions**: Reply to, delete, or mark emails as read directly from the app using responsive swipe gestures and a dedicated detail screen.
- **Direct Integration**: Tapping **Send Reply** or **Delete** makes a direct HTTP POST request to an n8n webhook, which securely executes the corresponding action in Gmail.
- **Instant Launch**: Features a dedicated **Splash Screen** that handles all initialization tasks in the background for a lightning-fast first-frame experience.
- **Local History**: Retains a local cache of your notifications, sorted flawlessly by active priority and time received.

---

## 🏗️ Architecture

```text
Gmail → n8n (Polls & Triggers) → FCM Push (Background data) → Your Phone App
                                                                     ↓
                                          App runs OpenRouter AI Analysis
                                                                     ↓
                                       Displays local Push Notification
                                                                     ↓
                Tap Reply/Delete/Read → n8n Webhook → Gmail (via n8n)
```

---

## ⚙️ STEP 1 — Firebase Setup

### 1.1 Create a Firebase Project

1. Go to https://console.firebase.google.com
2. Click **Add project** → name it `email-notifier`
3. Disable Google Analytics (optional) → **Create project**

### 1.2 Add Android App to Firebase

1. Click the **Android** icon
2. Package name: `com.example.email_notifier`
3. App nickname: `Work Inbox`
4. Click **Register app**
5. Download `google-services.json`
6. Place it in: `android/app/google-services.json`

### 1.3 Get FCM Server Key

1. In Firebase Console → **Project Settings** (gear icon)
2. Go to **Cloud Messaging** tab
3. Under **Cloud Messaging API (Legacy)** → enable it if needed
4. Copy the **Server Key** → this is your `FCM_SERVER_KEY`

---

## ⚙️ STEP 2 — Flutter Setup

### 2.1 Install Flutter CLI tools

```bash
dart pub global activate flutterfire_cli
```

### 2.2 Configure Firebase in Flutter

```bash
cd email_notifier
# Ensure you are logged in: firebase login
flutterfire configure
```

- Select your Firebase project
- Select Android only
- This auto-generates `lib/firebase_options.dart` ✅

### 2.3 Set OpenRouter API Key

1. Open the app.
2. Tap the `Settings` icon in the top right corner.
3. Paste your OpenRouter API key (get one free at openrouter.ai).

### 2.4 Install dependencies & run

```bash
flutter pub get
# Clean build if necessary
flutter clean
flutter run
```

### 2.5 Get your FCM Device Token

- Open the app → Tap the Key `🗝️` icon in the AppBar to copy your Device Token.

---

## ⚙️ STEP 3 — n8n Setup

### 3.1 Import the workflow

- Import `n8n_workflow_fcm_v1.json` into n8n.

### 3.2 Set Environment Variables in n8n

Go to **Settings → Environment Variables** and add:

| Variable           | Value                                  |
| ------------------ | -------------------------------------- |
| `FCM_SERVER_KEY`   | Your Firebase Server Key from Step 1.3 |
| `FCM_DEVICE_TOKEN` | Your app's FCM token from Step 2.5     |

### 3.3 Update the App Webhook URL

In `lib/services/n8n_service.dart`, ensure the `_webhookBaseUrl` matches your n8n deployment:

```dart
static const String _webhookBaseUrl =
    'https://you-n8n-domain.com/webhook/email-action';
```

---

## 📁 Project Structure

```
email_notifier/
├── lib/
│   ├── main.dart                         # Entry point
│   ├── models/
│   │   └── email_notification.dart       # Email schema mapping
│   ├── screens/
│   │   ├── splash_screen.dart           # Instant boot
│   │   ├── home_screen.dart              # Main email triage list
│   │   ├── email_detail_screen.dart      # Full view + Actions
│   │   └── settings_screen.dart          # AI Engine Configuration
│   ├── services/
│   │   ├── ai_analyzer_service.dart      # OpenRouter JSON generator
│   │   ├── notification_service.dart     # FCM + Local notifications logic
│   │   ├── n8n_service.dart              # HTTP calls
│   │   └── storage_service.dart         # Local SharedPreferences cache
│   └── theme/
│       └── app_theme.dart               # Centralized Light Theme + Fonts
```

---

## 🚀 Suggestions / Future Enhancements

While Triage handles incoming emails perfectly, here are the top recommendations to take the app to the next level:

1. **Smart Reply Suggestions (AI)**:
   - When the user opens the _Reply_ dialog, the AI analyzer could generate three contextual "Quick Replies" (e.g., _“Approved, go ahead,” “I need more information,” “I will handle this on Monday”_). The user taps a chip to autofill the compose box.
2. **Notification Grouping by Priority**:
   - Currently, notifications are standalone. We can configure the `flutter_local_notifications` plugin to group iOS/Android notifications seamlessly under headers like "Urgent" vs "Normal".
3. **Draft Saving & Outbox**:
   - Give users the ability to write a reply, close the app without hitting "Send", and return to that email later to finish the thought.

4. **Multi-Account Support**:
   - Update `EmailNotification` logic to identify and route accounts (e.g., Work Profile vs Personal Side-Hustle) to cleanly partition emails using different colored themes across the app.

5. **Audio / Speech-to-Text Actions**:
   - Triage is all about speed. Implement a microphone button to trigger system dictation directly into the reply box.
