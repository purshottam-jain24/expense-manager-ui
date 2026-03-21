import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart';
import 'package:intl/intl.dart';

import '../models/transaction.dart';
import '../models/reminder.dart';
import '../models/earning.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;

  static const String _dbName = 'expense_manager.db';
  static const int _dbVersion = 2;

  // Table names
  static const String _transactionsTable = 'transactions';
  static const String _remindersTable = 'reminders';
  static const String _earningsTable = 'earnings';

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute("ALTER TABLE $_transactionsTable ADD COLUMN accountId TEXT NOT NULL DEFAULT 'default'");
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    batch.execute('''
      CREATE TABLE $_transactionsTable (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        amount REAL NOT NULL,
        type INTEGER NOT NULL,
        source INTEGER NOT NULL,
        category TEXT NOT NULL,
        date INTEGER NOT NULL,
        smsBody TEXT,
        smsSender TEXT,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL,
        accountId TEXT NOT NULL DEFAULT 'default'
      )
    ''');

    batch.execute('''
      CREATE TABLE $_remindersTable (
        id TEXT PRIMARY KEY,
        personName TEXT NOT NULL,
        personPhone TEXT,
        amount REAL NOT NULL,
        type INTEGER NOT NULL,
        status INTEGER NOT NULL,
        note TEXT,
        dueDate INTEGER NOT NULL,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE $_earningsTable (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        clientName TEXT,
        description TEXT,
        amount REAL NOT NULL,
        type INTEGER NOT NULL,
        date INTEGER NOT NULL,
        isRecurring INTEGER NOT NULL DEFAULT 0,
        recurringDay INTEGER,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL
      )
    ''');

    // Indexes for common query patterns
    batch.execute(
      'CREATE INDEX idx_transactions_date ON $_transactionsTable (date)',
    );
    batch.execute(
      'CREATE INDEX idx_transactions_type ON $_transactionsTable (type)',
    );
    batch.execute(
      'CREATE INDEX idx_transactions_category ON $_transactionsTable (category)',
    );
    batch.execute(
      'CREATE INDEX idx_transactions_type_date ON $_transactionsTable (type, date)',
    );
    batch.execute(
      'CREATE INDEX idx_reminders_status ON $_remindersTable (status)',
    );
    batch.execute(
      'CREATE INDEX idx_reminders_dueDate ON $_remindersTable (dueDate)',
    );
    batch.execute(
      'CREATE INDEX idx_earnings_date ON $_earningsTable (date)',
    );

    await batch.commit(noResult: true);
  }

  // ---------------------------------------------------------------------------
  // Transactions CRUD
  // ---------------------------------------------------------------------------

  Future<void> insertTransaction(Transaction transaction) async {
    final db = await database;
    await db.insert(
      _transactionsTable,
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertTransactions(List<Transaction> transactions) async {
    final db = await database;
    final batch = db.batch();
    for (final transaction in transactions) {
      batch.insert(
        _transactionsTable,
        transaction.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<Transaction?> getTransaction(String id) async {
    final db = await database;
    final maps = await db.query(
      _transactionsTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Transaction.fromMap(maps.first);
  }

  Future<List<Transaction>> getAllTransactions() async {
    final db = await database;
    final maps = await db.query(
      _transactionsTable,
      orderBy: 'date DESC',
    );
    return maps.map((map) => Transaction.fromMap(map)).toList();
  }

  Future<List<Transaction>> getTransactionsByAccount(String accountId) async {
    final db = await database;
    final maps = await db.query(
      _transactionsTable,
      where: 'accountId = ?',
      whereArgs: [accountId],
      orderBy: 'date DESC',
    );
    return maps.map((map) => Transaction.fromMap(map)).toList();
  }

  Future<void> updateTransaction(Transaction transaction) async {
    final db = await database;
    await db.update(
      _transactionsTable,
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.delete(
      _transactionsTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteAllTransactions() async {
    final db = await database;
    await db.delete(_transactionsTable);
  }

  // ---------------------------------------------------------------------------
  // Transactions Query Methods
  // ---------------------------------------------------------------------------

  Future<List<Transaction>> getTransactionsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await database;
    final maps = await db.query(
      _transactionsTable,
      where: 'date >= ? AND date <= ?',
      whereArgs: [
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
      orderBy: 'date DESC',
    );
    return maps.map((map) => Transaction.fromMap(map)).toList();
  }

  Future<List<Transaction>> getTransactionsByType(
    TransactionType type,
  ) async {
    final db = await database;
    final maps = await db.query(
      _transactionsTable,
      where: 'type = ?',
      whereArgs: [type.index],
      orderBy: 'date DESC',
    );
    return maps.map((map) => Transaction.fromMap(map)).toList();
  }

  Future<List<Transaction>> getTransactionsByCategory(
    String category,
  ) async {
    final db = await database;
    final maps = await db.query(
      _transactionsTable,
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'date DESC',
    );
    return maps.map((map) => Transaction.fromMap(map)).toList();
  }

  Future<double> getTotalByTypeAndDateRange(
    TransactionType type,
    DateTime start,
    DateTime end,
  ) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total '
      'FROM $_transactionsTable '
      'WHERE type = ? AND date >= ? AND date <= ?',
      [type.index, start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );
    return (result.first['total'] as num).toDouble();
  }

  /// Returns a map of category name to total amount for the given date range
  /// and transaction type.
  Future<Map<String, double>> getCategoryTotals(
    DateTime start,
    DateTime end,
    TransactionType type,
  ) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT category, COALESCE(SUM(amount), 0) as total '
      'FROM $_transactionsTable '
      'WHERE type = ? AND date >= ? AND date <= ? '
      'GROUP BY category '
      'ORDER BY total DESC',
      [type.index, start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );

    final Map<String, double> totals = {};
    for (final row in result) {
      totals[row['category'] as String] = (row['total'] as num).toDouble();
    }
    return totals;
  }

  /// Returns a map of date (formatted as 'yyyy-MM-dd') to total amount for
  /// the given date range and transaction type.
  Future<Map<String, double>> getDailyTotals(
    DateTime start,
    DateTime end,
    TransactionType type,
  ) async {
    final db = await database;
    final dateFormat = DateFormat('yyyy-MM-dd');

    // SQLite doesn't have native date functions for epoch millis, so we
    // compute the day boundary using integer arithmetic:
    //   day_start = (date / 86400000) * 86400000
    // This truncates to the start of each UTC day.
    final result = await db.rawQuery(
      'SELECT (date / 86400000) * 86400000 as dayStart, '
      'COALESCE(SUM(amount), 0) as total '
      'FROM $_transactionsTable '
      'WHERE type = ? AND date >= ? AND date <= ? '
      'GROUP BY dayStart '
      'ORDER BY dayStart ASC',
      [type.index, start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );

    final Map<String, double> totals = {};
    for (final row in result) {
      final dayStart = DateTime.fromMillisecondsSinceEpoch(
        (row['dayStart'] as num).toInt(),
      );
      totals[dateFormat.format(dayStart)] = (row['total'] as num).toDouble();
    }
    return totals;
  }

  Future<List<Transaction>> getRecentTransactions(int limit) async {
    final db = await database;
    final maps = await db.query(
      _transactionsTable,
      orderBy: 'date DESC',
      limit: limit,
    );
    return maps.map((map) => Transaction.fromMap(map)).toList();
  }

  Future<List<Transaction>> searchTransactions(String query) async {
    final db = await database;
    final searchPattern = '%$query%';
    final maps = await db.query(
      _transactionsTable,
      where: 'title LIKE ? OR description LIKE ? OR category LIKE ?',
      whereArgs: [searchPattern, searchPattern, searchPattern],
      orderBy: 'date DESC',
    );
    return maps.map((map) => Transaction.fromMap(map)).toList();
  }

  // ---------------------------------------------------------------------------
  // Reminders CRUD
  // ---------------------------------------------------------------------------

  Future<void> insertReminder(Reminder reminder) async {
    final db = await database;
    await db.insert(
      _remindersTable,
      reminder.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertReminders(List<Reminder> reminders) async {
    final db = await database;
    final batch = db.batch();
    for (final reminder in reminders) {
      batch.insert(
        _remindersTable,
        reminder.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<Reminder?> getReminder(String id) async {
    final db = await database;
    final maps = await db.query(
      _remindersTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Reminder.fromMap(maps.first);
  }

  Future<List<Reminder>> getAllReminders() async {
    final db = await database;
    final maps = await db.query(
      _remindersTable,
      orderBy: 'dueDate ASC',
    );
    return maps.map((map) => Reminder.fromMap(map)).toList();
  }

  Future<void> updateReminder(Reminder reminder) async {
    final db = await database;
    await db.update(
      _remindersTable,
      reminder.toMap(),
      where: 'id = ?',
      whereArgs: [reminder.id],
    );
  }

  Future<void> deleteReminder(String id) async {
    final db = await database;
    await db.delete(
      _remindersTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteAllReminders() async {
    final db = await database;
    await db.delete(_remindersTable);
  }

  // ---------------------------------------------------------------------------
  // Reminders Query Methods
  // ---------------------------------------------------------------------------

  Future<List<Reminder>> getPendingReminders() async {
    final db = await database;
    final maps = await db.query(
      _remindersTable,
      where: 'status = ?',
      whereArgs: [ReminderStatus.pending.index],
      orderBy: 'dueDate ASC',
    );
    return maps.map((map) => Reminder.fromMap(map)).toList();
  }

  Future<List<Reminder>> getOverdueReminders() async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final maps = await db.query(
      _remindersTable,
      where: 'status = ? AND dueDate < ?',
      whereArgs: [ReminderStatus.pending.index, now],
      orderBy: 'dueDate ASC',
    );
    return maps.map((map) => Reminder.fromMap(map)).toList();
  }

  // ---------------------------------------------------------------------------
  // Earnings CRUD
  // ---------------------------------------------------------------------------

  Future<void> insertEarning(Earning earning) async {
    final db = await database;
    await db.insert(
      _earningsTable,
      earning.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertEarnings(List<Earning> earnings) async {
    final db = await database;
    final batch = db.batch();
    for (final earning in earnings) {
      batch.insert(
        _earningsTable,
        earning.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<Earning?> getEarning(String id) async {
    final db = await database;
    final maps = await db.query(
      _earningsTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Earning.fromMap(maps.first);
  }

  Future<List<Earning>> getAllEarnings() async {
    final db = await database;
    final maps = await db.query(
      _earningsTable,
      orderBy: 'date DESC',
    );
    return maps.map((map) => Earning.fromMap(map)).toList();
  }

  Future<void> updateEarning(Earning earning) async {
    final db = await database;
    await db.update(
      _earningsTable,
      earning.toMap(),
      where: 'id = ?',
      whereArgs: [earning.id],
    );
  }

  Future<void> deleteEarning(String id) async {
    final db = await database;
    await db.delete(
      _earningsTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteAllEarnings() async {
    final db = await database;
    await db.delete(_earningsTable);
  }

  // ---------------------------------------------------------------------------
  // Earnings Query Methods
  // ---------------------------------------------------------------------------

  Future<List<Earning>> getEarningsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await database;
    final maps = await db.query(
      _earningsTable,
      where: 'date >= ? AND date <= ?',
      whereArgs: [
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
      orderBy: 'date DESC',
    );
    return maps.map((map) => Earning.fromMap(map)).toList();
  }

  Future<double> getTotalEarnings(DateTime start, DateTime end) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total '
      'FROM $_earningsTable '
      'WHERE date >= ? AND date <= ?',
      [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );
    return (result.first['total'] as num).toDouble();
  }

  // ---------------------------------------------------------------------------
  // Database management
  // ---------------------------------------------------------------------------

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }

  Future<void> deleteDatabase_() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);
    await deleteDatabase(path);
    _database = null;
  }
}
