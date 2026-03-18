import '../models/transaction.dart';

class ParsedTransaction {
  final double amount;
  final TransactionType type;
  final String? accountInfo;
  final String? merchantName;
  final String? referenceNumber;
  final String category;
  final DateTime? transactionDate;

  ParsedTransaction({
    required this.amount,
    required this.type,
    this.accountInfo,
    this.merchantName,
    this.referenceNumber,
    required this.category,
    this.transactionDate,
  });
}

class SmsParser {
  // Patterns for Indian bank SMS messages
  static final List<RegExp> _debitPatterns = [
    RegExp(r'debited|debit|spent|paid|payment|withdrawn|purchase|sent|transferred|txn.*dr', caseSensitive: false),
  ];

  static final List<RegExp> _creditPatterns = [
    RegExp(r'credited|credit|received|refund|cashback|deposit|added|txn.*cr', caseSensitive: false),
  ];

  static final List<RegExp> _amountPatterns = [
    RegExp(r'(?:Rs\.?|INR|₹)\s*([0-9,]+\.?\d*)', caseSensitive: false),
    RegExp(r'([0-9,]+\.?\d*)\s*(?:Rs\.?|INR|₹)', caseSensitive: false),
    RegExp(r'(?:amount|amt)(?:\s*:?\s*(?:Rs\.?|INR|₹)?\s*)([0-9,]+\.?\d*)', caseSensitive: false),
  ];

  static final List<RegExp> _accountPatterns = [
    RegExp(r'(?:a/c|ac|acct|account)[\s.*]*?(\w*\d{4})', caseSensitive: false),
    RegExp(r'(?:card|xx)[\s.*]*?(\d{4})', caseSensitive: false),
  ];

  static final List<RegExp> _merchantPatterns = [
    RegExp(r'(?:at|to|from|@)\s+([A-Za-z0-9\s&\-\.]+?)(?:\s+(?:on|ref|txn|via|\.|$))', caseSensitive: false),
    RegExp(r'(?:UPI|VPA|trf\s+to|trf\s+from)\s+([A-Za-z0-9\s@\-\.]+?)(?:\s+(?:on|ref|txn|\.|$))', caseSensitive: false),
  ];

  static final List<RegExp> _referencePatterns = [
    RegExp(r'(?:ref|txn|transaction)\s*(?:no|id|#)?:?\s*(\w+)', caseSensitive: false),
  ];

  // Bank sender patterns - only parse SMS from these
  static final List<RegExp> _bankSenderPatterns = [
    RegExp(r'^[A-Z]{2}-[A-Z]+', caseSensitive: false), // XX-BANKNAME
    RegExp(r'(?:SBI|HDFC|ICICI|AXIS|KOTAK|BOB|PNB|CANARA|UNION|IDBI|YES|INDUS|FEDERAL|KARNATAKA|IOB|UCO|CENTRAL|ANDHRA|ALLAHABAD|SYNDICATE|DENA|VIJAYA|CORP|ORIENTAL|IDFC|RBL|CITI|HSHS|PAYTM|GPAY|PHONEPE|AMAZON|FREECHARGE|MOBIKWIK)', caseSensitive: false),
  ];

  static bool isTransactionalSms(String sender, String body) {
    // Check if sender looks like a bank/financial institution
    final isBankSender = _bankSenderPatterns.any((p) => p.hasMatch(sender));
    if (!isBankSender) return false;

    // Check if body contains transaction keywords and amount
    final hasAmount = _amountPatterns.any((p) => p.hasMatch(body));
    if (!hasAmount) return false;

    final hasDebit = _debitPatterns.any((p) => p.hasMatch(body));
    final hasCredit = _creditPatterns.any((p) => p.hasMatch(body));

    return hasDebit || hasCredit;
  }

  static ParsedTransaction? parse(String sender, String body) {
    if (!isTransactionalSms(sender, body)) return null;

    // Determine transaction type
    final isDebit = _debitPatterns.any((p) => p.hasMatch(body));
    final isCredit = _creditPatterns.any((p) => p.hasMatch(body));

    // If both or neither found, try to determine from context
    TransactionType type;
    if (isDebit && !isCredit) {
      type = TransactionType.debit;
    } else if (isCredit && !isDebit) {
      type = TransactionType.credit;
    } else if (isDebit && isCredit) {
      // Check which comes first - usually the first mention is the actual type
      final debitIndex = _debitPatterns
          .map((p) => p.firstMatch(body)?.start ?? 999999)
          .reduce((a, b) => a < b ? a : b);
      final creditIndex = _creditPatterns
          .map((p) => p.firstMatch(body)?.start ?? 999999)
          .reduce((a, b) => a < b ? a : b);
      type = debitIndex < creditIndex ? TransactionType.debit : TransactionType.credit;
    } else {
      return null;
    }

    // Extract amount
    double? amount;
    for (final pattern in _amountPatterns) {
      final match = pattern.firstMatch(body);
      if (match != null) {
        final amountStr = match.group(1)?.replaceAll(',', '');
        if (amountStr != null) {
          amount = double.tryParse(amountStr);
          if (amount != null) break;
        }
      }
    }
    if (amount == null) return null;

    // Extract account info
    String? accountInfo;
    for (final pattern in _accountPatterns) {
      final match = pattern.firstMatch(body);
      if (match != null) {
        accountInfo = match.group(1);
        break;
      }
    }

    // Extract merchant name
    String? merchantName;
    for (final pattern in _merchantPatterns) {
      final match = pattern.firstMatch(body);
      if (match != null) {
        merchantName = match.group(1)?.trim();
        if (merchantName != null && merchantName.length > 50) {
          merchantName = merchantName.substring(0, 50);
        }
        break;
      }
    }

    // Extract reference number
    String? referenceNumber;
    for (final pattern in _referencePatterns) {
      final match = pattern.firstMatch(body);
      if (match != null) {
        referenceNumber = match.group(1);
        break;
      }
    }

    // Determine category
    final category = _categorize(body, merchantName, type);

    return ParsedTransaction(
      amount: amount,
      type: type,
      accountInfo: accountInfo,
      merchantName: merchantName,
      referenceNumber: referenceNumber,
      category: category,
    );
  }

  static String _categorize(String body, String? merchant, TransactionType type) {
    final text = '$body ${merchant ?? ''}'.toLowerCase();

    if (type == TransactionType.credit) {
      if (RegExp(r'salary|payroll').hasMatch(text)) return 'Salary';
      if (RegExp(r'refund|cashback').hasMatch(text)) return 'Shopping';
      if (RegExp(r'interest|dividend').hasMatch(text)) return 'Investment';
      return 'Transfer';
    }

    // Debit categorization
    if (RegExp(r'swiggy|zomato|restaurant|food|cafe|pizza|burger|dominos|mcdonalds|kfc|starbucks|dining|eat').hasMatch(text)) return 'Food & Dining';
    if (RegExp(r'amazon|flipkart|myntra|ajio|snapdeal|shop|store|mall|mart|retail|meesho|nykaa').hasMatch(text)) return 'Shopping';
    if (RegExp(r'uber|ola|rapido|metro|bus|train|irctc|fuel|petrol|diesel|parking|toll|cab').hasMatch(text)) return 'Transport';
    if (RegExp(r'netflix|hotstar|prime|spotify|movie|cinema|pvr|inox|game|entertainment').hasMatch(text)) return 'Entertainment';
    if (RegExp(r'electricity|water|gas|broadband|wifi|internet|jio|airtel|vi|bsnl|bill|utility|maintenance').hasMatch(text)) return 'Bills & Utilities';
    if (RegExp(r'hospital|medical|pharmacy|medicine|doctor|health|apollo|medplus|1mg|netmeds').hasMatch(text)) return 'Health';
    if (RegExp(r'school|college|university|course|udemy|education|tuition|coaching|exam').hasMatch(text)) return 'Education';
    if (RegExp(r'grocery|grocer|bigbasket|blinkit|zepto|dmart|supermarket|vegetables|fruits|milk').hasMatch(text)) return 'Groceries';
    if (RegExp(r'rent|lease|housing|flat|apartment|pg|hostel').hasMatch(text)) return 'Rent';
    if (RegExp(r'emi|loan|instalment|installment').hasMatch(text)) return 'EMI';
    if (RegExp(r'atm|cash withdrawal|withdraw').hasMatch(text)) return 'ATM';
    if (RegExp(r'recharge|prepaid|topup|top-up').hasMatch(text)) return 'Recharge';
    if (RegExp(r'insurance|premium|policy|lic').hasMatch(text)) return 'Insurance';
    if (RegExp(r'mutual fund|stock|share|invest|trading|sip|nps').hasMatch(text)) return 'Investment';
    if (RegExp(r'transfer|neft|rtgs|imps|upi').hasMatch(text)) return 'Transfer';

    return 'Other';
  }
}
