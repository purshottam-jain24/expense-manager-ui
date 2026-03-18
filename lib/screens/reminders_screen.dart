import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/reminder_provider.dart';
import '../models/reminder.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReminderProvider>().loadReminders();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Money Tracker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sort_rounded),
            tooltip: 'Sort',
            onPressed: () => _showSortOptions(context),
          ),
        ],
      ),
      body: Consumer<ReminderProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          return Column(
            children: [
              // Summary Cards
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        title: 'To Collect',
                        amount: provider.totalToCollect,
                        count: provider.toCollectReminders.length,
                        icon: Icons.arrow_downward_rounded,
                        color: AppTheme.accentGreen,
                        onTap: () => _tabController.animateTo(0),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryCard(
                        title: 'To Pay',
                        amount: provider.totalToPay,
                        count: provider.toPayReminders.length,
                        icon: Icons.arrow_upward_rounded,
                        color: AppTheme.accentRed,
                        onTap: () => _tabController.animateTo(1),
                      ),
                    ),
                  ],
                )
                    .animate()
                    .fadeIn(duration: 400.ms)
                    .slideY(begin: -0.1, end: 0, duration: 400.ms),
              ),

              // Tab Bar
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicatorPadding: const EdgeInsets.all(4),
                  dividerColor: Colors.transparent,
                  labelColor: Colors.white,
                  unselectedLabelColor: theme.textTheme.bodyMedium?.color,
                  labelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  tabs: [
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.arrow_downward_rounded, size: 16),
                          const SizedBox(width: 4),
                          const Text('Collect'),
                          if (provider.toCollectReminders.isNotEmpty) ...[
                            const SizedBox(width: 4),
                            _CountBadge(
                              count: provider.toCollectReminders.length,
                              color: AppTheme.accentGreen,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.arrow_upward_rounded, size: 16),
                          const SizedBox(width: 4),
                          const Text('Pay'),
                          if (provider.toPayReminders.isNotEmpty) ...[
                            const SizedBox(width: 4),
                            _CountBadge(
                              count: provider.toPayReminders.length,
                              color: AppTheme.accentRed,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_circle_outline_rounded,
                              size: 16),
                          const SizedBox(width: 4),
                          const Text('Done'),
                          if (provider.completedReminders.isNotEmpty) ...[
                            const SizedBox(width: 4),
                            _CountBadge(
                              count: provider.completedReminders.length,
                              color: AppTheme.primaryColor,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(duration: 400.ms, delay: 100.ms),

              const SizedBox(height: 12),

              // Tab Views
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _ReminderListView(
                      reminders: provider.toCollectReminders,
                      emptyIcon: Icons.account_balance_wallet_rounded,
                      emptyTitle: 'No pending collections',
                      emptySubtitle:
                          'Tap + to add money you need to collect from someone',
                      accentColor: AppTheme.accentGreen,
                    ),
                    _ReminderListView(
                      reminders: provider.toPayReminders,
                      emptyIcon: Icons.payment_rounded,
                      emptyTitle: 'No pending payments',
                      emptySubtitle:
                          'Tap + to add money you need to pay to someone',
                      accentColor: AppTheme.accentRed,
                    ),
                    _ReminderListView(
                      reminders: provider.completedReminders,
                      emptyIcon: Icons.check_circle_rounded,
                      emptyTitle: 'No completed reminders',
                      emptySubtitle:
                          'Completed collections and payments will appear here',
                      accentColor: AppTheme.primaryColor,
                      isCompleted: true,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddReminderSheet(context),
        child: const Icon(Icons.add_rounded, size: 28),
      )
          .animate()
          .scale(delay: 300.ms, duration: 400.ms, curve: Curves.elasticOut),
    );
  }

  void _showSortOptions(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Sort By',
                  style: theme.textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.calendar_today_rounded),
                title: const Text('Due Date'),
                subtitle: const Text('Nearest due date first'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.attach_money_rounded),
                title: const Text('Amount'),
                subtitle: const Text('Highest amount first'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.person_rounded),
                title: const Text('Person Name'),
                subtitle: const Text('Alphabetical order'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.access_time_rounded),
                title: const Text('Recently Added'),
                subtitle: const Text('Newest first'),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddReminderSheet(BuildContext context, {Reminder? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _AddReminderSheet(existing: existing),
    );
  }
}

// ---------------------------------------------------------------------------
// Summary Card
// ---------------------------------------------------------------------------
class _SummaryCard extends StatelessWidget {
  final String title;
  final double amount;
  final int count;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.count,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: color.withValues(alpha: 0.25),
            width: 1.5,
          ),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withValues(alpha: isDark ? 0.08 : 0.06),
              theme.colorScheme.surface,
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$count pending',
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Formatters.currency(amount),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Count Badge
// ---------------------------------------------------------------------------
class _CountBadge extends StatelessWidget {
  final int count;
  final Color color;

  const _CountBadge({required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Reminder List View (per tab)
// ---------------------------------------------------------------------------
class _ReminderListView extends StatelessWidget {
  final List<Reminder> reminders;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;
  final Color accentColor;
  final bool isCompleted;

  const _ReminderListView({
    required this.reminders,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.accentColor,
    this.isCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    if (reminders.isEmpty) {
      return _EmptyState(
        icon: emptyIcon,
        title: emptyTitle,
        subtitle: emptySubtitle,
        color: accentColor,
      );
    }

    // Sort: overdue first, then by due date
    final sorted = List<Reminder>.from(reminders);
    if (!isCompleted) {
      sorted.sort((a, b) {
        final aOverdue = _isOverdue(a);
        final bOverdue = _isOverdue(b);
        if (aOverdue && !bOverdue) return -1;
        if (!aOverdue && bOverdue) return 1;
        return a.dueDate.compareTo(b.dueDate);
      });
    } else {
      sorted.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      itemCount: sorted.length,
      itemBuilder: (context, index) {
        return _ReminderCard(
          reminder: sorted[index],
          accentColor: accentColor,
          isCompleted: isCompleted,
        )
            .animate()
            .fadeIn(
              duration: 350.ms,
              delay: Duration(milliseconds: 50 * index.clamp(0, 10)),
            )
            .slideX(
              begin: 0.05,
              end: 0,
              duration: 350.ms,
              delay: Duration(milliseconds: 50 * index.clamp(0, 10)),
              curve: Curves.easeOutCubic,
            );
      },
    );
  }

  bool _isOverdue(Reminder r) {
    return r.status == ReminderStatus.overdue ||
        (r.status == ReminderStatus.pending &&
            r.dueDate.isBefore(DateTime.now()));
  }
}

// ---------------------------------------------------------------------------
// Empty State
// ---------------------------------------------------------------------------
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: color.withValues(alpha: 0.6)),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 500.ms)
        .scale(begin: const Offset(0.9, 0.9), duration: 500.ms);
  }
}

// ---------------------------------------------------------------------------
// Reminder Card
// ---------------------------------------------------------------------------
class _ReminderCard extends StatelessWidget {
  final Reminder reminder;
  final Color accentColor;
  final bool isCompleted;

  const _ReminderCard({
    required this.reminder,
    required this.accentColor,
    this.isCompleted = false,
  });

  bool get _isOverdue =>
      reminder.status == ReminderStatus.overdue ||
      (reminder.status == ReminderStatus.pending &&
          reminder.dueDate.isBefore(DateTime.now()));

  String get _dueDateLabel {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay =
        DateTime(reminder.dueDate.year, reminder.dueDate.month, reminder.dueDate.day);
    final diff = dueDay.difference(today).inDays;

    if (isCompleted) return 'Settled';
    if (diff == 0) return 'Due today';
    if (diff == 1) return 'Due tomorrow';
    if (diff == -1) return 'Overdue by 1 day';
    if (diff > 1 && diff <= 30) return 'Due in $diff days';
    if (diff < -1) return 'Overdue by ${-diff} days';
    return Formatters.date(reminder.dueDate);
  }

  Color get _statusColor {
    if (isCompleted) return AppTheme.primaryColor;
    if (_isOverdue) return AppTheme.accentRed;
    final diff = reminder.dueDate.difference(DateTime.now()).inDays;
    if (diff <= 2) return AppTheme.accentOrange;
    return accentColor;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final provider = context.read<ReminderProvider>();

    return Dismissible(
      key: Key(reminder.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDelete(context),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.accentRed.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: AppTheme.accentRed,
          size: 28,
        ),
      ),
      child: GestureDetector(
        onTap: isCompleted ? null : () => _showEditSheet(context),
        onLongPress: () => _confirmDelete(context),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: _isOverdue && !isCompleted
                ? Border.all(
                    color: AppTheme.accentRed.withValues(alpha: 0.4),
                    width: 1.5,
                  )
                : Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.05)
                        : Colors.black.withValues(alpha: 0.04),
                    width: 1,
                  ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: avatar, name, amount
              Row(
                children: [
                  // Person avatar
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        _initials(reminder.personName),
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Name and phone
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reminder.personName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            decoration: isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (reminder.personPhone != null &&
                            reminder.personPhone!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            reminder.personPhone!,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Amount
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Formatters.currency(reminder.amount),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: isCompleted
                              ? theme.textTheme.bodyMedium?.color
                              : accentColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                          decoration: isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          reminder.type == ReminderType.toCollect
                              ? 'COLLECT'
                              : 'PAY',
                          style: TextStyle(
                            color: _statusColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Divider
              Container(
                height: 1,
                color: isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.black.withValues(alpha: 0.05),
              ),

              const SizedBox(height: 12),

              // Bottom row: due date, note, actions
              Row(
                children: [
                  // Due date badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isCompleted
                              ? Icons.check_circle_rounded
                              : _isOverdue
                                  ? Icons.warning_amber_rounded
                                  : Icons.schedule_rounded,
                          size: 14,
                          color: _statusColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _dueDateLabel,
                          style: TextStyle(
                            color: _statusColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Date
                  if (!isCompleted)
                    Text(
                      Formatters.date(reminder.dueDate),
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontSize: 11,
                      ),
                    ),

                  const Spacer(),

                  // Actions
                  if (!isCompleted)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Complete button
                        _ActionButton(
                          icon: Icons.check_rounded,
                          color: AppTheme.accentGreen,
                          tooltip: 'Mark as completed',
                          onTap: () {
                            provider.markCompleted(reminder.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Marked "${reminder.personName}" as settled',
                                ),
                                action: SnackBarAction(
                                  label: 'Undo',
                                  textColor: AppTheme.primaryColor,
                                  onPressed: () {
                                    provider.updateReminder(
                                      reminder.copyWith(
                                        status: ReminderStatus.pending,
                                      ),
                                    );
                                  },
                                ),
                                duration: const Duration(seconds: 4),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 6),
                        // Edit button
                        _ActionButton(
                          icon: Icons.edit_outlined,
                          color: AppTheme.primaryColor,
                          tooltip: 'Edit',
                          onTap: () => _showEditSheet(context),
                        ),
                      ],
                    ),
                ],
              ),

              // Note
              if (reminder.note != null && reminder.note!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.03)
                        : Colors.black.withValues(alpha: 0.02),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.sticky_note_2_outlined,
                        size: 14,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          reminder.note!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length.clamp(0, 2)).toUpperCase();
  }

  Future<bool?> _confirmDelete(BuildContext context) async {
    final provider = context.read<ReminderProvider>();
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Reminder'),
        content: Text(
          'Remove "${reminder.personName}" (${Formatters.currency(reminder.amount)}) from your reminders?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              provider.deleteReminder(reminder.id);
              Navigator.pop(ctx, true);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Reminder deleted')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: AppTheme.accentRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showEditSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _AddReminderSheet(existing: reminder),
    );
  }
}

// ---------------------------------------------------------------------------
// Action Button (small icon button on cards)
// ---------------------------------------------------------------------------
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Add / Edit Reminder Bottom Sheet
// ---------------------------------------------------------------------------
class _AddReminderSheet extends StatefulWidget {
  final Reminder? existing;

  const _AddReminderSheet({this.existing});

  @override
  State<_AddReminderSheet> createState() => _AddReminderSheetState();
}

class _AddReminderSheetState extends State<_AddReminderSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late ReminderType _type;
  late DateTime _dueDate;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.existing?.personName ?? '');
    _phoneController =
        TextEditingController(text: widget.existing?.personPhone ?? '');
    _amountController = TextEditingController(
      text: widget.existing != null
          ? widget.existing!.amount.toStringAsFixed(
              widget.existing!.amount.truncateToDouble() ==
                      widget.existing!.amount
                  ? 0
                  : 2,
            )
          : '',
    );
    _noteController =
        TextEditingController(text: widget.existing?.note ?? '');
    _type = widget.existing?.type ?? ReminderType.toCollect;
    _dueDate = widget.existing?.dueDate ?? DateTime.now().add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppTheme.primaryColor,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final provider = context.read<ReminderProvider>();
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final amount = double.parse(_amountController.text.trim());
    final note = _noteController.text.trim();

    try {
      if (_isEditing) {
        await provider.updateReminder(
          widget.existing!.copyWith(
            personName: name,
            personPhone: phone.isEmpty ? null : phone,
            amount: amount,
            type: _type,
            dueDate: _dueDate,
            note: note.isEmpty ? null : note,
            status: _dueDate.isBefore(DateTime.now())
                ? ReminderStatus.overdue
                : ReminderStatus.pending,
          ),
        );
      } else {
        await provider.addReminder(
          personName: name,
          personPhone: phone.isEmpty ? null : phone,
          amount: amount,
          type: _type,
          dueDate: _dueDate,
          note: note.isEmpty ? null : note,
        );
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Reminder updated successfully'
                  : 'Reminder added successfully',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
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
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      decoration: BoxDecoration(
        color: theme.bottomSheetTheme.backgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Title
              Text(
                _isEditing ? 'Edit Reminder' : 'New Reminder',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                _isEditing
                    ? 'Update the details below'
                    : 'Track money you need to collect or pay',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),

              // Type Toggle
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.inputDark : AppTheme.surfaceLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _TypeToggleButton(
                        label: 'To Collect',
                        icon: Icons.arrow_downward_rounded,
                        isSelected: _type == ReminderType.toCollect,
                        color: AppTheme.accentGreen,
                        onTap: () =>
                            setState(() => _type = ReminderType.toCollect),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _TypeToggleButton(
                        label: 'To Pay',
                        icon: Icons.arrow_upward_rounded,
                        isSelected: _type == ReminderType.toPay,
                        color: AppTheme.accentRed,
                        onTap: () =>
                            setState(() => _type = ReminderType.toPay),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Person Name
              Text(
                'Person Name',
                style: theme.textTheme.labelLarge?.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'e.g. John Doe',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Phone (optional)
              Text(
                'Phone Number (optional)',
                style: theme.textTheme.labelLarge?.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  hintText: 'e.g. +91 9876543210',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 16),

              // Amount
              Text(
                'Amount',
                style: theme.textTheme.labelLarge?.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  hintText: 'e.g. 500',
                  prefixIcon: Icon(Icons.currency_rupee_rounded),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter an amount';
                  }
                  final amount = double.tryParse(value.trim());
                  if (amount == null || amount <= 0) {
                    return 'Please enter a valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Due Date
              Text(
                'Due Date',
                style: theme.textTheme.labelLarge?.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                  decoration: BoxDecoration(
                    color:
                        isDark ? AppTheme.inputDark : AppTheme.surfaceLight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 20,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        Formatters.dateWithDay(_dueDate),
                        style: theme.textTheme.bodyLarge,
                      ),
                      const Spacer(),
                      _DueDateChip(dueDate: _dueDate),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Note (optional)
              Text(
                'Note (optional)',
                style: theme.textTheme.labelLarge?.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _noteController,
                maxLines: 3,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'e.g. For dinner last Friday',
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 40),
                    child: Icon(Icons.sticky_note_2_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _type == ReminderType.toCollect
                        ? AppTheme.accentGreen
                        : AppTheme.accentRed,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: (_type == ReminderType.toCollect
                            ? AppTheme.accentGreen
                            : AppTheme.accentRed)
                        .withValues(alpha: 0.4),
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
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isEditing
                                  ? Icons.save_rounded
                                  : Icons.add_rounded,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _isEditing ? 'Update Reminder' : 'Save Reminder',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Type Toggle Button (Collect / Pay)
// ---------------------------------------------------------------------------
class _TypeToggleButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _TypeToggleButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected
                  ? Colors.white
                  : Theme.of(context).textTheme.bodyMedium?.color,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : Theme.of(context).textTheme.bodyMedium?.color,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Due Date Chip (relative label inside date picker row)
// ---------------------------------------------------------------------------
class _DueDateChip extends StatelessWidget {
  final DateTime dueDate;

  const _DueDateChip({required this.dueDate});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final diff = dueDay.difference(today).inDays;

    String label;
    Color color;

    if (diff < 0) {
      label = '${-diff}d overdue';
      color = AppTheme.accentRed;
    } else if (diff == 0) {
      label = 'Today';
      color = AppTheme.accentOrange;
    } else if (diff == 1) {
      label = 'Tomorrow';
      color = AppTheme.accentOrange;
    } else if (diff <= 7) {
      label = 'In $diff days';
      color = AppTheme.accentGreen;
    } else {
      label = 'In $diff days';
      color = AppTheme.primaryColor;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
