import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/earning.dart';
import '../services/database_service.dart';
import '../utils/extensions.dart';

class EarningProvider extends ChangeNotifier {
  final DatabaseService _db = DatabaseService();
  final Uuid _uuid = const Uuid();

  List<Earning> _earnings = [];
  bool _isLoading = false;
  DateTime _startDate = DateTime.now().startOfMonth;
  DateTime _endDate = DateTime.now().endOfMonth;

  List<Earning> get earnings => _earnings;
  bool get isLoading => _isLoading;
  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;

  double get totalEarnings => _earnings.fold(0.0, (sum, e) => sum + e.amount);

  Map<EarningType, double> get earningsByType {
    final map = <EarningType, double>{};
    for (final e in _earnings) {
      map[e.type] = (map[e.type] ?? 0) + e.amount;
    }
    return map;
  }

  List<Earning> get recurringEarnings =>
      _earnings.where((e) => e.isRecurring).toList();

  Map<String, double> get clientEarnings {
    final map = <String, double>{};
    for (final e in _earnings.where((e) => e.clientName != null)) {
      map[e.clientName!] = (map[e.clientName!] ?? 0) + e.amount;
    }
    return map;
  }

  Future<void> loadEarnings() async {
    _isLoading = true;
    notifyListeners();

    try {
      _earnings = await _db.getEarningsByDateRange(_startDate, _endDate);
    } catch (e) {
      // Handle silently
    }

    _isLoading = false;
    notifyListeners();
  }

  void setDateRange(DateTime start, DateTime end) {
    _startDate = start;
    _endDate = end;
    loadEarnings();
  }

  Future<void> clearAll() async {
    await _db.deleteAllEarnings();
    _earnings.clear();
    notifyListeners();
  }

  Future<void> addEarning({
    required String title,
    String? clientName,
    String? description,
    required double amount,
    required EarningType type,
    required DateTime date,
    bool isRecurring = false,
    int? recurringDay,
  }) async {
    final earning = Earning(
      id: _uuid.v4(),
      title: title,
      clientName: clientName,
      description: description,
      amount: amount,
      type: type,
      date: date,
      isRecurring: isRecurring,
      recurringDay: recurringDay,
    );

    await _db.insertEarning(earning);
    _earnings.insert(0, earning);
    notifyListeners();
  }

  Future<void> updateEarning(Earning earning) async {
    await _db.updateEarning(earning);
    final index = _earnings.indexWhere((e) => e.id == earning.id);
    if (index >= 0) {
      _earnings[index] = earning;
      notifyListeners();
    }
  }

  Future<void> deleteEarning(String id) async {
    await _db.deleteEarning(id);
    _earnings.removeWhere((e) => e.id == id);
    notifyListeners();
  }
}
