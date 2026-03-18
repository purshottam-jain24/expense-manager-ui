import 'package:intl/intl.dart';

class Formatters {
  static final _currencyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final _compactCurrencyFormat = NumberFormat.compactCurrency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 1,
  );

  static String currency(double amount) => _currencyFormat.format(amount);

  static String compactCurrency(double amount) => _compactCurrencyFormat.format(amount);

  static String date(DateTime date) => DateFormat('dd MMM yyyy').format(date);

  static String dateShort(DateTime date) => DateFormat('dd MMM').format(date);

  static String dateWithDay(DateTime date) => DateFormat('EEE, dd MMM yyyy').format(date);

  static String time(DateTime date) => DateFormat('hh:mm a').format(date);

  static String dateTime(DateTime date) => DateFormat('dd MMM yyyy, hh:mm a').format(date);

  static String monthYear(DateTime date) => DateFormat('MMMM yyyy').format(date);

  static String dayMonth(DateTime date) => DateFormat('dd MMM').format(date);

  static String relativeDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateOnly = DateTime(date.year, date.month, date.day);
    final diff = today.difference(dateOnly).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff == -1) return 'Tomorrow';
    if (diff > 0 && diff <= 7) return '$diff days ago';
    if (diff < 0 && diff >= -7) return 'In ${-diff} days';
    return DateFormat('dd MMM yyyy').format(date);
  }
}
