import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import 'dart:convert';

class ShortcutsScreen extends StatefulWidget {
  const ShortcutsScreen({super.key});

  @override
  State<ShortcutsScreen> createState() => _ShortcutsScreenState();
}

class _ShortcutsScreenState extends State<ShortcutsScreen> {
  List<Map<String, dynamic>> _shortcuts = [];
  bool _isLoading = true;

  static const _storageKey = 'quick_shortcuts';

  @override
  void initState() {
    super.initState();
    _loadShortcuts();
  }

  Future<void> _loadShortcuts() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_storageKey);
    if (data != null) {
      final list = jsonDecode(data) as List;
      _shortcuts = list.cast<Map<String, dynamic>>();
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveShortcuts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_shortcuts));
  }

  Future<void> _useShortcut(Map<String, dynamic> shortcut) async {
    HapticFeedback.mediumImpact();

    final txn = Transaction(
      id: const Uuid().v4(),
      title: shortcut['title'] as String,
      amount: (shortcut['amount'] as num).toDouble(),
      type: shortcut['isExpense'] == true
          ? TransactionType.debit
          : TransactionType.credit,
      source: TransactionSource.manual,
      category: shortcut['category'] as String,
      date: DateTime.now(),
    );

    await context.read<TransactionProvider>().addTransaction(txn);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${txn.title} - ${Formatters.currency(txn.amount)} added!',
          ),
          backgroundColor: AppTheme.accentGreen.withValues(alpha: 0.9),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showAddEditSheet({Map<String, dynamic>? shortcut, int? index}) {
    final titleController = TextEditingController(
      text: shortcut?['title'] as String? ?? '',
    );
    final amountController = TextEditingController(
      text: shortcut != null
          ? (shortcut['amount'] as num).toStringAsFixed(0)
          : '',
    );
    String category =
        shortcut?['category'] as String? ?? AppConstants.categories.first.name;
    bool isExpense = shortcut?['isExpense'] as bool? ?? true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final colors = Theme.of(ctx).colorScheme;
            final textTheme = Theme.of(ctx).textTheme;

            return Container(
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                left: 24,
                right: 24,
                top: 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.onSurface.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    shortcut != null ? 'Edit Shortcut' : 'New Shortcut',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Type toggle
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.onSurface.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setSheetState(() => isExpense = true),
                            child: Container(
                              margin: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: isExpense
                                    ? AppTheme.accentRed
                                        .withValues(alpha: 0.15)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(
                                  'Expense',
                                  style: TextStyle(
                                    fontWeight: isExpense
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isExpense
                                        ? AppTheme.accentRed
                                        : colors.onSurface
                                            .withValues(alpha: 0.5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setSheetState(() => isExpense = false),
                            child: Container(
                              margin: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: !isExpense
                                    ? AppTheme.accentGreen
                                        .withValues(alpha: 0.15)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(
                                  'Income',
                                  style: TextStyle(
                                    fontWeight: !isExpense
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: !isExpense
                                        ? AppTheme.accentGreen
                                        : colors.onSurface
                                            .withValues(alpha: 0.5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Title
                  TextField(
                    controller: titleController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      hintText: 'e.g., Metro Ticket',
                      prefixIcon: Icon(Icons.label_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Amount
                  TextField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      hintText: '0.00',
                      prefixIcon: Icon(Icons.currency_rupee_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Category
                  Text(
                    'Category',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: AppConstants.categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final cat = AppConstants.categories[i];
                        final selected = cat.name == category;
                        return GestureDetector(
                          onTap: () =>
                              setSheetState(() => category = cat.name),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? cat.color.withValues(alpha: 0.15)
                                  : colors.onSurface.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(10),
                              border: selected
                                  ? Border.all(
                                      color: cat.color.withValues(alpha: 0.5))
                                  : null,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(cat.icon,
                                    size: 16,
                                    color: selected
                                        ? cat.color
                                        : colors.onSurface
                                            .withValues(alpha: 0.5)),
                                const SizedBox(width: 6),
                                Text(
                                  cat.name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: selected
                                        ? cat.color
                                        : colors.onSurface
                                            .withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Save button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: () {
                        final title = titleController.text.trim();
                        final amount =
                            double.tryParse(amountController.text.trim());
                        if (title.isEmpty || amount == null || amount <= 0) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Please fill in title and amount'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        }

                        final data = {
                          'title': title,
                          'amount': amount,
                          'category': category,
                          'isExpense': isExpense,
                        };

                        setState(() {
                          if (index != null) {
                            _shortcuts[index] = data;
                          } else {
                            _shortcuts.add(data);
                          }
                        });
                        _saveShortcuts();
                        Navigator.of(ctx).pop();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        shortcut != null ? 'Update' : 'Save Shortcut',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _deleteShortcut(int index) {
    setState(() => _shortcuts.removeAt(index));
    _saveShortcuts();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick Shortcuts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddEditSheet(),
            tooltip: 'Add Shortcut',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : _shortcuts.isEmpty
              ? _buildEmptyState(colors)
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.3,
                    ),
                    itemCount: _shortcuts.length,
                    itemBuilder: (context, index) {
                      final shortcut = _shortcuts[index];
                      return _buildShortcutCard(
                          shortcut, index, isDark, colors);
                    },
                  ),
                ),
      floatingActionButton: _shortcuts.isNotEmpty
          ? FloatingActionButton(
              onPressed: () => _showAddEditSheet(),
              child: const Icon(Icons.add_rounded),
            )
          : null,
    );
  }

  Widget _buildShortcutCard(Map<String, dynamic> shortcut, int index,
      bool isDark, ColorScheme colors) {
    final cat = AppConstants.getCategoryData(shortcut['category'] as String);
    final isExpense = shortcut['isExpense'] as bool;
    final amount = (shortcut['amount'] as num).toDouble();

    return GestureDetector(
      onTap: () => _useShortcut(shortcut),
      onLongPress: () {
        HapticFeedback.mediumImpact();
        showModalBottomSheet(
          context: context,
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.edit_rounded),
                  title: const Text('Edit'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _showAddEditSheet(shortcut: shortcut, index: index);
                  },
                ),
                ListTile(
                  leading:
                      const Icon(Icons.delete_rounded, color: AppTheme.accentRed),
                  title: const Text('Delete',
                      style: TextStyle(color: AppTheme.accentRed)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _deleteShortcut(index);
                  },
                ),
              ],
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: cat.color.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: cat.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(cat.icon, color: cat.color, size: 18),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isExpense
                        ? AppTheme.accentRed.withValues(alpha: 0.1)
                        : AppTheme.accentGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    isExpense
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 14,
                    color: isExpense ? AppTheme.accentRed : AppTheme.accentGreen,
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shortcut['title'] as String,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppTheme.textPrimaryDark
                        : AppTheme.textPrimaryLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  Formatters.currency(amount),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: isExpense ? AppTheme.accentRed : AppTheme.accentGreen,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.flash_on_rounded,
                size: 48,
                color: AppTheme.primaryColor.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No Shortcuts Yet',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'Create quick shortcuts to add\nfrequent transactions in one tap',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: colors.onSurface.withValues(alpha: 0.6),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: () => _showAddEditSheet(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create Shortcut'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
