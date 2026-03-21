import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';
import '../providers/account_provider.dart';
import '../providers/reminder_provider.dart';
import '../providers/settings_provider.dart';
import '../models/transaction.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/constants.dart';
import '../utils/extensions.dart';
import '../widgets/transaction_card.dart';
import 'add_transaction_screen.dart';
import 'app_shell.dart';
import 'earnings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final AnimationController _balanceAnimController;
  bool _hasLoadedData = false;

  @override
  void initState() {
    super.initState();
    _balanceAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    final txnProvider = context.read<TransactionProvider>();
    final reminderProvider = context.read<ReminderProvider>();

    await Future.wait([
      txnProvider.loadTransactions(),
      reminderProvider.loadReminders(),
    ]);

    if (mounted) {
      _balanceAnimController.forward();
      setState(() => _hasLoadedData = true);
    }
  }

  Future<void> _onRefresh() async {
    _balanceAnimController.reset();
    await _loadData();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  void dispose() {
    _balanceAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        color: AppTheme.primaryColor,
        backgroundColor: theme.scaffoldBackgroundColor,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            // -- Safe area top padding --
            SliverToBoxAdapter(
              child: SizedBox(height: context.padding.top + 8),
            ),

            // -- Overdue reminders banner --
            _OverdueRemindersBanner(),

            // -- Greeting header --
            SliverToBoxAdapter(
              child: _buildGreetingHeader(theme, isDark),
            ),

            // -- Account selector --
            SliverToBoxAdapter(
              child: _buildAccountSelector(theme, isDark),
            ),

            // -- Balance card --
            SliverToBoxAdapter(
              child: _buildBalanceCard(theme, isDark),
            ),

            // -- Budget progress --
            SliverToBoxAdapter(
              child: _buildBudgetProgress(theme, isDark),
            ),

            // -- Quick actions --
            SliverToBoxAdapter(
              child: _buildQuickActions(theme, isDark),
            ),

            // -- Spending Highlights --
            SliverToBoxAdapter(
              child: _buildSpendingHighlights(theme, isDark),
            ),

            // -- Recent transactions --
            SliverToBoxAdapter(
              child: _buildRecentTransactionsHeader(theme),
            ),
            _buildRecentTransactionsList(theme, isDark),

            // Bottom spacing
            const SliverToBoxAdapter(
              child: SizedBox(height: 100),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Greeting Header
  // ─────────────────────────────────────────────

  Widget _buildGreetingHeader(ThemeData theme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          // Hamburger menu to open drawer
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.black.withValues(alpha: 0.04),
              ),
            ),
            child: IconButton(
              onPressed: () => AppShell.openDrawer(context),
              icon: Icon(
                Icons.menu_rounded,
                color: isDark
                    ? AppTheme.textPrimaryDark
                    : AppTheme.textPrimaryLight,
                size: 22,
              ),
              tooltip: 'Menu',
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getGreeting(),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDark
                        ? AppTheme.textSecondaryDark
                        : AppTheme.textSecondaryLight,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppConstants.appName,
                  style: theme.textTheme.displayMedium?.copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          // Notification bell
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppTheme.cardDark : AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.black.withValues(alpha: 0.04),
              ),
            ),
            child: IconButton(
              onPressed: () => AppShell.switchTab(context, 3),
              icon: Icon(
                Icons.notifications_none_rounded,
                color: isDark
                    ? AppTheme.textPrimaryDark
                    : AppTheme.textPrimaryLight,
                size: 22,
              ),
              tooltip: 'Reminders',
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Account Selector
  // ─────────────────────────────────────────────

  Widget _buildAccountSelector(ThemeData theme, bool isDark) {
    return Consumer2<AccountProvider, TransactionProvider>(
      builder: (context, accountProvider, txnProvider, _) {
        final accounts = accountProvider.accounts;
        if (accounts.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          child: SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: accounts.length + 1, // +1 for "All" option
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == 0) {
                  // "All Accounts" chip
                  final isSelected = txnProvider.activeAccountId == 'default';
                  return GestureDetector(
                    onTap: () => txnProvider.setActiveAccount('default'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primaryColor.withValues(alpha: 0.15)
                            : isDark ? AppTheme.cardDark : AppTheme.cardLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primaryColor.withValues(alpha: 0.5)
                              : isDark
                                  ? Colors.white.withValues(alpha: 0.06)
                                  : Colors.black.withValues(alpha: 0.04),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.all_inclusive_rounded,
                            size: 16,
                            color: isSelected
                                ? AppTheme.primaryColor
                                : isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'All',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected
                                  ? AppTheme.primaryColor
                                  : isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final account = accounts[index - 1];
                final isSelected = txnProvider.activeAccountId == account.id;
                return GestureDetector(
                  onTap: () => txnProvider.setActiveAccount(account.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? account.color.withValues(alpha: 0.15)
                          : isDark ? AppTheme.cardDark : AppTheme.cardLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? account.color.withValues(alpha: 0.5)
                            : isDark
                                ? Colors.white.withValues(alpha: 0.06)
                                : Colors.black.withValues(alpha: 0.04),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(account.icon, size: 16, color: isSelected ? account.color : isDark ? AppTheme.textSecondaryDark : AppTheme.textSecondaryLight),
                        const SizedBox(width: 8),
                        Text(
                          account.name,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected
                                ? account.color
                                : isDark ? AppTheme.textPrimaryDark : AppTheme.textPrimaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // ─────────────────────────────────────────────
  // Balance Card with Glassmorphism
  // ─────────────────────────────────────────────

  Widget _buildBalanceCard(ThemeData theme, bool isDark) {
    return Consumer<TransactionProvider>(
      builder: (context, txnProvider, _) {
        final balance = txnProvider.balance;
        final income = txnProvider.totalIncome;
        final expense = txnProvider.totalExpense;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.primaryColor,
                  Color(0xFF4A3FD4),
                  AppTheme.secondaryColor,
                ],
                stops: [0.0, 0.5, 1.0],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryColor.withValues(alpha: 0.4),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                  spreadRadius: -4,
                ),
                BoxShadow(
                  color: AppTheme.secondaryColor.withValues(alpha: 0.2),
                  blurRadius: 32,
                  offset: const Offset(0, 16),
                  spreadRadius: -8,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                children: [
                  // Glassmorphism decorative circles
                  Positioned(
                    top: -30,
                    right: -30,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -40,
                    left: -20,
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 40,
                    left: 100,
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                  ),

                  // Glass overlay
                  BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 0.5, sigmaY: 0.5),
                    child: Container(color: Colors.transparent),
                  ),

                  // Content
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total Balance',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                Formatters.monthYear(DateTime.now()),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AnimatedBuilder(
                          animation: _balanceAnimController,
                          builder: (context, _) {
                            final animatedBalance = balance *
                                CurvedAnimation(
                                  parent: _balanceAnimController,
                                  curve: Curves.easeOutCubic,
                                ).value;
                            return Text(
                              Formatters.currency(animatedBalance),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1,
                                height: 1.1,
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                        Container(
                          height: 1,
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _BalanceMetric(
                                icon: Icons.arrow_downward_rounded,
                                iconColor: const Color(0xFF69F0AE),
                                label: 'Income',
                                amount: Formatters.compactCurrency(income),
                                animController: _balanceAnimController,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 40,
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                            Expanded(
                              child: _BalanceMetric(
                                icon: Icons.arrow_upward_rounded,
                                iconColor: const Color(0xFFFF8A80),
                                label: 'Expense',
                                amount: Formatters.compactCurrency(expense),
                                animController: _balanceAnimController,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ─────────────────────────────────────────────
  // Budget Progress
  // ─────────────────────────────────────────────

  Widget _buildBudgetProgress(ThemeData theme, bool isDark) {
    return Consumer2<SettingsProvider, TransactionProvider>(
      builder: (context, settings, txnProvider, _) {
        final budget = settings.monthlyBudget;
        if (budget <= 0) return const SizedBox.shrink();

        // Calculate THIS month's expenses only (not filtered range)
        final now = DateTime.now();
        final spent = txnProvider.allTransactions
            .where((t) =>
                t.type == TransactionType.debit &&
                t.date.year == now.year &&
                t.date.month == now.month)
            .fold(0.0, (sum, t) => sum + t.amount);
        final percentage = (spent / budget).clamp(0.0, 1.5);
        final displayPercent = (percentage * 100).toInt();

        Color progressColor;
        if (percentage <= 0.5) {
          progressColor = AppTheme.accentGreen;
        } else if (percentage <= 0.8) {
          progressColor = AppTheme.accentOrange;
        } else {
          progressColor = AppTheme.accentRed;
        }

        final remaining = budget - spent;
        final isOverBudget = remaining < 0;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.black.withValues(alpha: 0.04),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: progressColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.pie_chart_rounded,
                            color: progressColor,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Monthly Budget',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: progressColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$displayPercent%',
                        style: TextStyle(
                          color: progressColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: percentage.clamp(0.0, 1.0)),
                    duration: const Duration(milliseconds: 1000),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return LinearProgressIndicator(
                        value: value,
                        minHeight: 10,
                        backgroundColor: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : Colors.black.withValues(alpha: 0.06),
                        valueColor:
                            AlwaysStoppedAnimation<Color>(progressColor),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${Formatters.compactCurrency(spent)} spent',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      isOverBudget
                          ? '${Formatters.compactCurrency(remaining.abs())} over budget'
                          : '${Formatters.compactCurrency(remaining)} remaining',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        color: isOverBudget
                            ? AppTheme.accentRed
                            : isDark
                                ? AppTheme.textSecondaryDark
                                : AppTheme.textSecondaryLight,
                        fontWeight:
                            isOverBudget ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─────────────────────────────────────────────
  // Quick Actions
  // ─────────────────────────────────────────────

  Widget _buildQuickActions(ThemeData theme, bool isDark) {
    final actions = [
      _QuickActionItem(
        icon: Icons.remove_rounded,
        label: 'Add\nExpense',
        color: AppTheme.accentRed,
        onTap: () => _navigateToAddTransaction(TransactionType.debit),
      ),
      _QuickActionItem(
        icon: Icons.add_rounded,
        label: 'Add\nIncome',
        color: AppTheme.accentGreen,
        onTap: () => _navigateToAddTransaction(TransactionType.credit),
      ),
      _QuickActionItem(
        icon: Icons.sms_rounded,
        label: 'Scan\nSMS',
        color: AppTheme.secondaryColor,
        onTap: _handleSmsScan,
      ),
      _QuickActionItem(
        icon: Icons.account_balance_wallet_rounded,
        label: 'My\nEarnings',
        color: AppTheme.accentOrange,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const EarningsScreen()),
        ),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Actions',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(actions.length, (index) {
              final action = actions[index];
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: index == 0 ? 0 : 5,
                    right: index == actions.length - 1 ? 0 : 5,
                  ),
                  child: _buildQuickActionCard(
                    theme: theme,
                    isDark: isDark,
                    icon: action.icon,
                    label: action.label,
                    color: action.color,
                    onTap: action.onTap,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard({
    required ThemeData theme,
    required bool isDark,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.04),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.3,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Recent Transactions Header
  // ─────────────────────────────────────────────

  Widget _buildRecentTransactionsHeader(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Recent Transactions',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          TextButton(
            onPressed: () {
              AppShell.switchTab(context, 1);
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'See All',
              style: TextStyle(
                color: AppTheme.primaryColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Recent Transactions List
  // ─────────────────────────────────────────────

  Widget _buildRecentTransactionsList(ThemeData theme, bool isDark) {
    return Consumer<TransactionProvider>(
      builder: (context, txnProvider, _) {
        if (txnProvider.isLoading && !_hasLoadedData) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(
                  color: AppTheme.primaryColor,
                  strokeWidth: 2.5,
                ),
              ),
            ),
          );
        }

        final transactions = txnProvider.transactions;

        if (transactions.isEmpty) {
          return SliverToBoxAdapter(
            child: _buildEmptyState(theme, isDark),
          );
        }

        final recentTransactions = transactions.take(10).toList();

        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final transaction = recentTransactions[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TransactionCard(
                    transaction: transaction,
                    onTap: () => _onTransactionTap(transaction),
                    onDismissed: () => _onTransactionDismissed(transaction),
                  ),
                );
              },
              childCount: recentTransactions.length,
            ),
          ),
        );
      },
    );
  }

  // ─────────────────────────────────────────────
  // Empty State
  // ─────────────────────────────────────────────

  Widget _buildEmptyState(ThemeData theme, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.04)
              : Colors.black.withValues(alpha: 0.04),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.receipt_long_rounded,
              size: 40,
              color: AppTheme.primaryColor.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No Transactions Yet',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start tracking your finances by adding\nyour first transaction or scanning SMS.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.5,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _EmptyStateAction(
                icon: Icons.add_rounded,
                label: 'Add Manually',
                color: AppTheme.primaryColor,
                onTap: () =>
                    _navigateToAddTransaction(TransactionType.debit),
              ),
              const SizedBox(width: 12),
              _EmptyStateAction(
                icon: Icons.sms_rounded,
                label: 'Scan SMS',
                color: AppTheme.secondaryColor,
                onTap: _handleSmsScan,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Navigation & Actions
  // ─────────────────────────────────────────────

  void _navigateToAddTransaction(TransactionType type) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(initialType: type),
      ),
    );
  }

  void _onTransactionTap(Transaction transaction) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(transaction: transaction),
      ),
    );
  }

  Future<void> _onTransactionDismissed(Transaction transaction) async {
    final txnProvider = context.read<TransactionProvider>();
    await txnProvider.deleteTransaction(transaction.id);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Transaction deleted'),
        action: SnackBarAction(
          label: 'Undo',
          textColor: AppTheme.primaryColor,
          onPressed: () async {
            await txnProvider.addTransaction(transaction);
          },
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _handleSmsScan() async {
    final txnProvider = context.read<TransactionProvider>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                color: AppTheme.primaryColor,
                strokeWidth: 2.5,
              ),
              const SizedBox(height: 20),
              Text(
                'Scanning SMS...',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );

    final count = await txnProvider.syncSmsTransactions();

    if (!mounted) return;
    Navigator.of(context).pop(); // Dismiss dialog

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          count > 0
              ? 'Found $count new transaction${count > 1 ? 's' : ''}'
              : 'No new transactions found in SMS',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Spending Highlights
  // ─────────────────────────────────────────────

  Widget _buildSpendingHighlights(ThemeData theme, bool isDark) {
    return Consumer<TransactionProvider>(
      builder: (context, txnProvider, _) {
        final transactions = txnProvider.transactions;
        if (transactions.length < 3) return const SizedBox.shrink();

        final topCategory = txnProvider.categoryTotals.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        final now = DateTime.now();
        final todaySpent = transactions
            .where((t) =>
                t.type == TransactionType.debit &&
                t.date.day == now.day &&
                t.date.month == now.month &&
                t.date.year == now.year)
            .fold(0.0, (sum, t) => sum + t.amount);

        final avgDaily =
            txnProvider.totalExpense / now.day.clamp(1, 31);

        final largestTxn = transactions
            .where((t) => t.type == TransactionType.debit)
            .fold<Transaction?>(
                null,
                (prev, t) =>
                    prev == null || t.amount > prev.amount ? t : prev);

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Spending Highlights',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _HighlightCard(
                      icon: Icons.today_rounded,
                      label: 'Today',
                      value: Formatters.compactCurrency(todaySpent),
                      color: todaySpent > avgDaily
                          ? AppTheme.accentRed
                          : AppTheme.accentGreen,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HighlightCard(
                      icon: Icons.trending_up_rounded,
                      label: 'Daily Avg',
                      value: Formatters.compactCurrency(avgDaily),
                      color: AppTheme.secondaryColor,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (topCategory.isNotEmpty)
                    Expanded(
                      child: _HighlightCard(
                        icon: AppConstants.getCategoryData(topCategory.first.key)
                            .icon,
                        label: 'Top Category',
                        value: topCategory.first.key,
                        color: AppConstants.getCategoryData(
                                topCategory.first.key)
                            .color,
                        isDark: isDark,
                      ),
                    ),
                  if (topCategory.isNotEmpty) const SizedBox(width: 10),
                  if (largestTxn != null)
                    Expanded(
                      child: _HighlightCard(
                        icon: Icons.arrow_upward_rounded,
                        label: 'Largest',
                        value: Formatters.compactCurrency(largestTxn.amount),
                        color: AppTheme.accentOrange,
                        isDark: isDark,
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
}

// ═══════════════════════════════════════════════
// Private Helper Widgets
// ═══════════════════════════════════════════════

class _BalanceMetric extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String amount;
  final AnimationController animController;

  const _BalanceMetric({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.amount,
    required this.animController,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: iconColor, size: 14),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            FadeTransition(
              opacity: CurvedAnimation(
                parent: animController,
                curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
              ),
              child: Text(
                amount,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OverdueRemindersBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<ReminderProvider>(
      builder: (context, reminderProvider, _) {
        final overdueReminders = reminderProvider.overdueReminders;

        if (overdueReminders.isEmpty) {
          return const SliverToBoxAdapter(child: SizedBox.shrink());
        }

        final totalOverdue = overdueReminders.fold<double>(
          0.0,
          (sum, r) => sum + r.amount,
        );

        return SliverToBoxAdapter(
          child: GestureDetector(
            onTap: () {
              // Navigate to reminders screen
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.accentRed.withValues(alpha: 0.15),
                    AppTheme.accentOrange.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.accentRed.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.accentRed.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.warning_amber_rounded,
                      color: AppTheme.accentRed,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${overdueReminders.length} Overdue Reminder${overdueReminders.length > 1 ? 's' : ''}',
                          style: TextStyle(
                            color: AppTheme.accentRed,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Total: ${Formatters.compactCurrency(totalOverdue)}',
                          style: TextStyle(
                            color: AppTheme.accentRed.withValues(alpha: 0.7),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.accentRed.withValues(alpha: 0.6),
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyStateAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _EmptyStateAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: color.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}

class _HighlightCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isDark;

  const _HighlightCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardDark : AppTheme.cardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.black.withValues(alpha: 0.04),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: isDark
                        ? AppTheme.textSecondaryDark
                        : AppTheme.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? AppTheme.textPrimaryDark
                        : AppTheme.textPrimaryLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
