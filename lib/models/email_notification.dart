// lib/models/email_notification.dart

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum EmailPriority { high, medium, low }

enum EmailCategory { school, finance, system, work, unknown }

enum WorkSubcategory { hr, client, operations, payroll, general }

class EmailNotification {
  final String id;
  final String messageId;
  final String from;
  final String subject;
  final String snippet;
  final String priority;
  final String category;
  final String subcategory;
  final DateTime receivedAt;
  bool isReplied;
  bool isDeleted;
  bool isRead;

  EmailNotification({
    required this.id,
    required this.messageId,
    required this.from,
    required this.subject,
    required this.snippet,
    this.priority = 'medium',
    this.category = 'unknown',
    this.subcategory = 'general',
    required this.receivedAt,
    this.isReplied = false,
    this.isDeleted = false,
    this.isRead = false,
  });

  factory EmailNotification.fromMap(Map<String, dynamic> map) {
    return EmailNotification(
      id: map['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      messageId: map['messageId'] ?? '',
      from: map['sender'] ?? map['from'] ?? 'Unknown',
      subject: map['emailSubject'] ?? map['subject'] ?? '(No Subject)',
      snippet: map['emailSnippet'] ?? map['snippet'] ?? '',
      priority: map['priority']?.toString() ?? 'medium',
      category: map['category']?.toString() ?? 'unknown',
      subcategory: map['subcategory']?.toString() ?? 'general',
      receivedAt: map['receivedAt'] != null
          ? DateTime.parse(map['receivedAt'])
          : DateTime.now(),
      isReplied: map['isReplied']?.toString() == 'true',
      isDeleted: map['isDeleted']?.toString() == 'true',
      isRead: map['isRead']?.toString() == 'true',
    );
  }

  EmailPriority get priorityEnum {
    switch (priority) {
      case 'high':
        return EmailPriority.high;
      case 'low':
        return EmailPriority.low;
      default:
        return EmailPriority.medium;
    }
  }

  EmailCategory get categoryEnum {
    switch (category) {
      case 'work':
        return EmailCategory.work;
      case 'finance':
        return EmailCategory.finance;
      case 'school':
        return EmailCategory.school;
      case 'system':
        return EmailCategory.system;
      default:
        return EmailCategory.unknown;
    }
  }

  WorkSubcategory get subcategoryEnum {
    switch (subcategory) {
      case 'hr':
        return WorkSubcategory.hr;
      case 'client':
        return WorkSubcategory.client;
      case 'operations':
        return WorkSubcategory.operations;
      case 'payroll':
        return WorkSubcategory.payroll;
      default:
        return WorkSubcategory.general;
    }
  }

  Color get categoryColor {
    switch (categoryEnum) {
      case EmailCategory.school:
        return const Color(0xFF6A8FD4);
      case EmailCategory.finance:
        return const Color(0xFF6AD4A0);
      case EmailCategory.system:
        return const Color(0xFFD4B56A);
      case EmailCategory.work:
        return const Color(0xFF9B6AD4);
      case EmailCategory.unknown:
        return AppTheme.grey400;
    }
  }

  String get formattedSubcategory {
    if (subcategory == 'hr') return 'HR';
    if (subcategory.isEmpty) return '';
    return subcategory[0].toUpperCase() + subcategory.substring(1);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'messageId': messageId,
      'sender': from,
      'emailSubject': subject,
      'emailSnippet': snippet,
      'priority': priority,
      'category': category,
      'subcategory': subcategory,
      'receivedAt': receivedAt.toIso8601String(),
      'isReplied': isReplied.toString(),
      'isDeleted': isDeleted.toString(),
      'isRead': isRead.toString(),
    };
  }

  EmailNotification copyWith({bool? isReplied, bool? isDeleted, bool? isRead}) {
    return EmailNotification(
      id: id,
      messageId: messageId,
      from: from,
      subject: subject,
      snippet: snippet,
      priority: priority,
      category: category,
      subcategory: subcategory,
      receivedAt: receivedAt,
      isReplied: isReplied ?? this.isReplied,
      isDeleted: isDeleted ?? this.isDeleted,
      isRead: isRead ?? this.isRead,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is EmailNotification &&
        other.id == id &&
        other.messageId == messageId &&
        other.from == from &&
        other.subject == subject &&
        other.snippet == snippet &&
        other.priority == priority &&
        other.category == category &&
        other.subcategory == subcategory &&
        other.receivedAt == receivedAt &&
        other.isReplied == isReplied &&
        other.isDeleted == isDeleted &&
        other.isRead == isRead;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        messageId.hashCode ^
        from.hashCode ^
        subject.hashCode ^
        snippet.hashCode ^
        priority.hashCode ^
        category.hashCode ^
        subcategory.hashCode ^
        receivedAt.hashCode ^
        isReplied.hashCode ^
        isDeleted.hashCode ^
        isRead.hashCode;
  }
}
