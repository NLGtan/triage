// lib/services/n8n_service.dart

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class N8nService {
  // ✅ Connected to actual n8n webhook via environment variables
  static String get _webhookBaseUrl =>
      dotenv.env['N8N_WEB_HOOK_URL'] ??
      'https://n8n-nlgtan.onrender.com/webhook/email-action';

  static Future<bool> replyToEmail({
    required String messageId,
    required String fromEmail,
    required String replyBody,
  }) async {
    debugPrint(
        '[N8nService] Action: REPLY, MessageId: $messageId, From: $fromEmail');
    try {
      final response = await http.post(
        Uri.parse(_webhookBaseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'action': 'REPLY',
          'messageId': messageId,
          'fromEmail': fromEmail,
          'replyBody': replyBody,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Reply error: $e');
      return false;
    }
  }

  static Future<bool> deleteEmail({required String messageId}) async {
    debugPrint('[N8nService] Action: DELETE, MessageId: $messageId');
    try {
      final response = await http.post(
        Uri.parse(_webhookBaseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'action': 'DELETE',
          'messageId': messageId,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Delete error: $e');
      return false;
    }
  }

  static Future<bool> markAsRead({required String messageId}) async {
    debugPrint('[N8nService] Action: MARK_AS_READ, MessageId: $messageId');
    try {
      final response = await http.post(
        Uri.parse(_webhookBaseUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'action': 'MARK_AS_READ',
          'messageId': messageId,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Mark as read error: $e');
      return false;
    }
  }
}
