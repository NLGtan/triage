// lib/services/notification_service.dart

import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/email_notification.dart';
import 'storage_service.dart';
import 'n8n_service.dart';
import 'ai_analyzer_service.dart';

// Must be top-level for background handling
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.handleMessage(message, isBackground: true);
}

Future<void> _saveFromData(Map<String, dynamic> data) async {
  data['id'] = DateTime.now().millisecondsSinceEpoch.toString();
  final email = EmailNotification.fromMap(data);
  await StorageService.save(email);
  NotificationService.updateStream.add(null);
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static final StreamController<void> updateStream =
      StreamController<void>.broadcast();

  static final StreamController<String?> payloadStream =
      StreamController<String?>.broadcast();

  static const _groupKey = 'com.triage.WORK_EMAILS';
  static const _summaryId = 0;

  static const AndroidNotificationChannel _channelHigh =
      AndroidNotificationChannel(
    'work_email_high',
    'Work Emails — Urgent',
    description: 'High priority work email notifications',
    importance: Importance.max,
    playSound: true,
  );

  static const AndroidNotificationChannel _channelNormal =
      AndroidNotificationChannel(
    'work_email_normal',
    'Work Emails',
    description: 'Work email notifications',
    importance: Importance.high,
    playSound: true,
  );

  static Future<void> initialize() async {
    // Local notifications setup
    final androidImpl =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidImpl?.createNotificationChannel(_channelHigh);
    await androidImpl?.createNotificationChannel(_channelNormal);

    const androidInit =
        AndroidInitializationSettings('@drawable/ic_stat_triage');
    await _localNotifications.initialize(
      const InitializationSettings(android: androidInit),
      onDidReceiveNotificationResponse: (response) async {
        final action = response.actionId ?? '';
        if (action.startsWith('DELETE_')) {
          final msgId = action.replaceFirst('DELETE_', '');
          await N8nService.deleteEmail(messageId: msgId);
          await StorageService.updateStatus(msgId, isDeleted: true);
          updateStream.add(null);
        } else if (response.payload != null) {
          payloadStream.add(response.payload);
        }
      },
    );

    // FCM permissions
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Background handler
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Foreground handler
    FirebaseMessaging.onMessage.listen((message) async {
      await handleMessage(message, isBackground: false);
    });

    // Print FCM token for registering in n8n
    final token = await FirebaseMessaging.instance.getToken();
    debugPrint('✅ FCM TOKEN: $token');
  }

  static Future<void> handleMessage(RemoteMessage message,
      {required bool isBackground}) async {
    final data = Map<String, dynamic>.from(message.data);

    // ignore: avoid_print
    print('[NotifService] handleMessage called, isBackground: $isBackground');
    // ignore: avoid_print
    print('[NotifService] Incoming data keys: ${data.keys.toList()}');
    // ignore: avoid_print
    print('[NotifService] category from FCM: "${data['category']}"');

    final analysis = await AIAnalyzerService.analyze(
      subject: data['emailSubject'] ?? data['subject'] ?? '',
      sender: data['sender'] ?? data['from'] ?? '',
      snippet: data['emailSnippet'] ?? data['snippet'] ?? '',
      category: data['category'] ?? 'general',
    );

    data['priority'] = analysis.priority;
    data['subcategory'] = analysis.subcategory;

    // ignore: avoid_print
    print(
        '[NotifService] After AI analysis - priority: "${analysis.priority}", subcategory: "${analysis.subcategory}"');

    if (isBackground) {
      if (message.notification == null) {
        await showLocalNotification(data);
      }
    } else {
      await showLocalNotification(data);
    }
    await _saveFromData(data);
    // ignore: avoid_print
    print('[NotifService] Data saved to storage successfully');
  }

  static Future<void> showLocalNotification(Map<String, dynamic> data) async {
    final priority = data['priority'] ?? 'medium';
    final snippet = data['emailSnippet'] ?? '';
    final subject = data['emailSubject'] ?? data['subject'] ?? 'New Email';
    final sender = data['sender'] ?? data['from'] ?? 'Unknown';
    final messageId = data['messageId'] ?? '';

    final isHigh = priority == 'high';
    final prefix = isHigh ? '[Urgent] ' : '';
    final channel = isHigh ? _channelHigh : _channelNormal;

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      '$prefix$subject',
      snippet.length > 50 ? '${snippet.substring(0, 50)}...' : snippet,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: isHigh ? Importance.max : Importance.high,
          priority: isHigh ? Priority.max : Priority.high,
          icon: '@drawable/ic_stat_triage',
          largeIcon:
              const DrawableResourceAndroidBitmap('@drawable/ic_stat_triage'),
          groupKey: _groupKey,
          styleInformation: BigTextStyleInformation(
            snippet.isNotEmpty ? snippet : '',
            contentTitle: '$prefix$subject',
            summaryText: sender,
          ),
          actions: [
            AndroidNotificationAction(
              'REPLY_$messageId',
              'Reply',
              showsUserInterface: true,
              cancelNotification: false,
            ),
            AndroidNotificationAction(
              'DELETE_$messageId',
              'Delete',
              showsUserInterface: false,
              cancelNotification: true,
            ),
          ],
        ),
      ),
      payload: messageId,
    );

    await _updateGroupSummary();
  }

  static Future<void> _updateGroupSummary() async {
    final active = await _localNotifications.getActiveNotifications();
    final count = active.where((n) => n.id != _summaryId).length;
    if (count < 3) return;

    await _localNotifications.show(
      _summaryId,
      'Triage — $count Work Emails',
      'Tap to review',
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelNormal.id,
          _channelNormal.name,
          groupKey: _groupKey,
          setAsGroupSummary: true,
          styleInformation: InboxStyleInformation(
            [],
            contentTitle: '$count unread work emails',
            summaryText: 'Triage',
          ),
        ),
      ),
    );
  }

  static Future<String?> getInitialPayload() async {
    final details = await _localNotifications.getNotificationAppLaunchDetails();
    if (details != null && details.didNotificationLaunchApp) {
      return details.notificationResponse?.payload;
    }
    return null;
  }

  static Future<String?> getToken() async {
    return await FirebaseMessaging.instance.getToken();
  }
}
