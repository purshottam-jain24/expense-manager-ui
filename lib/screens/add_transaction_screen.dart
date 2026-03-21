import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../providers/transaction_provider.dart';
import '../providers/account_provider.dart';
import '../models/transaction.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';

class AddTransactionScreen extends StatefulWidget {
  final Transaction? transaction;
  final TransactionType? initialType;
  const AddTransactionScreen({super.key, this.transaction, this.initialType});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _amountFocusNode = FocusNode();

  late AnimationController _tabAnimController;
  late Animation<double> _tabSlideAnimation;

  bool _isExpense = true;
  String _selectedCategory = AppConstants.categories.first.name;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay? _selectedTime;
  bool _isSaving = false;
  String? _selectedAccountId;

  bool get _isEditing => widget.transaction != null;

  @override
  void initState() {
    super.initState();
    _tabAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _tabSlideAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _tabAnimController, curve: Curves.easeInOutCubic),
    );

    if (widget.initialType != null) {
      _isExpense = widget.initialType == TransactionType.debit;
      if (!_isExpense) _tabAnimController.value = 1.0;
    }

    if (_isEditing) {
      final t = widget.transaction!;
      _amountController.text = t.amount.toStringAsFixed(2);
      _titleController.text = t.title;
      _descriptionController.text = t.description ?? '';
      _isExpense = t.type == TransactionType.debit;
      _selectedCategory = t.category;
      _selectedDate = t.date;
      // Restore time if non-midnight
      if (t.date.hour != 0 || t.date.minute != 0) {
        _selectedTime = TimeOfDay(hour: t.date.hour, minute: t.date.minute);
      }
      if (!_isExpense) {
        _tabAnimController.value = 1.0;
      }
    }

    // Set account from provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final txnProvider = context.read<TransactionProvider>();
      setState(() => _selectedAccountId = txnProvider.activeAccountId);
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _amountFocusNode.dispose();
    _tabAnimController.dispose();
    super.dispose();
  }

  void _toggleType(bool isExpense) {
    if (_isExpense == isExpense) return;
    setState(() => _isExpense = isExpense);
    if (isExpense) {
      _tabAnimController.reverse();
    } else {
      _tabAnimController.forward();
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      builder: (context, child) {
        final colors = Theme.of(context).colorScheme;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: colors.copyWith(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              surface: colors.surface,
              onSurface: colors.onSurface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        final time = _selectedTime;
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          time?.hour ?? 0,
          time?.minute ?? 0,
        );
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        final colors = Theme.of(context).colorScheme;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: colors.copyWith(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              surface: colors.surface,
              onSurface: colors.onSurface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
        _selectedDate = DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day,
          picked.hour,
          picked.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final provider = context.read<TransactionProvider>();
      final amount = double.parse(
        _amountController.text.replaceAll(',', ''),
      );

      if (_isEditing) {
        final updated = widget.transaction!.copyWith(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          amount: amount,
          type: _isExpense ? TransactionType.debit : TransactionType.credit,
          category: _selectedCategory,
          date: _selectedDate,
          updatedAt: DateTime.now(),
        );
        await provider.updateTransaction(updated);
      } else {
        final transaction = Transaction(
          id: const Uuid().v4(),
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          amount: amount,
          type: _isExpense ? TransactionType.debit : TransactionType.credit,
          source: TransactionSource.manual,
          category: _selectedCategory,
          date: _selectedDate,
          accountId: _selectedAccountId ?? context.read<TransactionProvider>().activeAccountId,
        );
        await provider.addTransaction(transaction);
      }

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Transaction updated successfully'
                  : 'Transaction added successfully',
            ),
            backgroundColor: AppTheme.accentGreen.withValues(alpha: 0.9),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.accentRed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text(
          'Are you sure you want to delete this transaction? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.accentRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context
          .read<TransactionProvider>()
          .deleteTransaction(widget.transaction!.id);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction deleted')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Transaction' : 'Add Transaction'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              color: AppTheme.accentRed,
              onPressed: _delete,
              tooltip: 'Delete',
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            const SizedBox(height: 8),
            // Type toggle (Expense / Income)
            _buildTypeToggle(colors, textTheme),
            const SizedBox(height: 28),
            // Amount input
            _buildAmountInput(colors, textTheme),
            const SizedBox(height: 24),
            // Title field
            _buildTitleField(colors, textTheme),
            const SizedBox(height: 24),
            // Category selector
            _buildCategorySelector(colors, textTheme),
            const SizedBox(height: 24),
            // Date picker
            _buildDatePicker(colors, textTheme),
            const SizedBox(height: 16),
            // Time picker (optional)
            _buildTimePicker(colors, textTheme),
            const SizedBox(height: 16),
            // Account selector
            _buildAccountSelector(colors, textTheme),
            const SizedBox(height: 24),
            // Description field
            _buildDescriptionField(colors, textTheme),
            const SizedBox(height: 36),
            // Save button
            _buildSaveButton(colors, textTheme),
            // Delete button (editing only)
            if (_isEditing) ...[
              const SizedBox(height: 12),
              _buildDeleteButton(colors),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeToggle(ColorScheme colors, TextTheme textTheme) {
    return AnimatedBuilder(
      animation: _tabSlideAnimation,
      builder: (context, _) {
        return Container(
          height: 56,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Stack(
            children: [
              // Sliding indicator
              AnimatedAlign(
                alignment: _isExpense
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOutCubic,
                child: Container(
                  width: (MediaQuery.of(context).size.width - 40) / 2,
                  height: 48,
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isExpense
                          ? [
                              AppTheme.accentRed.withValues(alpha: 0.2),
                              AppTheme.accentRed.withValues(alpha: 0.1),
                            ]
                          : [
                              AppTheme.accentGreen.withValues(alpha: 0.2),
                              AppTheme.accentGreen.withValues(alpha: 0.1),
                            ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _isExpense
                          ? AppTheme.accentRed.withValues(alpha: 0.3)
                          : AppTheme.accentGreen.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              // Buttons row
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _toggleType(true),
                      behavior: HitTestBehavior.opaque,
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.arrow_upward_rounded,
                              size: 20,
                              color: _isExpense
                                  ? AppTheme.accentRed
                                  : colors.onSurface.withValues(alpha: 0.4),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Expense',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: _isExpense
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _isExpense
                                    ? AppTheme.accentRed
                                    : colors.onSurface.withValues(alpha: 0.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _toggleType(false),
                      behavior: HitTestBehavior.opaque,
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.arrow_downward_rounded,
                              size: 20,
                              color: !_isExpense
                                  ? AppTheme.accentGreen
                                  : colors.onSurface.withValues(alpha: 0.4),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Income',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: !_isExpense
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: !_isExpense
                                    ? AppTheme.accentGreen
                                    : colors.onSurface.withValues(alpha: 0.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAmountInput(ColorScheme colors, TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Amount',
          style: textTheme.labelLarge?.copyWith(
            color: colors.onSurface.withValues(alpha: 0.6),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: colors.onSurface.withValues(alpha: 0.06),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: child,
                ),
                child: Text(
                  '\u20B9',
                  key: ValueKey(_isExpense),
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: _isExpense
                        ? AppTheme.accentRed
                        : AppTheme.accentGreen,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _amountController,
                  focusNode: _amountFocusNode,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: textTheme.displayMedium?.copyWith(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                  decoration: InputDecoration(
                    hintText: '0.00',
                    hintStyle: textTheme.displayMedium?.copyWith(
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface.withValues(alpha: 0.15),
                      letterSpacing: -1,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    fillColor: Colors.transparent,
                    filled: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter an amount';
                    }
                    final parsed =
                        double.tryParse(value.replaceAll(',', ''));
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a valid amount';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTitleField(ColorScheme colors, TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Title',
          style: textTheme.labelLarge?.copyWith(
            color: colors.onSurface.withValues(alpha: 0.6),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _titleController,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'e.g., Grocery shopping',
            prefixIcon: Icon(Icons.edit_rounded, size: 20),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Enter a title';
            }
            if (value.trim().length < 2) {
              return 'Title must be at least 2 characters';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildCategorySelector(ColorScheme colors, TextTheme textTheme) {
    final incomeCategories = {
      'Salary',
      'Freelance',
      'Investment',
      'Gift',
      'Transfer',
      'Other',
    };
    final filteredCategories = _isExpense
        ? AppConstants.categories
            .where(
                (c) => !{'Salary', 'Freelance', 'Investment'}.contains(c.name))
            .toList()
        : AppConstants.categories
            .where((c) => incomeCategories.contains(c.name))
            .toList();

    // Reset selection if current category not in filtered list
    if (!filteredCategories.any((c) => c.name == _selectedCategory)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() => _selectedCategory = filteredCategories.first.name);
        }
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Category',
          style: textTheme.labelLarge?.copyWith(
            color: colors.onSurface.withValues(alpha: 0.6),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: filteredCategories.map((cat) {
            final isSelected = _selectedCategory == cat.name;
            return GestureDetector(
              onTap: () => setState(() => _selectedCategory = cat.name),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? cat.color.withValues(alpha: 0.18)
                      : colors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? cat.color.withValues(alpha: 0.5)
                        : colors.onSurface.withValues(alpha: 0.06),
                    width: isSelected ? 1.8 : 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: cat.color.withValues(alpha: 0.15),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      cat.icon,
                      size: 18,
                      color: isSelected
                          ? cat.color
                          : colors.onSurface.withValues(alpha: 0.5),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      cat.name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? cat.color
                            : colors.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    if (isSelected) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: cat.color,
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDatePicker(ColorScheme colors, TextTheme textTheme) {
    final now = DateTime.now();
    final isToday = _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Date',
          style: textTheme.labelLarge?.copyWith(
            color: colors.onSurface.withValues(alpha: 0.6),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colors.onSurface.withValues(alpha: 0.06),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.calendar_today_rounded,
                    size: 20,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isToday)
                        Text(
                          'Today',
                          style: textTheme.labelMedium?.copyWith(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      Text(
                        '${_selectedDate.day.toString().padLeft(2, '0')} '
                        '${_monthName(_selectedDate.month)} '
                        '${_selectedDate.year}',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.onSurface.withValues(alpha: 0.3),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimePicker(ColorScheme colors, TextTheme textTheme) {
    final hasTime = _selectedTime != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Time',
              style: textTheme.labelLarge?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.6),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '(optional)',
              style: textTheme.labelMedium?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.3),
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: _pickTime,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colors.onSurface.withValues(alpha: 0.06),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.access_time_rounded,
                    size: 20,
                    color: hasTime
                        ? AppTheme.secondaryColor
                        : colors.onSurface.withValues(alpha: 0.4),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    hasTime
                        ? _selectedTime!.format(context)
                        : 'No time set',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: hasTime
                          ? null
                          : colors.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                ),
                if (hasTime)
                  GestureDetector(
                    onTap: () => setState(() {
                      _selectedTime = null;
                      _selectedDate = DateTime(
                        _selectedDate.year,
                        _selectedDate.month,
                        _selectedDate.day,
                      );
                    }),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: colors.onSurface.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: colors.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.onSurface.withValues(alpha: 0.3),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccountSelector(ColorScheme colors, TextTheme textTheme) {
    return Consumer<AccountProvider>(
      builder: (context, accountProvider, _) {
        final accounts = accountProvider.accounts;
        if (accounts.isEmpty) return const SizedBox.shrink();

        final activeId = _selectedAccountId ??
            context.read<TransactionProvider>().activeAccountId;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Account',
              style: textTheme.labelLarge?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.6),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: accounts.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final account = accounts[index];
                  final isSelected = activeId == account.id;
                  return GestureDetector(
                    onTap: () =>
                        setState(() => _selectedAccountId = account.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? account.color.withValues(alpha: 0.15)
                            : colors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? account.color.withValues(alpha: 0.5)
                              : colors.onSurface.withValues(alpha: 0.06),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(account.icon,
                              size: 16,
                              color: isSelected
                                  ? account.color
                                  : colors.onSurface.withValues(alpha: 0.5)),
                          const SizedBox(width: 8),
                          Text(
                            account.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? account.color
                                  : colors.onSurface.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDescriptionField(ColorScheme colors, TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Notes',
              style: textTheme.labelLarge?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.6),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '(optional)',
              style: textTheme.labelMedium?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.3),
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _descriptionController,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Add a note about this transaction...',
            prefixIcon: Padding(
              padding: EdgeInsets.only(bottom: 48),
              child: Icon(Icons.notes_rounded, size: 20),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSaveButton(ColorScheme colors, TextTheme textTheme) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _save,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppTheme.primaryColor.withValues(alpha: 0.4),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _isSaving
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _isEditing ? Icons.check_rounded : Icons.add_rounded,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isEditing
                          ? 'Update Transaction'
                          : 'Save Transaction',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildDeleteButton(ColorScheme colors) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: _delete,
        icon: const Icon(Icons.delete_outline_rounded, size: 20),
        label: const Text(
          'Delete Transaction',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.accentRed,
          side: BorderSide(
            color: AppTheme.accentRed.withValues(alpha: 0.4),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  String _monthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }
}
