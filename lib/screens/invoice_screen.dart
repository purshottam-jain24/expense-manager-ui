import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/transaction.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';

// ---------------------------------------------------------------------------
// Data model for custom invoice items
// ---------------------------------------------------------------------------
class InvoiceItem {
  final String description;
  final int quantity;
  final double unitPrice;

  const InvoiceItem({
    required this.description,
    this.quantity = 1,
    required this.unitPrice,
  });

  double get total => quantity * unitPrice;
}

// ---------------------------------------------------------------------------
// InvoiceScreen – accepts a Transaction OR allows building a custom invoice
// ---------------------------------------------------------------------------
class InvoiceScreen extends StatefulWidget {
  /// Pass a transaction to generate a receipt from it.
  final Transaction? transaction;

  /// Pass true to start in custom‑invoice mode instead.
  final bool customInvoice;

  const InvoiceScreen({
    super.key,
    this.transaction,
    this.customInvoice = false,
  });

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  final GlobalKey _receiptKey = GlobalKey();
  bool _isCapturing = false;

  // Custom invoice fields
  bool _showCustomInvoice = false;
  final _partyNameController = TextEditingController();
  final _itemDescController = TextEditingController();
  final _itemQtyController = TextEditingController(text: '1');
  final _itemPriceController = TextEditingController();
  final _taxPercentController = TextEditingController(text: '0');
  final List<InvoiceItem> _items = [];
  DateTime _invoiceDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _showCustomInvoice = widget.customInvoice;
  }

  @override
  void dispose() {
    _partyNameController.dispose();
    _itemDescController.dispose();
    _itemQtyController.dispose();
    _itemPriceController.dispose();
    _taxPercentController.dispose();
    super.dispose();
  }

  // ---------- capture receipt as image bytes ----------
  Future<Uint8List?> _captureReceiptImage() async {
    try {
      final boundary = _receiptKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Capture error: $e');
      return null;
    }
  }

  // ---------- share as image ----------
  Future<void> _shareReceipt() async {
    setState(() => _isCapturing = true);
    // Allow a frame so any loading indicator can show.
    await Future.delayed(const Duration(milliseconds: 100));

    final bytes = await _captureReceiptImage();
    setState(() => _isCapturing = false);

    if (bytes == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to capture receipt')),
        );
      }
      return;
    }

    final dir = await getTemporaryDirectory();
    final file = File(
        '${dir.path}/expensewise_receipt_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes);

    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Receipt from ExpenseWise',
    );
  }

  // ---------- download to gallery / files ----------
  Future<void> _downloadReceipt() async {
    setState(() => _isCapturing = true);
    await Future.delayed(const Duration(milliseconds: 100));

    final bytes = await _captureReceiptImage();
    setState(() => _isCapturing = false);

    if (bytes == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to capture receipt')),
        );
      }
      return;
    }

    final dir = await getApplicationDocumentsDirectory();
    final file = File(
        '${dir.path}/expensewise_receipt_${DateTime.now().millisecondsSinceEpoch}.png');
    await file.writeAsBytes(bytes);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Receipt saved to ${file.path}')),
      );
    }
  }

  // ---------- add item to custom invoice ----------
  void _addItem() {
    final desc = _itemDescController.text.trim();
    final qty = int.tryParse(_itemQtyController.text.trim()) ?? 1;
    final price = double.tryParse(_itemPriceController.text.trim()) ?? 0;

    if (desc.isEmpty || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid item details')),
      );
      return;
    }

    setState(() {
      _items.add(InvoiceItem(description: desc, quantity: qty, unitPrice: price));
      _itemDescController.clear();
      _itemQtyController.text = '1';
      _itemPriceController.clear();
    });
  }

  // =====================================================================
  // BUILD
  // =====================================================================
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(_showCustomInvoice ? 'Create Invoice' : 'Receipt'),
        actions: [
          if (widget.transaction != null)
            TextButton.icon(
              onPressed: () => setState(() => _showCustomInvoice = !_showCustomInvoice),
              icon: Icon(
                _showCustomInvoice ? Icons.receipt_long_rounded : Icons.edit_note_rounded,
                size: 20,
              ),
              label: Text(_showCustomInvoice ? 'Receipt' : 'Invoice'),
            ),
        ],
      ),
      body: Column(
        children: [
          // ---- scrollable receipt card ----
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                children: [
                  // The capturable receipt
                  RepaintBoundary(
                    key: _receiptKey,
                    child: _showCustomInvoice
                        ? _buildCustomInvoiceCard(isDark)
                        : _buildTransactionReceiptCard(isDark),
                  ),

                  // Custom invoice form (below the card, not captured)
                  if (_showCustomInvoice) ...[
                    const SizedBox(height: 24),
                    _buildCustomInvoiceForm(isDark),
                  ],
                ],
              ),
            ),
          ),

          // ---- action buttons ----
          _buildActionBar(isDark),
        ],
      ),
    );
  }

  // =====================================================================
  // TRANSACTION RECEIPT CARD
  // =====================================================================
  Widget _buildTransactionReceiptCard(bool isDark) {
    final txn = widget.transaction;
    if (txn == null) {
      return const Center(child: Text('No transaction data'));
    }

    final isCredit = txn.type == TransactionType.credit;
    final categoryData = AppConstants.getCategoryData(txn.category);
    final amountColor = isCredit ? AppTheme.accentGreen : AppTheme.accentRed;
    final badgeColor = isCredit
        ? AppTheme.accentGreen.withValues(alpha: 0.15)
        : AppTheme.accentRed.withValues(alpha: 0.15);
    final refId = 'EW-${txn.id.substring(0, 8).toUpperCase()}';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.08),
            blurRadius: 32,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // ---------- gradient header ----------
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryColor,
                  AppTheme.primaryColor.withValues(alpha: 0.85),
                  AppTheme.secondaryColor.withValues(alpha: 0.7),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                // App logo
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'ExpenseWise',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Transaction Receipt',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1, end: 0),

          // ---------- body ----------
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(
              children: [
                // Type badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isCredit ? 'CREDIT' : 'DEBIT',
                    style: TextStyle(
                      color: amountColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ).animate().fadeIn(delay: 150.ms, duration: 350.ms).scale(begin: const Offset(0.8, 0.8)),

                const SizedBox(height: 16),

                // Amount
                Text(
                  '${isCredit ? '+' : '-'} ${Formatters.currency(txn.amount)}',
                  style: TextStyle(
                    color: amountColor,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ).animate().fadeIn(delay: 250.ms, duration: 400.ms),

                const SizedBox(height: 20),

                // Divider with dots
                _dottedDivider(isDark),

                const SizedBox(height: 20),

                // Details rows
                _detailRow(
                  isDark,
                  icon: Icons.text_snippet_rounded,
                  label: 'Title',
                  value: txn.title,
                ),
                if (txn.description != null && txn.description!.isNotEmpty)
                  _detailRow(
                    isDark,
                    icon: Icons.notes_rounded,
                    label: 'Description',
                    value: txn.description!,
                  ),
                _detailRow(
                  isDark,
                  icon: Icons.calendar_today_rounded,
                  label: 'Date',
                  value: Formatters.date(txn.date),
                ),
                _detailRow(
                  isDark,
                  icon: Icons.access_time_rounded,
                  label: 'Time',
                  value: Formatters.time(txn.date),
                ),
                _detailRow(
                  isDark,
                  icon: categoryData.icon,
                  label: 'Category',
                  value: categoryData.name,
                  iconColor: categoryData.color,
                ),
                _detailRow(
                  isDark,
                  icon: Icons.tag_rounded,
                  label: 'Ref ID',
                  value: refId,
                  isLast: true,
                ),

                const SizedBox(height: 20),
                _dottedDivider(isDark),
                const SizedBox(height: 16),

                // Footer
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      size: 14,
                      color: isDark
                          ? AppTheme.textSecondaryDark
                          : AppTheme.textSecondaryLight,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Powered by ExpenseWise',
                      style: TextStyle(
                        color: isDark
                            ? AppTheme.textSecondaryDark
                            : AppTheme.textSecondaryLight,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.05, end: 0);
  }

  // =====================================================================
  // CUSTOM INVOICE CARD (the captured part)
  // =====================================================================
  Widget _buildCustomInvoiceCard(bool isDark) {
    final subtotal = _items.fold<double>(0, (s, i) => s + i.total);
    final taxPercent = double.tryParse(_taxPercentController.text.trim()) ?? 0;
    final taxAmount = subtotal * taxPercent / 100;
    final grandTotal = subtotal + taxAmount;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.08),
            blurRadius: 32,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryColor,
                  AppTheme.secondaryColor.withValues(alpha: 0.7),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.receipt_long_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'ExpenseWise',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'INVOICE',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Party & date row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Billed To',
                            style: TextStyle(
                              color: isDark
                                  ? AppTheme.textSecondaryDark
                                  : AppTheme.textSecondaryLight,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _partyNameController.text.trim().isEmpty
                                ? 'N/A'
                                : _partyNameController.text.trim(),
                            style: TextStyle(
                              color: isDark
                                  ? AppTheme.textPrimaryDark
                                  : AppTheme.textPrimaryLight,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Date',
                          style: TextStyle(
                            color: isDark
                                ? AppTheme.textSecondaryDark
                                : AppTheme.textSecondaryLight,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          Formatters.date(_invoiceDate),
                          style: TextStyle(
                            color: isDark
                                ? AppTheme.textPrimaryDark
                                : AppTheme.textPrimaryLight,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 20),
                _dottedDivider(isDark),
                const SizedBox(height: 16),

                // Table header
                Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        'Item',
                        style: TextStyle(
                          color: isDark
                              ? AppTheme.textSecondaryDark
                              : AppTheme.textSecondaryLight,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Text(
                        'Qty',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark
                              ? AppTheme.textSecondaryDark
                              : AppTheme.textSecondaryLight,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        'Price',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: isDark
                              ? AppTheme.textSecondaryDark
                              : AppTheme.textSecondaryLight,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        'Total',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          color: isDark
                              ? AppTheme.textSecondaryDark
                              : AppTheme.textSecondaryLight,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Divider(
                  height: 1,
                  color: isDark
                      ? const Color(0xFF252A45)
                      : const Color(0xFFE8E9F0),
                ),
                const SizedBox(height: 8),

                // Items
                if (_items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: Text(
                        'No items added yet',
                        style: TextStyle(
                          color: isDark
                              ? AppTheme.textSecondaryDark
                              : AppTheme.textSecondaryLight,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  )
                else
                  ...List.generate(_items.length, (i) {
                    final item = _items[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Text(
                              item.description,
                              style: TextStyle(
                                color: isDark
                                    ? AppTheme.textPrimaryDark
                                    : AppTheme.textPrimaryLight,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 1,
                            child: Text(
                              '${item.quantity}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDark
                                    ? AppTheme.textPrimaryDark
                                    : AppTheme.textPrimaryLight,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              Formatters.currency(item.unitPrice),
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: isDark
                                    ? AppTheme.textSecondaryDark
                                    : AppTheme.textSecondaryLight,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              Formatters.currency(item.total),
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: isDark
                                    ? AppTheme.textPrimaryDark
                                    : AppTheme.textPrimaryLight,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                const SizedBox(height: 12),
                _dottedDivider(isDark),
                const SizedBox(height: 12),

                // Subtotal
                _summaryRow(isDark, 'Subtotal', Formatters.currency(subtotal)),
                if (taxPercent > 0)
                  _summaryRow(
                    isDark,
                    'Tax (${taxPercent.toStringAsFixed(1)}%)',
                    Formatters.currency(taxAmount),
                  ),
                const SizedBox(height: 8),
                Divider(
                  height: 1,
                  color: isDark
                      ? const Color(0xFF252A45)
                      : const Color(0xFFE8E9F0),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Grand Total',
                      style: TextStyle(
                        color: isDark
                            ? AppTheme.textPrimaryDark
                            : AppTheme.textPrimaryLight,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      Formatters.currency(grandTotal),
                      style: const TextStyle(
                        color: AppTheme.primaryColor,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),
                _dottedDivider(isDark),
                const SizedBox(height: 14),

                // Footer
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      size: 14,
                      color: isDark
                          ? AppTheme.textSecondaryDark
                          : AppTheme.textSecondaryLight,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Powered by ExpenseWise',
                      style: TextStyle(
                        color: isDark
                            ? AppTheme.textSecondaryDark
                            : AppTheme.textSecondaryLight,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // CUSTOM INVOICE FORM (not captured in screenshot)
  // =====================================================================
  Widget _buildCustomInvoiceForm(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Invoice Details',
          style: TextStyle(
            color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),

        // Party name
        TextField(
          controller: _partyNameController,
          decoration: const InputDecoration(
            hintText: 'Party / Client name',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),

        // Date picker
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _invoiceDate,
              firstDate: DateTime(2020),
              lastDate: DateTime(2030),
            );
            if (picked != null) setState(() => _invoiceDate = picked);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.inputDark : AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 20,
                  color: isDark
                      ? AppTheme.textSecondaryDark
                      : AppTheme.textSecondaryLight,
                ),
                const SizedBox(width: 14),
                Text(
                  Formatters.date(_invoiceDate),
                  style: TextStyle(
                    color: isDark
                        ? AppTheme.textPrimaryDark
                        : AppTheme.textPrimaryLight,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Tax percent
        TextField(
          controller: _taxPercentController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            hintText: 'Tax %',
            prefixIcon: Icon(Icons.percent_rounded),
          ),
          onChanged: (_) => setState(() {}),
        ),

        const SizedBox(height: 24),
        Text(
          'Add Item',
          style: TextStyle(
            color: isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),

        TextField(
          controller: _itemDescController,
          decoration: const InputDecoration(
            hintText: 'Item description',
            prefixIcon: Icon(Icons.description_outlined),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _itemQtyController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'Qty'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: TextField(
                controller: _itemPriceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(hintText: 'Unit price'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _addItem,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Item'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryColor,
              side: const BorderSide(color: AppTheme.primaryColor),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),

        // List of added items (editable)
        if (_items.isNotEmpty) ...[
          const SizedBox(height: 16),
          ...List.generate(_items.length, (i) {
            final item = _items[i];
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.description}  x${item.quantity}',
                      style: TextStyle(
                        color: isDark
                            ? AppTheme.textPrimaryDark
                            : AppTheme.textPrimaryLight,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    Formatters.currency(item.total),
                    style: TextStyle(
                      color: isDark
                          ? AppTheme.textPrimaryDark
                          : AppTheme.textPrimaryLight,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => setState(() => _items.removeAt(i)),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppTheme.accentRed.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    ).animate().fadeIn(duration: 300.ms);
  }

  // =====================================================================
  // ACTION BAR (share / download)
  // =====================================================================
  Widget _buildActionBar(bool isDark) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        16 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.cardLight,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Download
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _isCapturing ? null : _downloadReceipt,
              icon: const Icon(Icons.download_rounded, size: 20),
              label: const Text('Download'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
                side: const BorderSide(color: AppTheme.primaryColor),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Share
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _isCapturing ? null : _shareReceipt,
              icon: _isCapturing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.share_rounded, size: 20),
              label: Text(_isCapturing ? 'Processing...' : 'Share'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // HELPERS
  // =====================================================================

  Widget _detailRow(
    bool isDark, {
    required IconData icon,
    required String label,
    required String value,
    Color? iconColor,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: (iconColor ?? AppTheme.primaryColor).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 18,
              color: iconColor ?? AppTheme.primaryColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: isDark
                        ? AppTheme.textSecondaryDark
                        : AppTheme.textSecondaryLight,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: isDark
                        ? AppTheme.textPrimaryDark
                        : AppTheme.textPrimaryLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(bool isDark, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isDark
                  ? AppTheme.textSecondaryDark
                  : AppTheme.textSecondaryLight,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: isDark
                  ? AppTheme.textPrimaryDark
                  : AppTheme.textPrimaryLight,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dottedDivider(bool isDark) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dotWidth = 4.0;
        final dotSpacing = 5.0;
        final count = (constraints.maxWidth / (dotWidth + dotSpacing)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(count, (_) {
            return Container(
              width: dotWidth,
              height: 1.5,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF252A45)
                    : const Color(0xFFE0E1E8),
                borderRadius: BorderRadius.circular(1),
              ),
            );
          }),
        );
      },
    );
  }
}
