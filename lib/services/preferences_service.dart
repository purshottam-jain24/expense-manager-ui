import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  static final PreferencesService _instance = PreferencesService._internal();
  factory PreferencesService() => _instance;
  PreferencesService._internal();

  SharedPreferences? _prefs;

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  SharedPreferences get _p => _prefs!;

  // SMS Reading
  bool get smsReadingEnabled => _p.getBool('sms_reading_enabled') ?? false;
  Future<void> setSmsReadingEnabled(bool value) => _p.setBool('sms_reading_enabled', value);

  // Auto-parse SMS
  bool get autoParseEnabled => _p.getBool('auto_parse_enabled') ?? false;
  Future<void> setAutoParseEnabled(bool value) => _p.setBool('auto_parse_enabled', value);

  // Notifications
  bool get notificationsEnabled => _p.getBool('notifications_enabled') ?? true;
  Future<void> setNotificationsEnabled(bool value) => _p.setBool('notifications_enabled', value);

  // Daily summary notification
  bool get dailySummaryEnabled => _p.getBool('daily_summary_enabled') ?? false;
  Future<void> setDailySummaryEnabled(bool value) => _p.setBool('daily_summary_enabled', value);

  // App lock
  bool get appLockEnabled => _p.getBool('app_lock_enabled') ?? false;
  Future<void> setAppLockEnabled(bool value) => _p.setBool('app_lock_enabled', value);

  // Dark mode
  bool get isDarkMode => _p.getBool('is_dark_mode') ?? true;
  Future<void> setDarkMode(bool value) => _p.setBool('is_dark_mode', value);

  // Currency symbol
  String get currencySymbol => _p.getString('currency_symbol') ?? '₹';
  Future<void> setCurrencySymbol(String value) => _p.setString('currency_symbol', value);

  // Monthly budget
  double get monthlyBudget => _p.getDouble('monthly_budget') ?? 0;
  Future<void> setMonthlyBudget(double value) => _p.setDouble('monthly_budget', value);

  // Onboarding complete
  bool get onboardingComplete => _p.getBool('onboarding_complete') ?? false;
  Future<void> setOnboardingComplete(bool value) => _p.setBool('onboarding_complete', value);

  // Last SMS sync
  int get lastSmsSyncTimestamp => _p.getInt('last_sms_sync') ?? 0;
  Future<void> setLastSmsSyncTimestamp(int value) => _p.setInt('last_sms_sync', value);

  DateTime? get lastSmsSync {
    final ts = lastSmsSyncTimestamp;
    if (ts == 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(ts);
  }

  Future<void> setLastSmsSync(DateTime date) =>
      setLastSmsSyncTimestamp(date.millisecondsSinceEpoch);
}
