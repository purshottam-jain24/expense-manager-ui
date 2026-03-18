import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/earning_provider.dart';
import '../models/earning.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

IconData _earningTypeIcon(EarningType type) {
  switch (type) {
    case EarningType.salary:
      return Icons.account_balance_wallet_rounded;
    case EarningType.freelance:
      return Icons.work_rounded;
    case EarningType.client:
      return Icons.business_center_rounded;
    case EarningType.investment:
      return Icons.trending_up_rounded;
    case EarningType.refund:
      return Icons.replay_rounded;
    case EarningType.other:
      return Icons.more_horiz_rounded;
  }
}

Color _earningTypeColor(EarningType type) {
  switch (type) {
    case EarningType.salary:
      return const Color(0xFF00E676);
    case EarningType.freelance:
      return const Color(0xFF00D2FF);
    case EarningType.client:
      return const Color(0xFF6C63FF);
    case EarningType.investment:
      return const Color(0xFFFFAB40);
    case EarningType.refund:
      return const Color(0xFFFF4081);
    case EarningType.other:
      return const Color(0xFF90A4AE);
  }
}

String _earningTypeLabel(EarningType type) {
  switch (type) {
    case EarningType.salary:
      return 'Salary';
    case EarningType.freelance:
      return 'Freelance';
    case EarningType.client:
      return 'Client';
    case EarningType.investment:
      return 'Investment';
    case EarningType.refund:
      return 'Refund';
    case EarningType.other:
      return 'Other';
  }
}

// ---------------------------------------------------------------------------
// EarningsScreen
// ---------------------------------------------------------------------------

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  EarningType? _selectedFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EarningProvider>().loadEarnings();
    });
  }

  List<Earning> _applyFilter(List<Earning> earnings) {
    if (_selectedFilter == null) return earnings;
    return earnings.where((e) => e.type == _selectedFilter).toList();
  }

  double _computeMonthOverMonthChange(EarningProvider provider) {
    final currentTotal = provider.totalEarnings;
    if (currentTotal == 0) return 0;

    final now = DateTime.now();
    final prevStart = DateTime(now.year, now.month - 1, 1);
    final prevEnd = DateTime(now.year, now.month, 0, 23, 59, 59);

    double prevTotal = 0;
    for (final e in provider.earnings) {
      if (e.date.isAfter(prevStart.subtract(const Duration(seconds: 1))) &&
          e.date.isBefore(prevEnd.add(const Duration(seconds: 1)))) {
        prevTotal += e.amount;
      }
    }

    if (prevTotal == 0) return 100;
    return ((currentTotal - prevTotal) / prevTotal) * 100;
  }

  Future<void> _pickDateRange() async {
    final provider = context.read<EarningProvider>();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(
        start: provider.startDate,
        end: provider.endDate,
      ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppTheme.accentGreen,
                  onPrimary: Colors.white,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      provider.setDateRange(picked.start, picked.end);
    }
  }

  void _showAddEarningSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<EarningProvider>(),
        child: const _AddEarningSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Earnings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.date_range_rounded),
            tooltip: 'Select date range',
            onPressed: _pickDateRange,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddEarningSheet,
        child: const Icon(Icons.add_rounded, size: 28),
      ).animate().scale(
            delay: 300.ms,
            duration: 400.ms,
            curve: Curves.elasticOut,
          ),
      body: Consumer<EarningProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.accentGreen),
            );
          }

          final filtered = _applyFilter(provider.earnings);
          final momChange = _computeMonthOverMonthChange(provider);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // -- Summary card --
              SliverToBoxAdapter(
                child: _SummaryCard(
                  total: provider.totalEarnings,
                  momChange: momChange,
                  startDate: provider.startDate,
                  endDate: provider.endDate,
                ).animate().fadeIn(duration: 400.ms).slideY(
                      begin: 0.05,
                      end: 0,
                      duration: 400.ms,
                      curve: Curves.easeOut,
                    ),
              ),

              // -- Filter chips --
              SliverToBoxAdapter(
                child: _FilterChips(
                  selected: _selectedFilter,
                  onSelected: (type) {
                    setState(() => _selectedFilter = type);
                  },
                ).animate().fadeIn(delay: 100.ms, duration: 350.ms),
              ),

              // -- Date range label --
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 14,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${Formatters.dateShort(provider.startDate)} – ${Formatters.dateShort(provider.endDate)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const Spacer(),
                      Text(
                        '${filtered.length} entries',
                        style: theme.textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
              ),

              // -- Earning list / empty state --
              if (filtered.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyState(isDark: isDark),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  sliver: SliverList.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final earning = filtered[index];
                      return _EarningTile(
                        earning: earning,
                        onDismissed: () =>
                            provider.deleteEarning(earning.id),
                      )
                          .animate()
                          .fadeIn(
                            delay: (100 + index * 50).ms,
                            duration: 350.ms,
                          )
                          .slideX(
                            begin: 0.04,
                            end: 0,
                            delay: (100 + index * 50).ms,
                            duration: 350.ms,
                            curve: Curves.easeOut,
                          );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Summary Card
// ---------------------------------------------------------------------------

class _SummaryCard extends StatelessWidget {
  final double total;
  final double momChange;
  final DateTime startDate;
  final DateTime endDate;

  const _SummaryCard({
    required this.total,
    required this.momChange,
    required this.startDate,
    required this.endDate,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = momChange >= 0;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF00C853),
            Color(0xFF00E676),
            Color(0xFF69F0AE),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00E676).withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Total Earnings',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPositive
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${momChange.abs().toStringAsFixed(1)}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            Formatters.currency(total),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${Formatters.dateShort(startDate)} – ${Formatters.dateShort(endDate)}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Filter Chips
// ---------------------------------------------------------------------------

class _FilterChips extends StatelessWidget {
  final EarningType? selected;
  final ValueChanged<EarningType?> onSelected;

  const _FilterChips({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        children: [
          _buildChip(
            context: context,
            label: 'All',
            icon: Icons.all_inclusive_rounded,
            color: AppTheme.primaryColor,
            isSelected: selected == null,
            isDark: isDark,
            onTap: () => onSelected(null),
          ),
          ...EarningType.values.map(
            (type) => _buildChip(
              context: context,
              label: _earningTypeLabel(type),
              icon: _earningTypeIcon(type),
              color: _earningTypeColor(type),
              isSelected: selected == type,
              isDark: isDark,
              onTap: () => onSelected(selected == type ? null : type),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.2)
                : isDark
                    ? AppTheme.inputDark
                    : AppTheme.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: isSelected
                ? Border.all(color: color.withValues(alpha: 0.5), width: 1.5)
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: isSelected ? color : null),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? color : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Earning Tile
// ---------------------------------------------------------------------------

class _EarningTile extends StatelessWidget {
  final Earning earning;
  final VoidCallback onDismissed;

  const _EarningTile({required this.earning, required this.onDismissed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final typeColor = _earningTypeColor(earning.type);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Dismissible(
        key: ValueKey(earning.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(
            color: AppTheme.accentRed.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(
            Icons.delete_outline_rounded,
            color: AppTheme.accentRed,
          ),
        ),
        confirmDismiss: (_) async {
          return await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Earning'),
                  content: Text(
                    'Remove "${earning.title}" (${Formatters.currency(earning.amount)})?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.accentRed,
                      ),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              ) ??
              false;
        },
        onDismissed: (_) => onDismissed(),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.04)
                  : Colors.black.withValues(alpha: 0.04),
            ),
          ),
          child: Row(
            children: [
              // -- Icon badge --
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _earningTypeIcon(earning.type),
                  color: typeColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),

              // -- Title / subtitle --
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            earning.title,
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (earning.isRecurring) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.autorenew_rounded,
                                  size: 11,
                                  color: AppTheme.primaryColor,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  earning.recurringDay != null
                                      ? 'Day ${earning.recurringDay}'
                                      : 'Recurring',
                                  style: const TextStyle(
                                    color: AppTheme.primaryColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (earning.clientName != null &&
                            earning.clientName!.isNotEmpty) ...[
                          Icon(
                            Icons.person_outline_rounded,
                            size: 13,
                            color: theme.textTheme.bodyMedium?.color,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            earning.clientName!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 12,
                            ),
                          ),
                          Container(
                            width: 3,
                            height: 3,
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: theme.textTheme.bodyMedium?.color
                                      ?.withValues(alpha: 0.4) ??
                                  Colors.grey,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                        Text(
                          Formatters.relativeDate(earning.date),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // -- Amount --
              Text(
                '+${Formatters.currency(earning.amount)}',
                style: const TextStyle(
                  color: AppTheme.accentGreen,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty State
// ---------------------------------------------------------------------------

class _EmptyState extends StatelessWidget {
  final bool isDark;

  const _EmptyState({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppTheme.accentGreen.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.account_balance_wallet_outlined,
                size: 44,
                color: AppTheme.accentGreen.withValues(alpha: 0.5),
              ),
            )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scaleXY(begin: 1, end: 1.06, duration: 1800.ms)
                .then()
                .scaleXY(begin: 1.06, end: 1, duration: 1800.ms),
            const SizedBox(height: 24),
            Text(
              'No earnings yet',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the + button to record your first income entry.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Add Earning Bottom Sheet
// ---------------------------------------------------------------------------

class _AddEarningSheet extends StatefulWidget {
  const _AddEarningSheet();

  @override
  State<_AddEarningSheet> createState() => _AddEarningSheetState();
}

class _AddEarningSheetState extends State<_AddEarningSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _clientCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  EarningType _type = EarningType.salary;
  DateTime _date = DateTime.now();
  bool _isRecurring = false;
  int _recurringDay = 1;
  bool _isSaving = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _clientCtrl.dispose();
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppTheme.accentGreen,
                  onPrimary: Colors.white,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      await context.read<EarningProvider>().addEarning(
            title: _titleCtrl.text.trim(),
            clientName: _clientCtrl.text.trim().isEmpty
                ? null
                : _clientCtrl.text.trim(),
            description:
                _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
            amount: double.parse(_amountCtrl.text.trim()),
            type: _type,
            date: _date,
            isRecurring: _isRecurring,
            recurringDay: _isRecurring ? _recurringDay : null,
          );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle_rounded,
                    color: AppTheme.accentGreen, size: 20),
                SizedBox(width: 10),
                Text('Earning added successfully'),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save: $e'),
            backgroundColor: AppTheme.accentRed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bottomInset),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // -- Drag handle --
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.15)
                        : Colors.black.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // -- Header --
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.accentGreen.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.add_card_rounded,
                        color: AppTheme.accentGreen,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text('Add Earning', style: theme.textTheme.headlineMedium),
                  ],
                ),
                const SizedBox(height: 24),

                // -- Title --
                TextFormField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Title',
                    prefixIcon:
                        Icon(Icons.title_rounded, color: AppTheme.accentGreen),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Title is required' : null,
                ),
                const SizedBox(height: 14),

                // -- Client name --
                TextFormField(
                  controller: _clientCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Client name (optional)',
                    prefixIcon: Icon(Icons.person_outline_rounded,
                        color: AppTheme.secondaryColor),
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 14),

                // -- Amount --
                TextFormField(
                  controller: _amountCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Amount',
                    prefixIcon: Icon(Icons.currency_rupee_rounded,
                        color: AppTheme.accentGreen),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Amount is required';
                    }
                    final parsed = double.tryParse(v.trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a valid amount';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                // -- Type selector --
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Type',
                    style: theme.textTheme.labelLarge,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: EarningType.values.map((type) {
                    final isSelected = _type == type;
                    final color = _earningTypeColor(type);
                    return GestureDetector(
                      onTap: () => setState(() => _type = type),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? color.withValues(alpha: 0.2)
                              : isDark
                                  ? AppTheme.inputDark
                                  : AppTheme.surfaceLight,
                          borderRadius: BorderRadius.circular(12),
                          border: isSelected
                              ? Border.all(
                                  color: color.withValues(alpha: 0.5),
                                  width: 1.5,
                                )
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _earningTypeIcon(type),
                              size: 16,
                              color: isSelected ? color : null,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _earningTypeLabel(type),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected ? color : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),

                // -- Date picker --
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.inputDark : AppTheme.surfaceLight,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded,
                            size: 20, color: AppTheme.accentGreen),
                        const SizedBox(width: 12),
                        Text(
                          Formatters.dateWithDay(_date),
                          style: theme.textTheme.bodyLarge,
                        ),
                        const Spacer(),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: theme.textTheme.bodyMedium?.color,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // -- Recurring toggle --
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.inputDark : AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.autorenew_rounded,
                            size: 20,
                            color: _isRecurring
                                ? AppTheme.primaryColor
                                : theme.textTheme.bodyMedium?.color,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Recurring earning',
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                          Switch(
                            value: _isRecurring,
                            onChanged: (v) => setState(() => _isRecurring = v),
                          ),
                        ],
                      ),
                      if (_isRecurring) ...[
                        const Divider(height: 1),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              'Day of month:',
                              style: theme.textTheme.bodyMedium,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: 31,
                                  itemBuilder: (ctx, i) {
                                    final day = i + 1;
                                    final isSelected = _recurringDay == day;
                                    return GestureDetector(
                                      onTap: () => setState(
                                          () => _recurringDay = day),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        width: 38,
                                        margin:
                                            const EdgeInsets.only(right: 6),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? AppTheme.primaryColor
                                              : isDark
                                                  ? AppTheme.surfaceDark
                                                  : AppTheme.scaffoldLight,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          '$day',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? Colors.white
                                                : null,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // -- Description --
                TextFormField(
                  controller: _descCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Description (optional)',
                    prefixIcon: Icon(Icons.notes_rounded,
                        color: AppTheme.textSecondaryDark),
                  ),
                  maxLines: 3,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 24),

                // -- Save button --
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentGreen,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          AppTheme.accentGreen.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_rounded, size: 22),
                              SizedBox(width: 8),
                              Text(
                                'Save Earning',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
