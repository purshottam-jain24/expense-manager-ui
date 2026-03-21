import 'package:flutter/foundation.dart';
import '../models/transaction.dart';
import '../services/database_service.dart';
import '../services/sms_service.dart';
import '../utils/extensions.dart';

class TransactionProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  final SmsService _smsService = SmsService();

  List<Transaction> _allTransactions = []; // ALL from DB
  List<Transaction> _filteredTransactions = [];
  bool _isLoading = false;
  String? _error;
  TransactionType? _typeFilter;
  String? _categoryFilter;
  String? _searchQuery;
  String _activeAccountId = 'default';
  DateTime _startDate = DateTime.now().startOfMonth;
  DateTime _endDate = DateTime.now().endOfMonth;

  /// Transactions filtered by date range + type/category/search filters (for display)
  List<Transaction> get transactions => _filteredTransactions;

  /// ALL transactions from the database (no date filter)
  List<Transaction> get allTransactions => _allTransactions;

  bool get isLoading => _isLoading;
  String? get error => _error;
  TransactionType? get typeFilter => _typeFilter;
  String? get categoryFilter => _categoryFilter;
  String get activeAccountId => _activeAccountId;
  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;

  double get totalIncome => _filteredTransactions
      .where((t) => t.type == TransactionType.credit)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalExpense => _filteredTransactions
      .where((t) => t.type == TransactionType.debit)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get balance => totalIncome - totalExpense;

  Map<String, double> get categoryTotals {
    final map = <String, double>{};
    for (final t in _filteredTransactions.where((t) => t.type == TransactionType.debit)) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    return map;
  }

  Map<String, double> get dailyTotals {
    final map = <String, double>{};
    for (final t in _filteredTransactions) {
      final key = '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}-${t.date.day.toString().padLeft(2, '0')}';
      final sign = t.type == TransactionType.debit ? -1 : 1;
      map[key] = (map[key] ?? 0) + (t.amount * sign);
    }
    return map;
  }

  void setActiveAccount(String accountId) {
    _activeAccountId = accountId;
    loadTransactions();
  }

  Future<void> loadTransactions() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _allTransactions = await _db.getAllTransactions();
      _applyFilters();
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadRecentTransactions({int limit = 50}) async {
    _isLoading = true;
    notifyListeners();

    try {
      _allTransactions = await _db.getRecentTransactions(limit);
      _filteredTransactions = List<Transaction>.from(_allTransactions);
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  void setDateRange(DateTime start, DateTime end) {
    _startDate = start;
    _endDate = end;
    _applyFilters();
    notifyListeners();
  }

  void setTypeFilter(TransactionType? type) {
    _typeFilter = type;
    _applyFilters();
    notifyListeners();
  }

  void setCategoryFilter(String? category) {
    _categoryFilter = category;
    _applyFilters();
    notifyListeners();
  }

  void setSearchQuery(String? query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  void clearFilters() {
    _typeFilter = null;
    _categoryFilter = null;
    _searchQuery = null;
    _filteredTransactions = List<Transaction>.from(_allTransactions);
    notifyListeners();
  }

  void _applyFilters() {
    _filteredTransactions = _allTransactions.where((t) {
      // Account filter
      if (t.accountId != _activeAccountId) return false;
      // Date range filter
      if (t.date.isBefore(_startDate) || t.date.isAfter(_endDate)) return false;
      if (_typeFilter != null && t.type != _typeFilter) return false;
      if (_categoryFilter != null && t.category != _categoryFilter) return false;
      if (_searchQuery != null && _searchQuery!.isNotEmpty) {
        final q = _searchQuery!.toLowerCase();
        return t.title.toLowerCase().contains(q) ||
            (t.description?.toLowerCase().contains(q) ?? false) ||
            t.category.toLowerCase().contains(q) ||
            t.amount.toString().contains(q);
      }
      return true;
    }).toList();
  }

  Future<void> clearAll() async {
    await _db.deleteAllTransactions();
    _allTransactions.clear();
    _filteredTransactions.clear();
    notifyListeners();
  }

  Future<void> addTransaction(Transaction transaction) async {
    final txn = transaction.accountId == 'default' && _activeAccountId != 'default'
        ? transaction.copyWith(accountId: _activeAccountId)
        : transaction;
    await _db.insertTransaction(txn);
    _allTransactions.insert(0, txn);
    _applyFilters();
    notifyListeners();
  }

  Future<void> updateTransaction(Transaction transaction) async {
    await _db.updateTransaction(transaction);
    final index = _allTransactions.indexWhere((t) => t.id == transaction.id);
    if (index >= 0) {
      _allTransactions[index] = transaction;
      _applyFilters();
      notifyListeners();
    }
  }

  Future<void> deleteTransaction(String id) async {
    await _db.deleteTransaction(id);
    _allTransactions.removeWhere((t) => t.id == id);
    _applyFilters();
    notifyListeners();
  }

  Future<int> syncSmsTransactions() async {
    try {
      final newTransactions = await _smsService.syncNewMessages();
      if (newTransactions.isNotEmpty) {
        _allTransactions.insertAll(0, newTransactions);
        _applyFilters();
        notifyListeners();
      }
      return newTransactions.length;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return 0;
    }
  }

  // Report helpers
  Future<Map<String, double>> getCategoryTotalsForRange(
    DateTime start,
    DateTime end,
    TransactionType type,
  ) async {
    return _db.getCategoryTotals(start, end, type);
  }

  Future<Map<String, double>> getDailyTotalsForRange(
    DateTime start,
    DateTime end,
    TransactionType type,
  ) async {
    return _db.getDailyTotals(start, end, type);
  }

  Future<double> getTotalForRange(
    TransactionType type,
    DateTime start,
    DateTime end,
  ) async {
    return _db.getTotalByTypeAndDateRange(type, start, end);
  }
}
