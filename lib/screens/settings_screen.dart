import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/settings_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/reminder_provider.dart';
import '../providers/earning_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'lock_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isScanningSms = false;
  int? _lastScanCount;
  bool _biometricHardwareAvailable = false;

  @override
  void initState() {
    super.initState();
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    final available = await AuthService().isBiometricAvailable();
    if (mounted) setState(() => _biometricHardwareAvailable = available);
  }

  static const List<String> _currencies = [
    '\u20B9', // Rupee
    '\$',
    '\u20AC', // Euro
    '\u00A3', // Pound
    '\u00A5', // Yen
    'A\$',
    'C\$',
    'CHF',
    'R',
    'kr',
  ];

  static const List<String> _currencyLabels = [
    'INR (\u20B9)',
    'USD (\$)',
    'EUR (\u20AC)',
    'GBP (\u00A3)',
    'JPY (\u00A5)',
    'AUD (A\$)',
    'CAD (C\$)',
    'CHF (CHF)',
    'ZAR (R)',
    'SEK (kr)',
  ];

  void _handleAppLockToggle(SettingsProvider settings) {
    if (!settings.appLockEnabled) {
      // Turning ON: navigate to PIN setup, then enable
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LockScreen(
            isSetup: true,
            onUnlocked: () {
              Navigator.of(context).pop();
              settings.toggleAppLock();
              setState(() {});
            },
          ),
        ),
      );
    } else {
      // Turning OFF: remove PIN and disable
      AuthService().removePin();
      AuthService().setBiometricEnabled(false);
      settings.toggleAppLock();
      setState(() {});
    }
  }

  void _navigateToPinSetup() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LockScreen(
          isSetup: true,
          onUnlocked: () {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('PIN updated successfully'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _scanSmsNow() async {
    setState(() {
      _isScanningSms = true;
      _lastScanCount = null;
    });

    try {
      final transactionProvider =
          Provider.of<TransactionProvider>(context, listen: false);
      final count = await transactionProvider.syncSmsTransactions();
      if (mounted) {
        setState(() {
          _lastScanCount = count;
          _isScanningSms = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              count > 0
                  ? 'Found $count new transaction${count == 1 ? '' : 's'}!'
                  : 'No new transactions found.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isScanningSms = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('SMS scan failed: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _showBudgetDialog() async {
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    final controller = TextEditingController(
      text: settings.monthlyBudget > 0
          ? settings.monthlyBudget.toStringAsFixed(0)
          : '',
    );

    final result = await showDialog<double>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Set Monthly Budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Set a spending limit to help you stay on track.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                decoration: InputDecoration(
                  prefixText: '${settings.currencySymbol} ',
                  hintText: 'Enter amount',
                  labelText: 'Monthly Budget',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            if (settings.monthlyBudget > 0)
              TextButton(
                onPressed: () => Navigator.pop(context, 0.0),
                child: Text(
                  'Remove',
                  style: TextStyle(color: AppTheme.accentRed),
                ),
              ),
            FilledButton(
              onPressed: () {
                final value = double.tryParse(controller.text);
                if (value != null && value > 0) {
                  Navigator.pop(context, value);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      await settings.setMonthlyBudget(result);
    }
  }

  Future<void> _showCurrencyPicker() async {
    final settings = Provider.of<SettingsProvider>(context, listen: false);

    await showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                child: Row(
                  children: [
                    Text(
                      'Select Currency',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _currencies.length,
                  itemBuilder: (context, index) {
                    final isSelected =
                        settings.currencySymbol == _currencies[index];
                    return ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primaryColor.withValues(alpha: 0.15)
                              : Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _currencies[index],
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? AppTheme.primaryColor
                                : Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      title: Text(_currencyLabels[index]),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle,
                              color: AppTheme.primaryColor)
                          : null,
                      onTap: () {
                        settings.setCurrencySymbol(_currencies[index]);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmClearData() async {
    final firstConfirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: AppTheme.accentOrange,
            size: 48,
          ),
          title: const Text('Clear All Data?'),
          content: const Text(
            'This will permanently delete all your transactions, '
            'reminders, and earnings. Your settings will be preserved.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.accentRed,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );

    if (firstConfirm != true || !mounted) return;

    final secondConfirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          icon: const Icon(
            Icons.delete_forever_rounded,
            color: AppTheme.accentRed,
            size: 48,
          ),
          title: const Text('This Cannot Be Undone'),
          content: const Text(
            'Are you absolutely sure? All data will be permanently '
            'erased and cannot be recovered.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Go Back'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.accentRed,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete Everything'),
            ),
          ],
        );
      },
    );

    if (secondConfirm != true || !mounted) return;

    final txnProvider = context.read<TransactionProvider>();
    final reminderProvider = context.read<ReminderProvider>();
    final earningProvider = context.read<EarningProvider>();

    await txnProvider.clearAll();
    await reminderProvider.clearAll();
    await earningProvider.clearAll();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All data has been cleared.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _formatLastSync(DateTime? lastSync) {
    if (lastSync == null) return 'Never synced';
    final now = DateTime.now();
    final diff = now.difference(lastSync);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';

    return '${lastSync.day}/${lastSync.month}/${lastSync.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              // ── Appearance ──────────────────────────────────────
              _buildSectionHeader(context, 'Appearance'),
              _buildCard(
                context,
                children: [
                  _buildSwitchTile(
                    context,
                    icon: Icons.dark_mode_rounded,
                    iconColor: AppTheme.secondaryColor,
                    title: 'Dark Mode',
                    subtitle: 'Switch between light and dark themes',
                    value: settings.isDarkMode,
                    onChanged: (_) => settings.toggleDarkMode(),
                  ),
                  _buildDivider(context),
                  _buildTapTile(
                    context,
                    icon: Icons.currency_exchange_rounded,
                    iconColor: AppTheme.accentGreen,
                    title: 'Currency',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.accentGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        settings.currencySymbol,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppTheme.accentGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    onTap: _showCurrencyPicker,
                  ),
                ],
              ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.02),

              // ── SMS & Automation ────────────────────────────────
              _buildSectionHeader(context, 'SMS & Automation'),
              _buildCard(
                context,
                children: [
                  _buildSwitchTile(
                    context,
                    icon: Icons.sms_rounded,
                    iconColor: AppTheme.primaryColor,
                    title: 'Read SMS Messages',
                    subtitle: 'Detect transactions from bank SMS',
                    value: settings.smsReadingEnabled,
                    onChanged: (_) => settings.toggleSmsReading(),
                  ),
                  _buildDivider(context),
                  _buildSwitchTile(
                    context,
                    icon: Icons.auto_fix_high_rounded,
                    iconColor: AppTheme.accentOrange,
                    title: 'Auto-parse Transactions',
                    subtitle: 'Automatically add detected transactions',
                    value: settings.autoParseEnabled,
                    enabled: settings.smsReadingEnabled,
                    onChanged: (_) => settings.toggleAutoParse(),
                  ),
                  _buildDivider(context),
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.secondaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: _isScanningSms
                          ? Padding(
                              padding: const EdgeInsets.all(10),
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppTheme.secondaryColor,
                              ),
                            )
                          : const Icon(
                              Icons.radar_rounded,
                              color: AppTheme.secondaryColor,
                              size: 22,
                            ),
                    ),
                    title: Text(
                      'Scan SMS Now',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: !settings.smsReadingEnabled
                            ? theme.textTheme.bodyMedium?.color
                            : null,
                      ),
                    ),
                    subtitle: Text(
                      _isScanningSms
                          ? 'Scanning messages...'
                          : _lastScanCount != null
                              ? 'Found $_lastScanCount transaction${_lastScanCount == 1 ? '' : 's'}'
                              : _formatLastSync(null),
                      style: theme.textTheme.bodyMedium,
                    ),
                    trailing: !_isScanningSms && settings.smsReadingEnabled
                        ? FilledButton.tonal(
                            onPressed: _scanSmsNow,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Scan'),
                          )
                        : null,
                    enabled: settings.smsReadingEnabled,
                  ),
                ],
              ).animate().fadeIn(duration: 300.ms, delay: 50.ms).slideY(begin: 0.02),

              // ── Notifications ───────────────────────────────────
              _buildSectionHeader(context, 'Notifications'),
              _buildCard(
                context,
                children: [
                  _buildSwitchTile(
                    context,
                    icon: Icons.notifications_active_rounded,
                    iconColor: AppTheme.accentOrange,
                    title: 'Enable Notifications',
                    subtitle: 'Receive alerts for transactions and reminders',
                    value: settings.notificationsEnabled,
                    onChanged: (_) => settings.toggleNotifications(),
                  ),
                  _buildDivider(context),
                  _buildSwitchTile(
                    context,
                    icon: Icons.summarize_rounded,
                    iconColor: AppTheme.accentPink,
                    title: 'Daily Summary',
                    subtitle: 'Get a spending recap every evening',
                    value: settings.dailySummaryEnabled,
                    enabled: settings.notificationsEnabled,
                    onChanged: (_) => settings.toggleDailySummary(),
                  ),
                ],
              ).animate().fadeIn(duration: 300.ms, delay: 100.ms).slideY(begin: 0.02),

              // ── Security ────────────────────────────────────────
              _buildSectionHeader(context, 'Security'),
              _buildCard(
                context,
                children: [
                  _buildSwitchTile(
                    context,
                    icon: Icons.lock_rounded,
                    iconColor: AppTheme.accentRed,
                    title: 'App Lock',
                    subtitle: AuthService().isPinSet()
                        ? 'PIN is set. Tap to change or remove.'
                        : 'Set a 4-digit PIN to lock the app',
                    value: settings.appLockEnabled,
                    onChanged: (_) => _handleAppLockToggle(settings),
                  ),
                  if (settings.appLockEnabled && AuthService().isPinSet()) ...[
                    _buildDivider(context),
                    _buildTapTile(
                      context,
                      icon: Icons.pin_rounded,
                      iconColor: AppTheme.primaryColor,
                      title: 'Change PIN',
                      subtitle: 'Set a new 4-digit PIN',
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                      onTap: () => _navigateToPinSetup(),
                    ),
                    _buildDivider(context),
                    _buildSwitchTile(
                      context,
                      icon: Icons.fingerprint_rounded,
                      iconColor: AppTheme.accentOrange,
                      title: 'Fingerprint / Face Unlock',
                      subtitle: _biometricHardwareAvailable
                          ? 'Quick unlock with biometrics'
                          : 'No biometric hardware detected',
                      value: AuthService().isBiometricEnabled(),
                      enabled: _biometricHardwareAvailable,
                      onChanged: (_) async {
                        final auth = AuthService();
                        final newValue = !auth.isBiometricEnabled();
                        if (newValue) {
                          // Test biometric before enabling
                          final success = await auth.authenticateWithBiometric();
                          if (!success) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Biometric authentication failed. Please try again.'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                            return;
                          }
                        }
                        await auth.setBiometricEnabled(newValue);
                        setState(() {});
                      },
                    ),
                  ],
                  _buildDivider(context),
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.accentGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.shield_rounded,
                        color: AppTheme.accentGreen,
                        size: 22,
                      ),
                    ),
                    title: Text(
                      'Data Privacy',
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      'All data is stored locally on your device',
                      style: theme.textTheme.bodyMedium,
                    ),
                    trailing: Icon(
                      Icons.verified_user_rounded,
                      color: AppTheme.accentGreen,
                      size: 20,
                    ),
                  ),
                ],
              ).animate().fadeIn(duration: 300.ms, delay: 150.ms).slideY(begin: 0.02),

              // ── Budget ──────────────────────────────────────────
              _buildSectionHeader(context, 'Budget'),
              _buildCard(
                context,
                children: [
                  _buildTapTile(
                    context,
                    icon: Icons.account_balance_wallet_rounded,
                    iconColor: AppTheme.primaryColor,
                    title: 'Monthly Budget',
                    subtitle: settings.monthlyBudget > 0
                        ? '${settings.currencySymbol} ${settings.monthlyBudget.toStringAsFixed(0)}'
                        : 'Not set',
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                    onTap: _showBudgetDialog,
                  ),
                ],
              ).animate().fadeIn(duration: 300.ms, delay: 200.ms).slideY(begin: 0.02),

              // ── Data Management ─────────────────────────────────
              _buildSectionHeader(context, 'Data Management'),
              _buildCard(
                context,
                children: [
                  _buildTapTile(
                    context,
                    icon: Icons.upload_file_rounded,
                    iconColor: AppTheme.secondaryColor,
                    title: 'Export Data',
                    subtitle: 'Export transactions as CSV',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: colorScheme.onSurface.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Soon',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Export feature coming soon!'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                  _buildDivider(context),
                  _buildTapTile(
                    context,
                    icon: Icons.delete_sweep_rounded,
                    iconColor: AppTheme.accentRed,
                    title: 'Clear All Data',
                    subtitle: 'Permanently delete all transactions and records',
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                    onTap: _confirmClearData,
                  ),
                ],
              ).animate().fadeIn(duration: 300.ms, delay: 250.ms).slideY(begin: 0.02),

              // ── About ───────────────────────────────────────────
              _buildSectionHeader(context, 'About'),
              _buildCard(
                context,
                children: [
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.info_outline_rounded,
                        color: AppTheme.primaryColor,
                        size: 22,
                      ),
                    ),
                    title: Text(
                      'App Version',
                      style: theme.textTheme.titleMedium,
                    ),
                    trailing: Text(
                      '1.0.0',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ).animate().fadeIn(duration: 300.ms, delay: 300.ms).slideY(begin: 0.02),

              // ── Footer ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Made with ',
                          style: theme.textTheme.bodyMedium,
                        ),
                        Icon(
                          Icons.favorite_rounded,
                          size: 16,
                          color: AppTheme.accentRed,
                        ),
                        Text(
                          ' for your finances',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Expense Manager',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              )
                  .animate()
                  .fadeIn(duration: 400.ms, delay: 350.ms),

              const SizedBox(height: 16),
            ],
          );
        },
      ),
    );
  }

  // ── Section header ────────────────────────────────────────────────────────
  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 20, 32, 6),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
      ),
    );
  }

  // ── Card wrapper ──────────────────────────────────────────────────────────
  Widget _buildCard(BuildContext context, {required List<Widget> children}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(children: children),
      ),
    );
  }

  // ── Divider ───────────────────────────────────────────────────────────────
  Widget _buildDivider(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Divider(height: 1),
    );
  }

  // ── Switch tile ───────────────────────────────────────────────────────────
  Widget _buildSwitchTile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool enabled = true,
  }) {
    final theme = Theme.of(context);
    final opacity = enabled ? 1.0 : 0.4;

    return Opacity(
      opacity: opacity,
      child: SwitchListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        secondary: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
        title: Text(title, style: theme.textTheme.titleMedium),
        subtitle: subtitle != null
            ? Text(subtitle, style: theme.textTheme.bodyMedium)
            : null,
        value: value,
        onChanged: enabled ? onChanged : null,
      ),
    );
  }

  // ── Tappable tile ─────────────────────────────────────────────────────────
  Widget _buildTapTile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(title, style: theme.textTheme.titleMedium),
      subtitle: subtitle != null
          ? Text(subtitle, style: theme.textTheme.bodyMedium)
          : null,
      trailing: trailing,
      onTap: onTap,
    );
  }
}
