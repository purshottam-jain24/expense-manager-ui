import 'package:flutter/material.dart';

class Account {
  final String id;
  final String name;
  final String? bankName;
  final String? accountNumber;
  final String type;
  final double balance;
  final Color color;
  final IconData icon;
  final bool isDefault;
  final DateTime createdAt;
  final DateTime updatedAt;

  Account({
    required this.id,
    required this.name,
    this.bankName,
    this.accountNumber,
    required this.type,
    required this.balance,
    required this.color,
    required this.icon,
    this.isDefault = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  static const List<Map<String, String>> accountTypes = [
    {'value': 'savings', 'label': 'Savings'},
    {'value': 'current', 'label': 'Current'},
    {'value': 'wallet', 'label': 'Wallet'},
    {'value': 'cash', 'label': 'Cash'},
    {'value': 'credit_card', 'label': 'Credit Card'},
  ];

  static String labelForType(String type) {
    return accountTypes.firstWhere(
      (t) => t['value'] == type,
      orElse: () => {'value': type, 'label': type},
    )['label']!;
  }

  Account copyWith({
    String? id,
    String? name,
    String? bankName,
    String? accountNumber,
    String? type,
    double? balance,
    Color? color,
    IconData? icon,
    bool? isDefault,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      bankName: bankName ?? this.bankName,
      accountNumber: accountNumber ?? this.accountNumber,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'bankName': bankName,
      'accountNumber': accountNumber,
      'type': type,
      'balance': balance,
      'color': color.toARGB32(),
      'icon': icon.codePoint,
      'isDefault': isDefault ? 1 : 0,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory Account.fromMap(Map<String, dynamic> map) {
    return Account(
      id: map['id'] as String,
      name: map['name'] as String,
      bankName: map['bankName'] as String?,
      accountNumber: map['accountNumber'] as String?,
      type: map['type'] as String,
      balance: (map['balance'] as num).toDouble(),
      color: Color(map['color'] as int),
      icon: IconData(map['icon'] as int, fontFamily: 'MaterialIcons'),
      isDefault: (map['isDefault'] as int) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int),
    );
  }
}
