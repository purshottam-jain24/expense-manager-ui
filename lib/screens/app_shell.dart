import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/reminder_provider.dart';
import '../providers/earning_provider.dart';
import '../providers/settings_provider.dart';
import '../services/sms_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'transactions_screen.dart';
import 'reports_screen.dart';
import 'reminders_screen.dart';
import 'earnings_screen.dart';
import 'settings_screen.dart';
import 'accounts_screen.dart';
import 'invoice_screen.dart';
import 'shortcuts_screen.dart';
import 'categories_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  /// Find the nearest AppShellState and switch to a tab.
  static void switchTab(BuildContext context, int index) {
    context.findAncestorStateOfType<AppShellState>()?.switchToTab(index);
  }

  /// Open the drawer from any child screen.
  static void openDrawer(BuildContext context) {
    context.findAncestorStateOfType<AppShellState>()?._scaffoldKey.currentState?.openDrawer();
  }

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  int _currentIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void switchToTab(int index) => _onTabTapped(index);

  final List<Widget> _screens = const [
    HomeScreen(),
    TransactionsScreen(),
    ReportsScreen(),
    RemindersScreen(),
    SettingsScreen(),
    EarningsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    final txnProvider = context.read<TransactionProvider>();
    final reminderProvider = context.read<ReminderProvider>();
    final earningProvider = context.read<EarningProvider>();
    final settings = context.read<SettingsProvider>();

    await Future.wait([
      txnProvider.loadTransactions(),
      reminderProvider.loadReminders(),
      earningProvider.loadEarnings(),
    ]);

    if (settings.smsReadingEnabled && settings.autoParseEnabled) {
      try {
        final smsService = SmsService();
        final hasPermission = await smsService.requestPermission();
        if (hasPermission) {
          await txnProvider.syncSmsTransactions();
        }
      } catch (_) {}
    }
  }

  void _onTabTapped(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
  }

  void _navigateFromDrawer(int index) {
    Navigator.of(context).pop(); // close drawer
    _onTabTapped(index);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final settings = context.watch<SettingsProvider>();
    final txnProvider = context.watch<TransactionProvider>();

    return Scaffold(
      key: _scaffoldKey,
      drawer: _AppDrawer(
        currentIndex: _currentIndex,
        isDark: isDark,
        settings: settings,
        balance: txnProvider.balance,
        currencySymbol: settings.currencySymbol,
        onNavigate: _navigateFromDrawer,
      ),
      // IndexedStack keeps all children alive - no rebuilds, no re-animations
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceDark : AppTheme.cardLight,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Icons.home_rounded,
                  label: 'Home',
                  isSelected: _currentIndex == 0,
                  onTap: () => _onTabTapped(0),
                ),
                _NavItem(
                  icon: Icons.swap_horiz_rounded,
                  label: 'Transactions',
                  isSelected: _currentIndex == 1,
                  onTap: () => _onTabTapped(1),
                ),
                _NavItem(
                  icon: Icons.bar_chart_rounded,
                  label: 'Reports',
                  isSelected: _currentIndex == 2,
                  onTap: () => _onTabTapped(2),
                ),
                _NavItem(
                  icon: Icons.notifications_rounded,
                  label: 'Reminders',
                  isSelected: _currentIndex == 3,
                  onTap: () => _onTabTapped(3),
                  badge: context.watch<ReminderProvider>().overdueReminders.isNotEmpty,
                ),
                _NavItem(
                  icon: Icons.settings_rounded,
                  label: 'Settings',
                  isSelected: _currentIndex == 4,
                  onTap: () => _onTabTapped(4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Premium App Drawer
// ---------------------------------------------------------------------------
class _AppDrawer extends StatelessWidget {
  final int currentIndex;
  final bool isDark;
  final SettingsProvider settings;
  final double balance;
  final String currencySymbol;
  final ValueChanged<int> onNavigate;

  const _AppDrawer({
    required this.currentIndex,
    required this.isDark,
    required this.settings,
    required this.balance,
    required this.currencySymbol,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: isDark ? AppTheme.scaffoldDark : AppTheme.scaffoldLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // ---- Gradient Header ----
          _buildHeader(context),

          // ---- Navigation Items ----
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                _DrawerNavItem(
                  icon: Icons.home_rounded,
                  label: 'Home',
                  isSelected: currentIndex == 0,
                  onTap: () => onNavigate(0),
                ),
                _DrawerNavItem(
                  icon: Icons.swap_horiz_rounded,
                  label: 'Transactions',
                  isSelected: currentIndex == 1,
                  onTap: () => onNavigate(1),
                ),
                _DrawerNavItem(
                  icon: Icons.bar_chart_rounded,
                  label: 'Reports',
                  isSelected: currentIndex == 2,
                  onTap: () => onNavigate(2),
                ),
                _DrawerNavItem(
                  icon: Icons.notifications_rounded,
                  label: 'Reminders',
                  isSelected: currentIndex == 3,
                  onTap: () => onNavigate(3),
                ),
                _DrawerNavItem(
                  icon: Icons.account_balance_wallet_rounded,
                  label: 'Earnings',
                  isSelected: currentIndex == 5,
                  onTap: () => onNavigate(5),
                ),
                _DrawerNavItem(
                  icon: Icons.settings_rounded,
                  label: 'Settings',
                  isSelected: currentIndex == 4,
                  onTap: () => onNavigate(4),
                ),

                // ---- Divider ----
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Divider(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.08),
                  ),
                ),

                // ---- Utility Items ----
                _DrawerNavItem(
                  icon: Icons.receipt_long_rounded,
                  label: 'Share Invoice',
                  isSelected: false,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const InvoiceScreen()),
                    );
                  },
                ),
                _DrawerNavItem(
                  icon: Icons.account_balance_rounded,
                  label: 'Manage Accounts',
                  isSelected: false,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AccountsScreen()),
                    );
                  },
                ),
                _DrawerNavItem(
                  icon: Icons.flash_on_rounded,
                  label: 'Quick Shortcuts',
                  isSelected: false,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ShortcutsScreen()),
                    );
                  },
                ),
                _DrawerNavItem(
                  icon: Icons.category_rounded,
                  label: 'Manage Categories',
                  isSelected: false,
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CategoriesScreen()),
                    );
                  },
                ),

                // ---- Dark / Light Mode Toggle ----
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: ListTile(
                      dense: true,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: Icon(
                        isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                        color: AppTheme.primaryColor,
                        size: 22,
                      ),
                      title: Text(
                        isDark ? 'Dark Mode' : 'Light Mode',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? AppTheme.textPrimaryDark
                              : AppTheme.textPrimaryLight,
                        ),
                      ),
                      trailing: Switch.adaptive(
                        value: isDark,
                        activeTrackColor: AppTheme.primaryColor.withValues(alpha: 0.5),
                        activeThumbColor: AppTheme.primaryColor,
                        onChanged: (_) => settings.toggleDarkMode(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ---- About Section ----
          _buildAboutSection(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final balanceStr =
        '${balance >= 0 ? '+' : ''}$currencySymbol${balance.abs().toStringAsFixed(2)}';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 24,
        bottom: 24,
        left: 20,
        right: 20,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon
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
          const SizedBox(height: 16),
          // App name
          const Text(
            'ExpenseWise',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          // Balance
          Text(
            'Balance: $balanceStr',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        children: [
          Divider(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.08),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: isDark
                    ? AppTheme.textSecondaryDark
                    : AppTheme.textSecondaryLight,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'ExpenseWise v1.0.0',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isDark
                        ? AppTheme.textSecondaryDark
                        : AppTheme.textSecondaryLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const SizedBox(width: 28),
              Text(
                'Track smarter. Spend wiser.',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark
                      ? AppTheme.textSecondaryDark.withValues(alpha: 0.7)
                      : AppTheme.textSecondaryLight.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Drawer Navigation Item
// ---------------------------------------------------------------------------
class _DrawerNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _DrawerNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: isSelected
            ? AppTheme.primaryColor.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: isSelected
                      ? AppTheme.primaryColor
                      : isDark
                          ? AppTheme.textSecondaryDark
                          : AppTheme.textSecondaryLight,
                ),
                const SizedBox(width: 14),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? AppTheme.primaryColor
                        : isDark
                            ? AppTheme.textPrimaryDark
                            : AppTheme.textPrimaryLight,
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

// ---------------------------------------------------------------------------
// Bottom Nav Item (unchanged)
// ---------------------------------------------------------------------------
class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final bool badge;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.badge = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 16 : 12,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                Icon(
                  icon,
                  color: isSelected
                      ? AppTheme.primaryColor
                      : Theme.of(context).textTheme.bodyMedium?.color,
                  size: 22,
                ),
                if (badge)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppTheme.accentRed,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
