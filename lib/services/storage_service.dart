// lib/services/storage_service.dart

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/email_notification.dart';

class StorageService {
  static const String _key = 'email_notifications';

  static Future<List<EmailNotification>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // Ensure background isolate saves are visible
    final raw = prefs.getStringList(_key) ?? [];
    return raw.map((e) => EmailNotification.fromMap(jsonDecode(e))).toList()
      ..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
  }

  static Future<void> save(EmailNotification email) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await getAll();
    // Avoid duplicates
    all.removeWhere((e) => e.messageId == email.messageId);
    all.insert(0, email);
    // Keep only last 50
    final trimmed = all.take(50).toList();
    await prefs.setStringList(
      _key,
      trimmed.map((e) => jsonEncode(e.toMap())).toList(),
    );
  }

  static Future<void> updateStatus(
    String messageId, {
    bool? isReplied,
    bool? isDeleted,
    bool? isRead,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await getAll();
    final updated = all.map((e) {
      if (e.messageId == messageId) {
        return e.copyWith(
            isReplied: isReplied, isDeleted: isDeleted, isRead: isRead);
      }
      return e;
    }).toList();
    await prefs.setStringList(
      _key,
      updated.map((e) => jsonEncode(e.toMap())).toList(),
    );
  }

  static Future<void> deleteSingle(String messageId) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await getAll();
    all.removeWhere((e) => e.messageId == messageId);
    await prefs.setStringList(
      _key,
      all.map((e) => jsonEncode(e.toMap())).toList(),
    );
  }

  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
