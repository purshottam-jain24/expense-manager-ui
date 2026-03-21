import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/reminder.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

class ReminderProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  final NotificationService _notificationService = NotificationService();
  final Uuid _uuid = const Uuid();

  List<Reminder> _reminders = [];
  bool _isLoading = false;

  List<Reminder> get reminders => _reminders;
  bool get isLoading => _isLoading;

  List<Reminder> get pendingReminders =>
      _reminders.where((r) => r.status == ReminderStatus.pending).toList();

  List<Reminder> get overdueReminders =>
      _reminders.where((r) => r.status == ReminderStatus.overdue ||
          (r.status == ReminderStatus.pending && r.dueDate.isBefore(DateTime.now()))).toList();

  List<Reminder> get completedReminders =>
      _reminders.where((r) => r.status == ReminderStatus.completed).toList();

  List<Reminder> get toCollectReminders =>
      _reminders.where((r) => r.type == ReminderType.toCollect && r.status != ReminderStatus.completed).toList();

  List<Reminder> get toPayReminders =>
      _reminders.where((r) => r.type == ReminderType.toPay && r.status != ReminderStatus.completed).toList();

  double get totalToCollect =>
      toCollectReminders.fold(0.0, (sum, r) => sum + r.amount);

  double get totalToPay =>
      toPayReminders.fold(0.0, (sum, r) => sum + r.amount);

  Future<void> loadReminders() async {
    _isLoading = true;
    notifyListeners();

    try {
      _reminders = await _db.getAllReminders();
      _checkOverdue();
    } catch (e) {
      // Handle error silently
    }

    _isLoading = false;
    notifyListeners();
  }

  void _checkOverdue() {
    final now = DateTime.now();
    for (int i = 0; i < _reminders.length; i++) {
      if (_reminders[i].status == ReminderStatus.pending &&
          _reminders[i].dueDate.isBefore(now)) {
        final updated = _reminders[i].copyWith(status: ReminderStatus.overdue);
        _reminders[i] = updated;
        _db.updateReminder(updated);
      }
    }
  }

  Future<void> clearAll() async {
    await _db.deleteAllReminders();
    _reminders.clear();
    notifyListeners();
  }

  Future<void> addReminder({
    required String personName,
    String? personPhone,
    required double amount,
    required ReminderType type,
    String? note,
    required DateTime dueDate,
  }) async {
    final reminder = Reminder(
      id: _uuid.v4(),
      personName: personName,
      personPhone: personPhone,
      amount: amount,
      type: type,
      note: note,
      dueDate: dueDate,
    );

    await _db.insertReminder(reminder);
    await _notificationService.scheduleReminderNotification(reminder);
    _reminders.insert(0, reminder);
    notifyListeners();
  }

  Future<void> updateReminder(Reminder reminder) async {
    await _db.updateReminder(reminder);
    await _notificationService.cancelReminder(reminder.id);
    if (reminder.status == ReminderStatus.pending) {
      await _notificationService.scheduleReminderNotification(reminder);
    }
    final index = _reminders.indexWhere((r) => r.id == reminder.id);
    if (index >= 0) {
      _reminders[index] = reminder;
      notifyListeners();
    }
  }

  Future<void> markCompleted(String id) async {
    final index = _reminders.indexWhere((r) => r.id == id);
    if (index >= 0) {
      final updated = _reminders[index].copyWith(status: ReminderStatus.completed);
      await _db.updateReminder(updated);
      await _notificationService.cancelReminder(id);
      _reminders[index] = updated;
      notifyListeners();
    }
  }

  Future<void> deleteReminder(String id) async {
    await _db.deleteReminder(id);
    await _notificationService.cancelReminder(id);
    _reminders.removeWhere((r) => r.id == id);
    notifyListeners();
  }
}
