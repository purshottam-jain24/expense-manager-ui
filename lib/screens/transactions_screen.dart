import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/constants.dart';
import '../utils/extensions.dart';
import 'add_transaction_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen>
    with SingleTickerProviderStateMixin {
  bool _isSearchVisible = false;
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  int _selectedFilterIndex = 0; // 0=All, 1=Income, 2=Expense
  String? _selectedCategory;

  // Multi-select
  bool _isSelectionMode = false;
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TransactionProvider>().loadTransactions();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _enterSelectionMode(String id) {
    setState(() {
      _isSelectionMode = true;
      _selectedIds.add(id);
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) _isSelectionMode = false;
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _selectAll(List<Transaction> transactions) {
    setState(() {
      if (_selectedIds.length == transactions.length) {
        _selectedIds.clear();
        _isSelectionMode = false;
      } else {
        _selectedIds.addAll(transactions.map((t) => t.id));
      }
    });
  }

  Future<void> _deleteSelected() async {
    final count = _selectedIds.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Transactions'),
        content: Text(
          'Are you sure you want to delete $count transaction${count > 1 ? 's' : ''}? This cannot be undone.',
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
      final provider = context.read<TransactionProvider>();
      final ids = List<String>.from(_selectedIds);
      for (final id in ids) {
        await provider.deleteTransaction(id);
      }
      _exitSelectionMode();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$count transaction${count > 1 ? 's' : ''} deleted'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _onFilterChanged(int index) {
    setState(() => _selectedFilterIndex = index);
    final provider = context.read<TransactionProvider>();
    switch (index) {
      case 0:
        provider.setTypeFilter(null);
        break;
      case 1:
        provider.setTypeFilter(TransactionType.credit);
        break;
      case 2:
        provider.setTypeFilter(TransactionType.debit);
        break;
    }
  }

  void _onCategoryChanged(String? category) {
    setState(() => _selectedCategory = category);
    context.read<TransactionProvider>().setCategoryFilter(category);
  }

  void _toggleSearch() {
    setState(() {
      _isSearchVisible = !_isSearchVisible;
      if (!_isSearchVisible) {
        _searchController.clear();
        context.read<TransactionProvider>().setSearchQuery(null);
      }
    });
  }

  void _onSearchChanged(String query) {
    context.read<TransactionProvider>().setSearchQuery(
          query.isEmpty ? null : query,
        );
  }

  Future<void> _selectDateRange() async {
    final provider = context.read<TransactionProvider>();
    final now = DateTime.now();
    final lastDate = DateTime(now.year + 1, now.month, now.day);
    // Clamp initial range so it doesn't exceed lastDate
    final clampedEnd = provider.endDate.isAfter(lastDate)
        ? lastDate
        : provider.endDate;
    final clampedStart = provider.startDate.isAfter(clampedEnd)
        ? clampedEnd.subtract(const Duration(days: 30))
        : provider.startDate;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: lastDate,
      initialDateRange: DateTimeRange(
        start: clampedStart,
        end: clampedEnd,
      ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: context.colorScheme.copyWith(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              surface: context.colorScheme.surface,
              onSurface: context.colorScheme.onSurface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      provider.setDateRange(picked.start, picked.end.endOfDay);
    }
  }

  Future<void> _onRefresh() async {
    await context.read<TransactionProvider>().loadTransactions();
  }

  Future<void> _deleteTransaction(Transaction transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: Text(
          'Are you sure you want to delete "${transaction.title}"?',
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
      await context.read<TransactionProvider>().deleteTransaction(
            transaction.id,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Transaction deleted'),
            action: SnackBarAction(
              label: 'Undo',
              textColor: AppTheme.primaryColor,
              onPressed: () {
                context.read<TransactionProvider>().addTransaction(transaction);
              },
            ),
          ),
        );
      }
    }
  }

  void _navigateToAdd() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const AddTransactionScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  void _navigateToEdit(Transaction transaction) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(transaction: transaction),
      ),
    );
  }

  // Group transactions by date label
  Map<String, List<Transaction>> _groupByDate(List<Transaction> transactions) {
    final grouped = <String, List<Transaction>>{};
    for (final t in transactions) {
      final label = Formatters.relativeDate(t.date);
      grouped.putIfAbsent(label, () => []).add(t);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = context.colorScheme;

    return Scaffold(
      appBar: _buildAppBar(theme, colors),
      body: Column(
        children: [
          // Search bar (animated slide down)
          _buildSearchBar(colors),
          // Filter chips + category dropdown
          _buildFilterRow(colors),
          // Date range selector
          _buildDateRangeSelector(colors),
          // Transaction list
          Expanded(child: _buildTransactionList(colors)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAdd,
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(ThemeData theme, ColorScheme colors) {
    if (_isSelectionMode) {
      return AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: _exitSelectionMode,
        ),
        title: Text('${_selectedIds.length} selected'),
        actions: [
          Consumer<TransactionProvider>(
            builder: (context, provider, _) {
              final allSelected =
                  _selectedIds.length == provider.transactions.length;
              return IconButton(
                icon: Icon(
                  allSelected
                      ? Icons.deselect_rounded
                      : Icons.select_all_rounded,
                ),
                tooltip: allSelected ? 'Deselect All' : 'Select All',
                onPressed: () => _selectAll(provider.transactions),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_rounded, color: AppTheme.accentRed),
            tooltip: 'Delete Selected',
            onPressed: _selectedIds.isEmpty ? null : _deleteSelected,
          ),
          const SizedBox(width: 4),
        ],
      );
    }

    return AppBar(
      title: const Text('Transactions'),
      actions: [
        IconButton(
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) => RotationTransition(
              turns: Tween(begin: 0.75, end: 1.0).animate(animation),
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: Icon(
              _isSearchVisible ? Icons.close_rounded : Icons.search_rounded,
              key: ValueKey(_isSearchVisible),
            ),
          ),
          onPressed: _toggleSearch,
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildSearchBar(ColorScheme colors) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      height: _isSearchVisible ? 72 : 0,
      child: AnimatedOpacity(
        opacity: _isSearchVisible ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 250),
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              autofocus: false,
              decoration: InputDecoration(
                hintText: 'Search transactions...',
                prefixIcon: const Icon(Icons.search_rounded, size: 22),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 20),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterRow(ColorScheme colors) {
    final filterLabels = ['All', 'Income', 'Expense'];
    final filterIcons = [
      Icons.all_inclusive_rounded,
      Icons.arrow_downward_rounded,
      Icons.arrow_upward_rounded,
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          // Filter chips
          Expanded(
            child: SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: filterLabels.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final isSelected = _selectedFilterIndex == index;
                  return FilterChip(
                    selected: isSelected,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          filterIcons[index],
                          size: 16,
                          color: isSelected
                              ? AppTheme.primaryColor
                              : colors.onSurface.withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          filterLabels[index],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isSelected
                                ? AppTheme.primaryColor
                                : colors.onSurface.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                    onSelected: (_) => _onFilterChanged(index),
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: isSelected
                          ? const BorderSide(
                              color: AppTheme.primaryColor,
                              width: 1.5,
                            )
                          : BorderSide.none,
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Category dropdown
          _buildCategoryDropdown(colors),
        ],
      ),
    );
  }

  Widget _buildCategoryDropdown(ColorScheme colors) {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: _selectedCategory,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
          hint: Text(
            'Category',
            style: TextStyle(
              fontSize: 13,
              color: colors.onSurface.withValues(alpha: 0.6),
            ),
          ),
          isDense: true,
          borderRadius: BorderRadius.circular(16),
          items: [
            DropdownMenuItem<String?>(
              value: null,
              child: Text(
                'All Categories',
                style: TextStyle(
                  fontSize: 13,
                  color: colors.onSurface,
                ),
              ),
            ),
            ...AppConstants.categories.map(
              (cat) => DropdownMenuItem<String?>(
                value: cat.name,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(cat.icon, size: 16, color: cat.color),
                    const SizedBox(width: 8),
                    Text(
                      cat.name,
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          onChanged: _onCategoryChanged,
        ),
      ),
    );
  }

  Widget _buildDateRangeSelector(ColorScheme colors) {
    return Consumer<TransactionProvider>(
      builder: (context, provider, _) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: InkWell(
            onTap: _selectDateRange,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colors.onSurface.withValues(alpha: 0.08),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.calendar_month_rounded,
                      size: 18,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Date Range',
                          style: context.textTheme.labelMedium?.copyWith(
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${Formatters.dateShort(provider.startDate)} - ${Formatters.dateShort(provider.endDate)}',
                          style: context.textTheme.titleMedium?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.onSurface.withValues(alpha: 0.4),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTransactionList(ColorScheme colors) {
    return Consumer<TransactionProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.primaryColor),
          );
        }

        if (provider.error != null) {
          return _buildErrorState(provider.error!, colors);
        }

        final transactions = provider.transactions;

        if (transactions.isEmpty) {
          return _buildEmptyState(colors);
        }

        final grouped = _groupByDate(transactions);
        final dateKeys = grouped.keys.toList();

        return RefreshIndicator(
          onRefresh: _onRefresh,
          color: AppTheme.primaryColor,
          child: ListView.builder(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.only(bottom: 100),
            itemCount: dateKeys.length,
            itemBuilder: (context, sectionIndex) {
              final dateLabel = dateKeys[sectionIndex];
              final items = grouped[dateLabel]!;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Row(
                      children: [
                        Text(
                          dateLabel,
                          style: context.textTheme.labelLarge?.copyWith(
                            color:
                                colors.onSurface.withValues(alpha: 0.5),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Divider(
                            color:
                                colors.onSurface.withValues(alpha: 0.08),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${items.length} transaction${items.length != 1 ? 's' : ''}',
                          style: context.textTheme.labelMedium?.copyWith(
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Transaction items
                  ...items.asMap().entries.map((entry) {
                    final itemIndex = entry.key;
                    final transaction = entry.value;
                    return _buildTransactionItem(
                      transaction,
                      colors,
                      sectionIndex,
                      itemIndex,
                    );
                  }),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTransactionItem(
    Transaction transaction,
    ColorScheme colors,
    int sectionIndex,
    int itemIndex,
  ) {
    final categoryData = AppConstants.getCategoryData(transaction.category);
    final isCredit = transaction.type == TransactionType.credit;
    final isSelected = _selectedIds.contains(transaction.id);

    Widget card = GestureDetector(
      onTap: _isSelectionMode
          ? () => _toggleSelection(transaction.id)
          : () => _navigateToEdit(transaction),
      onLongPress: _isSelectionMode
          ? null
          : () => _enterSelectionMode(transaction.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withValues(alpha: 0.08)
              : colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryColor.withValues(alpha: 0.4)
                : colors.onSurface.withValues(alpha: 0.05),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            // Selection checkbox or category icon
            if (_isSelectionMode)
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.primaryColor.withValues(alpha: 0.15)
                      : colors.onSurface.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  color: isSelected
                      ? AppTheme.primaryColor
                      : colors.onSurface.withValues(alpha: 0.3),
                  size: 24,
                ),
              )
            else
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: categoryData.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  categoryData.icon,
                  color: categoryData.color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              // Title and category
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.title,
                      style: context.textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color:
                                categoryData.color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            transaction.category,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: categoryData.color,
                            ),
                          ),
                        ),
                        if (transaction.source == TransactionSource.sms) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.sms_rounded,
                            size: 12,
                            color:
                                colors.onSurface.withValues(alpha: 0.3),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Amount and time
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${isCredit ? '+' : '-'} ${Formatters.currency(transaction.amount)}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color:
                          isCredit ? AppTheme.accentGreen : AppTheme.accentRed,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Formatters.time(transaction.date),
                    style: context.textTheme.labelMedium?.copyWith(
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );  // end card

    // Wrap with Dismissible only when NOT in selection mode
    if (!_isSelectionMode) {
      return Dismissible(
        key: Key(transaction.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.accentRed.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.delete_outline_rounded, color: AppTheme.accentRed, size: 24),
              SizedBox(height: 4),
              Text('Delete', style: TextStyle(color: AppTheme.accentRed, fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        confirmDismiss: (_) async {
          await _deleteTransaction(transaction);
          return false;
        },
        child: card,
      );
    }

    return card;
  }

  Widget _buildEmptyState(ColorScheme colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_rounded,
                size: 56,
                color: AppTheme.primaryColor.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No transactions yet',
              style: context.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start tracking your expenses by tapping\nthe + button below',
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium?.copyWith(
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),
            OutlinedButton.icon(
              onPressed: _navigateToAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Transaction'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
                side: const BorderSide(color: AppTheme.primaryColor),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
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

  Widget _buildErrorState(String error, ColorScheme colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.accentRed.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 40,
                color: AppTheme.accentRed,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Something went wrong',
              style: context.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _onRefresh,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
