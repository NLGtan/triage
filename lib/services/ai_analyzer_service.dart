import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // ✅ Added

class EmailAnalysis {
  final String priority;
  final String subcategory;

  const EmailAnalysis({
    required this.priority,
    required this.subcategory,
  });

  factory EmailAnalysis.fallback() => const EmailAnalysis(
        priority: 'medium',
        subcategory: 'general',
      );
}

class AIAnalyzerService {
  // ✅ Fetching key directly from environment variables.
  static String get _fallbackKey => dotenv.env['OPENROUTER_API_KEY'] ?? '';

  static String _subcategoryOptions(String category) {
    switch (category.toLowerCase()) {
      case 'work':
        return 'hr, client, operations, payroll, general';
      case 'finance':
        return 'bank, invoice, subscription, transfer, tax';
      case 'school':
        return 'assignment, grade, enrollment, announcement, general';
      case 'system':
        return 'security, login, password, account, general';
      default:
        return 'general';
    }
  }

  static String _systemPrompt() {
    return '''
You are an intelligent email triage assistant embedded inside a mobile app called Triage.

Your job is to analyze incoming emails and extract two pieces of structured information:
1. A priority level
2. A subcategory

RESPONSE FORMAT:
You must ALWAYS respond with a single raw JSON object. No markdown. No backticks. No explanation. No extra text before or after. Just the JSON.

Example of a valid response:
{"priority":"high","subcategory":"hr"}

PRIORITY RULES:
- "high": Requires immediate action, has a deadline today, is urgent or critical
- "medium": Should be responded to within 1-2 days, regular task or request
- "low": Informational only, no action required, newsletter or FYI

SUBCATEGORY RULES by email category:
- work: hr, client, operations, payroll, general
- finance: bank, invoice, subscription, transfer, tax
- school: assignment, grade, enrollment, announcement, general
- system: security, login, password, account, general

STRICT RULES:
- Only use subcategory values listed above for the given category
- Only use priority values: high, medium, low
- Never add extra fields to the JSON
- Never wrap the JSON in markdown or code blocks
- If you are unsure, default priority to "medium" and subcategory to "general"
''';
  }

  static String _userPrompt(
      String subject, String sender, String snippet, String category) {
    return '''
Analyze this email:

Category: $category
From: $sender
Subject: $subject
Body preview: ${snippet.length > 400 ? snippet.substring(0, 400) : snippet}

Subcategory options for "$category": ${_subcategoryOptions(category)}

Respond with JSON only.
''';
  }

  static String _validSubcategory(dynamic value, String category) {
    final valid = {
      'work': ['hr', 'client', 'operations', 'payroll', 'general'],
      'finance': ['bank', 'invoice', 'subscription', 'transfer', 'tax'],
      'school': [
        'assignment',
        'grade',
        'enrollment',
        'announcement',
        'general'
      ],
      'system': ['security', 'login', 'password', 'account', 'general'],
    };
    final options = valid[category.toLowerCase()] ?? ['general'];
    final v = value?.toString().toLowerCase() ?? '';
    return options.contains(v) ? v : 'general';
  }

  static Future<EmailAnalysis> analyze({
    required String subject,
    required String sender,
    required String snippet,
    required String category,
  }) async {
    try {
      // ignore: avoid_print
      print('[AIAnalyzer] START - subject: "$subject", category: "$category"');

      // Get API key
      String apiKey = _fallbackKey;
      try {
        final prefs = await SharedPreferences.getInstance();
        final savedKey = prefs.getString('openrouter_api_key');
        if (savedKey != null && savedKey.isNotEmpty) {
          apiKey = savedKey;
        }
      } catch (e) {
        // ignore: avoid_print
        print('[AIAnalyzer] SharedPreferences failed, using fallback key: $e');
      }

      final url = Uri.parse('https://openrouter.ai/api/v1/chat/completions');

      final body = jsonEncode({
        'model': 'openai/gpt-4o-mini',
        'messages': [
          {'role': 'system', 'content': _systemPrompt()},
          {
            'role': 'user',
            'content': _userPrompt(subject, sender, snippet, category)
          },
        ],
        'temperature': 0.1,
        'max_tokens': 150,
        'response_format': {'type': 'json_object'},
      });

      // ignore: avoid_print
      print('[AIAnalyzer] Calling OpenRouter API...');

      final response = await http
          .post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
          'HTTP-Referer': 'https://triage.app',
          'X-Title': 'Triage Email Analyzer',
        },
        body: body,
      )
          .timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          // ignore: avoid_print
          print('[AIAnalyzer] TIMEOUT after 20 seconds');
          return http.Response('{"error":"timeout"}', 408);
        },
      );

      // ignore: avoid_print
      print('[AIAnalyzer] Status: ${response.statusCode}');

      if (response.statusCode != 200) {
        // ignore: avoid_print
        print(
            '[AIAnalyzer] ERROR: ${response.body.substring(0, (response.body.length > 300) ? 300 : response.body.length)}');
        return EmailAnalysis.fallback();
      }

      final data = jsonDecode(response.body);
      final raw = data['choices'][0]['message']['content'] as String;
      // ignore: avoid_print
      print('[AIAnalyzer] Raw response: $raw');

      // Clean and extract JSON
      String cleaned =
          raw.replaceAll('```json', '').replaceAll('```', '').trim();
      final jsonMatch = RegExp(r'\{[^}]+\}').firstMatch(cleaned);
      if (jsonMatch == null) {
        // ignore: avoid_print
        print('[AIAnalyzer] Could not find JSON in response');
        return EmailAnalysis.fallback();
      }

      final parsed = jsonDecode(jsonMatch.group(0)!) as Map<String, dynamic>;
      // ignore: avoid_print
      print('[AIAnalyzer] Parsed: $parsed');

      final priority =
          (parsed['priority'] ?? 'medium').toString().toLowerCase();
      final subcategory = _validSubcategory(parsed['subcategory'], category);

      // ignore: avoid_print
      print(
          '[AIAnalyzer] RESULT - priority: "$priority", subcategory: "$subcategory"');

      return EmailAnalysis(
        priority:
            ['high', 'medium', 'low'].contains(priority) ? priority : 'medium',
        subcategory: subcategory,
      );
    } catch (e, stackTrace) {
      // ignore: avoid_print
      print('[AIAnalyzer] EXCEPTION: $e');
      // ignore: avoid_print
      print(
          '[AIAnalyzer] Stack: ${stackTrace.toString().split('\n').take(5).join('\n')}');
      return EmailAnalysis.fallback();
    }
  }
}
