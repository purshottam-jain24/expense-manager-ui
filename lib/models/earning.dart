enum EarningType { salary, freelance, client, investment, refund, other }

class Earning {
  final String id;
  final String title;
  final String? clientName;
  final String? description;
  final double amount;
  final EarningType type;
  final DateTime date;
  final bool isRecurring;
  final int? recurringDay; // day of month
  final DateTime createdAt;
  final DateTime updatedAt;

  Earning({
    required this.id,
    required this.title,
    this.clientName,
    this.description,
    required this.amount,
    required this.type,
    required this.date,
    this.isRecurring = false,
    this.recurringDay,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Earning copyWith({
    String? id,
    String? title,
    String? clientName,
    String? description,
    double? amount,
    EarningType? type,
    DateTime? date,
    bool? isRecurring,
    int? recurringDay,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Earning(
      id: id ?? this.id,
      title: title ?? this.title,
      clientName: clientName ?? this.clientName,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      date: date ?? this.date,
      isRecurring: isRecurring ?? this.isRecurring,
      recurringDay: recurringDay ?? this.recurringDay,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'clientName': clientName,
      'description': description,
      'amount': amount,
      'type': type.index,
      'date': date.millisecondsSinceEpoch,
      'isRecurring': isRecurring ? 1 : 0,
      'recurringDay': recurringDay,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory Earning.fromMap(Map<String, dynamic> map) {
    return Earning(
      id: map['id'] as String,
      title: map['title'] as String,
      clientName: map['clientName'] as String?,
      description: map['description'] as String?,
      amount: (map['amount'] as num).toDouble(),
      type: EarningType.values[map['type'] as int],
      date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
      isRecurring: (map['isRecurring'] as int) == 1,
      recurringDay: map['recurringDay'] as int?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int),
    );
  }
}
