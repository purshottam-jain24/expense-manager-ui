import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'providers/transaction_provider.dart';
import 'providers/reminder_provider.dart';
import 'providers/earning_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/account_provider.dart';
import 'services/database_service.dart';
import 'services/notification_service.dart';
import 'services/preferences_service.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';
import 'screens/app_shell.dart';
import 'screens/lock_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize services
  await PreferencesService().initialize();
  await DatabaseService().database;
  await NotificationService().initialize();
  await AuthService().initialize();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.scaffoldDark,
    ),
  );

  runApp(const ExpenseManagerApp());
}

class ExpenseManagerApp extends StatelessWidget {
  const ExpenseManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => TransactionProvider()),
        ChangeNotifierProvider(create: (_) => ReminderProvider()),
        ChangeNotifierProvider(create: (_) => EarningProvider()),
        ChangeNotifierProvider(create: (_) => AccountProvider()),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'ExpenseWise',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: settings.themeMode,
            home: const _AppGate(),
          );
        },
      ),
    );
  }
}

/// Gate that decides: show lock screen or go straight to app
class _AppGate extends StatefulWidget {
  const _AppGate();

  @override
  State<_AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<_AppGate> with WidgetsBindingObserver {
  bool _isLocked = true;
  bool _needsSetup = false;
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkAuthState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _checkAuthState() {
    final auth = AuthService();
    final settings = PreferencesService();

    if (!settings.appLockEnabled) {
      // No lock enabled - go straight to app
      setState(() {
        _isLocked = false;
        _checked = true;
      });
    } else if (!auth.isPinSet()) {
      // Lock is enabled but no PIN set yet - needs setup
      setState(() {
        _isLocked = true;
        _needsSetup = true;
        _checked = true;
      });
    } else {
      // Lock enabled, PIN set - show lock screen
      setState(() {
        _isLocked = true;
        _needsSetup = false;
        _checked = true;
      });
    }
  }

  // Lock the app when it goes to background (like Paytm)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final settings = PreferencesService();
      if (settings.appLockEnabled && AuthService().isPinSet()) {
        setState(() {
          _isLocked = true;
          _needsSetup = false;
        });
      }
    }
  }

  void _onUnlocked() {
    setState(() {
      _isLocked = false;
      _needsSetup = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_checked) {
      return const Scaffold(
        backgroundColor: AppTheme.scaffoldDark,
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
      );
    }

    if (_isLocked) {
      return LockScreen(
        onUnlocked: _onUnlocked,
        isSetup: _needsSetup,
      );
    }

    return const AppShell();
  }
}
