import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction.dart';
import 'sms_parser.dart';
import 'database_service.dart';

class SmsService {
  static final SmsService _instance = SmsService._internal();
  factory SmsService() => _instance;
  SmsService._internal();

  static const _channel = MethodChannel('com.expensemanager/sms');
  final Uuid _uuid = const Uuid();

  Future<bool> requestPermission() async {
    try {
      final bool result = await _channel.invokeMethod('requestPermission');
      return result;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> hasPermission() async {
    try {
      final bool result = await _channel.invokeMethod('hasPermission');
      return result;
    } on PlatformException {
      return false;
    }
  }

  Future<List<Transaction>> readAndParseMessages({
    DateTime? since,
    int? limit,
  }) async {
    final List<dynamic> rawMessages = await _channel.invokeMethod('getInboxSms');
    final db = DatabaseService();
    final List<Transaction> parsed = [];

    for (final raw in rawMessages) {
      final message = Map<String, dynamic>.from(raw as Map);
      final sender = (message['address'] as String?) ?? '';
      final body = (message['body'] as String?) ?? '';
      final dateMs = (message['date'] as int?) ?? 0;
      final date = DateTime.fromMillisecondsSinceEpoch(dateMs);

      if (since != null && date.isBefore(since)) continue;

      if (!SmsParser.isTransactionalSms(sender, body)) continue;

      final result = SmsParser.parse(sender, body);
      if (result == null) continue;

      // Check for duplicate - look for same amount, type, and date within 1 minute
      final existing = await db.getTransactionsByDateRange(
        date.subtract(const Duration(minutes: 1)),
        date.add(const Duration(minutes: 1)),
      );
      final isDuplicate = existing.any((t) =>
          t.amount == result.amount &&
          t.type == result.type &&
          t.smsSender == sender);
      if (isDuplicate) continue;

      final transaction = Transaction(
        id: _uuid.v4(),
        title: result.merchantName ?? _getTitle(result),
        description: result.referenceNumber != null
            ? 'Ref: ${result.referenceNumber}'
            : null,
        amount: result.amount,
        type: result.type,
        source: TransactionSource.sms,
        category: result.category,
        date: date,
        smsBody: body,
        smsSender: sender,
      );

      parsed.add(transaction);

      if (limit != null && parsed.length >= limit) break;
    }

    return parsed;
  }

  String _getTitle(ParsedTransaction parsed) {
    if (parsed.type == TransactionType.credit) {
      return 'Money Received${parsed.accountInfo != null ? ' (${parsed.accountInfo})' : ''}';
    }
    return 'Payment${parsed.accountInfo != null ? ' (${parsed.accountInfo})' : ''}';
  }

  Future<List<Transaction>> syncNewMessages() async {
    final db = DatabaseService();
    // Get the most recent SMS-sourced transaction to know where to start
    final recent = await db.getRecentTransactions(1);
    DateTime? since;
    for (final t in recent) {
      if (t.source == TransactionSource.sms) {
        since = t.date;
        break;
      }
    }

    final newTransactions = await readAndParseMessages(since: since);

    // Save all new transactions
    for (final t in newTransactions) {
      await db.insertTransaction(t);
    }

    return newTransactions;
  }
}
