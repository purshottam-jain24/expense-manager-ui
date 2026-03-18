enum ReminderType { toCollect, toPay }
enum ReminderStatus { pending, completed, overdue }

class Reminder {
  final String id;
  final String personName;
  final String? personPhone;
  final double amount;
  final ReminderType type;
  final ReminderStatus status;
  final String? note;
  final DateTime dueDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  Reminder({
    required this.id,
    required this.personName,
    this.personPhone,
    required this.amount,
    required this.type,
    this.status = ReminderStatus.pending,
    this.note,
    required this.dueDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Reminder copyWith({
    String? id,
    String? personName,
    String? personPhone,
    double? amount,
    ReminderType? type,
    ReminderStatus? status,
    String? note,
    DateTime? dueDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Reminder(
      id: id ?? this.id,
      personName: personName ?? this.personName,
      personPhone: personPhone ?? this.personPhone,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      status: status ?? this.status,
      note: note ?? this.note,
      dueDate: dueDate ?? this.dueDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'personName': personName,
      'personPhone': personPhone,
      'amount': amount,
      'type': type.index,
      'status': status.index,
      'note': note,
      'dueDate': dueDate.millisecondsSinceEpoch,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory Reminder.fromMap(Map<String, dynamic> map) {
    return Reminder(
      id: map['id'] as String,
      personName: map['personName'] as String,
      personPhone: map['personPhone'] as String?,
      amount: (map['amount'] as num).toDouble(),
      type: ReminderType.values[map['type'] as int],
      status: ReminderStatus.values[map['status'] as int],
      note: map['note'] as String?,
      dueDate: DateTime.fromMillisecondsSinceEpoch(map['dueDate'] as int),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int),
    );
  }
}
