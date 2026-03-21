import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/account.dart';

class AccountProvider extends ChangeNotifier {
  static const String _storageKey = 'accounts';
  final Uuid _uuid = const Uuid();

  List<Account> _accounts = [];
  bool _isLoading = false;

  List<Account> get accounts => _accounts;
  bool get isLoading => _isLoading;

  Account? get defaultAccount {
    try {
      return _accounts.firstWhere((a) => a.isDefault);
    } catch (_) {
      return _accounts.isNotEmpty ? _accounts.first : null;
    }
  }

  double get totalBalance => _accounts.fold(0.0, (sum, a) => sum + a.balance);

  Account? getAccount(String id) {
    try {
      return _accounts.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> loadAccounts() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = prefs.getStringList(_storageKey) ?? [];
      _accounts = jsonList
          .map((s) => Account.fromMap(json.decode(s) as Map<String, dynamic>))
          .toList();
      _accounts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      // Handle silently
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = _accounts.map((a) => json.encode(a.toMap())).toList();
    await prefs.setStringList(_storageKey, jsonList);
  }

  Future<void> addAccount(Account account) async {
    final newAccount = account.copyWith(id: _uuid.v4());
    // If this is the first account, make it default
    if (_accounts.isEmpty) {
      _accounts.insert(0, newAccount.copyWith(isDefault: true));
    } else {
      // If marked as default, unset the previous default
      if (newAccount.isDefault) {
        _accounts = _accounts
            .map((a) => a.isDefault ? a.copyWith(isDefault: false) : a)
            .toList();
      }
      _accounts.insert(0, newAccount);
    }
    await _saveToPrefs();
    notifyListeners();
  }

  Future<void> updateAccount(Account account) async {
    final index = _accounts.indexWhere((a) => a.id == account.id);
    if (index >= 0) {
      // If this account is being set as default, unset the previous default
      if (account.isDefault) {
        _accounts = _accounts
            .map((a) =>
                a.id != account.id && a.isDefault
                    ? a.copyWith(isDefault: false)
                    : a)
            .toList();
      }
      _accounts[index] = account.copyWith(updatedAt: DateTime.now());
      await _saveToPrefs();
      notifyListeners();
    }
  }

  Future<void> deleteAccount(String id) async {
    _accounts.removeWhere((a) => a.id == id);
    // If we removed the default and there are still accounts, make the first one default
    if (_accounts.isNotEmpty && !_accounts.any((a) => a.isDefault)) {
      _accounts[0] = _accounts[0].copyWith(isDefault: true);
    }
    await _saveToPrefs();
    notifyListeners();
  }
}
