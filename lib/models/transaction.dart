import 'package:flutter/material.dart';

enum TransactionType { credit, debit }

enum TransactionSource { sms, manual }

class Transaction {
  final String id;
  final String title;
  final String? description;
  final double amount;
  final TransactionType type;
  final TransactionSource source;
  final String category;
  final DateTime date;
  final String? smsBody;
  final String? smsSender;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String accountId;

  Transaction({
    required this.id,
    required this.title,
    this.description,
    required this.amount,
    required this.type,
    required this.source,
    required this.category,
    required this.date,
    this.smsBody,
    this.smsSender,
    String? accountId,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : accountId = accountId ?? 'default',
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Transaction copyWith({
    String? id,
    String? title,
    String? description,
    double? amount,
    TransactionType? type,
    TransactionSource? source,
    String? category,
    DateTime? date,
    String? smsBody,
    String? smsSender,
    String? accountId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Transaction(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      source: source ?? this.source,
      category: category ?? this.category,
      date: date ?? this.date,
      smsBody: smsBody ?? this.smsBody,
      smsSender: smsSender ?? this.smsSender,
      accountId: accountId ?? this.accountId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'amount': amount,
      'type': type.index,
      'source': source.index,
      'category': category,
      'date': date.millisecondsSinceEpoch,
      'smsBody': smsBody,
      'smsSender': smsSender,
      'accountId': accountId,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String?,
      amount: (map['amount'] as num).toDouble(),
      type: TransactionType.values[map['type'] as int],
      source: TransactionSource.values[map['source'] as int],
      category: map['category'] as String,
      date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
      smsBody: map['smsBody'] as String?,
      smsSender: map['smsSender'] as String?,
      accountId: map['accountId'] as String? ?? 'default',
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int),
    );
  }
}

class CategoryData {
  final String name;
  final IconData icon;
  final Color color;

  const CategoryData({
    required this.name,
    required this.icon,
    required this.color,
  });
}
