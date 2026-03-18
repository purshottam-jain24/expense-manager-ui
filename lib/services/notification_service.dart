import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../models/reminder.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Request notification permission for Android 13+
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();

    _initialized = true;
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap - can be extended later
  }

  Future<void> showTransactionNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'transactions',
      'Transaction Alerts',
      channelDescription: 'Notifications for new transactions detected from SMS',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      showWhen: true,
    );

    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  Future<void> scheduleReminderNotification(Reminder reminder) async {
    final scheduledDate = tz.TZDateTime.from(reminder.dueDate, tz.local);

    // Don't schedule if the date is in the past
    if (scheduledDate.isBefore(tz.TZDateTime.now(tz.local))) return;

    const androidDetails = AndroidNotificationDetails(
      'reminders',
      'Payment Reminders',
      channelDescription: 'Reminders for pending payments and collections',
      importance: Importance.max,
      priority: Priority.max,
      icon: '@mipmap/ic_launcher',
      showWhen: true,
    );

    const details = NotificationDetails(android: androidDetails);

    final typeText = reminder.type == ReminderType.toCollect
        ? 'collect from'
        : 'pay to';

    await _plugin.zonedSchedule(
      reminder.id.hashCode,
      'Payment Reminder',
      'Remember to $typeText ${reminder.personName}: ₹${reminder.amount.toStringAsFixed(2)}',
      scheduledDate,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: null,
      payload: reminder.id,
    );
  }

  Future<void> cancelReminder(String reminderId) async {
    await _plugin.cancel(reminderId.hashCode);
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  Future<void> showDailySummary({
    required double totalSpent,
    required double totalEarned,
    required int transactionCount,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'daily_summary',
      'Daily Summary',
      channelDescription: 'Daily spending summary notifications',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(''),
    );

    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      9999,
      'Daily Summary',
      'Spent: ₹${totalSpent.toStringAsFixed(2)} | Earned: ₹${totalEarned.toStringAsFixed(2)} | $transactionCount transactions',
      details,
    );
  }
}
