import 'package:flutter/material.dart';
import '../services/preferences_service.dart';

class SettingsProvider extends ChangeNotifier {
  final PreferencesService _prefs = PreferencesService();

  bool get isDarkMode => _prefs.isDarkMode;
  bool get smsReadingEnabled => _prefs.smsReadingEnabled;
  bool get autoParseEnabled => _prefs.autoParseEnabled;
  bool get notificationsEnabled => _prefs.notificationsEnabled;
  bool get dailySummaryEnabled => _prefs.dailySummaryEnabled;
  bool get appLockEnabled => _prefs.appLockEnabled;
  String get currencySymbol => _prefs.currencySymbol;
  double get monthlyBudget => _prefs.monthlyBudget;
  bool get onboardingComplete => _prefs.onboardingComplete;

  ThemeMode get themeMode => isDarkMode ? ThemeMode.dark : ThemeMode.light;

  Future<void> toggleDarkMode() async {
    await _prefs.setDarkMode(!isDarkMode);
    notifyListeners();
  }

  Future<void> toggleSmsReading() async {
    await _prefs.setSmsReadingEnabled(!smsReadingEnabled);
    notifyListeners();
  }

  Future<void> toggleAutoParse() async {
    await _prefs.setAutoParseEnabled(!autoParseEnabled);
    notifyListeners();
  }

  Future<void> toggleNotifications() async {
    await _prefs.setNotificationsEnabled(!notificationsEnabled);
    notifyListeners();
  }

  Future<void> toggleDailySummary() async {
    await _prefs.setDailySummaryEnabled(!dailySummaryEnabled);
    notifyListeners();
  }

  Future<void> toggleAppLock() async {
    await _prefs.setAppLockEnabled(!appLockEnabled);
    notifyListeners();
  }

  Future<void> setMonthlyBudget(double budget) async {
    await _prefs.setMonthlyBudget(budget);
    notifyListeners();
  }

  Future<void> setCurrencySymbol(String symbol) async {
    await _prefs.setCurrencySymbol(symbol);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    await _prefs.setOnboardingComplete(true);
    notifyListeners();
  }
}
