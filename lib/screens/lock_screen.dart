import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class LockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;
  final bool isSetup;

  const LockScreen({
    super.key,
    required this.onUnlocked,
    this.isSetup = false,
  });

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with TickerProviderStateMixin {
  static const int _pinLength = 4;

  String _enteredPin = '';
  String _firstPin = ''; // used in setup mode for confirm step
  bool _isConfirmStep = false;
  bool _isProcessing = false;
  bool _biometricAvailable = false;
  String _statusMessage = '';
  bool _isError = false;

  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;

  late final AnimationController _dotScaleController;
  late final Animation<double> _dotScaleAnimation;

  @override
  void initState() {
    super.initState();

    // Shake animation: quick horizontal oscillation
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -12), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -12, end: 12), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 12, end: -8), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -8, end: 8), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8, end: -4), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -4, end: 0), weight: 1),
    ]).animate(CurvedAnimation(
      parent: _shakeController,
      curve: Curves.easeOut,
    ));

    // Dot pop-in scale animation
    _dotScaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _dotScaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _dotScaleController, curve: Curves.easeOutBack),
    );

    _initBiometric();
    _updateStatusMessage();
  }

  Future<void> _initBiometric() async {
    final auth = AuthService();
    final available = await auth.isBiometricAvailable();
    final enabled = auth.isBiometricEnabled();
    if (mounted) {
      setState(() => _biometricAvailable = available && enabled);
      // Auto-trigger biometric on lock mode (not setup) only if user enabled it
      if (available && enabled && !widget.isSetup) {
        _authenticateWithBiometric();
      }
    }
  }

  void _updateStatusMessage() {
    if (widget.isSetup) {
      _statusMessage = _isConfirmStep ? 'Confirm your PIN' : 'Create a 4-digit PIN';
    } else {
      _statusMessage = 'Enter your PIN to unlock';
    }
    _isError = false;
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _dotScaleController.dispose();
    super.dispose();
  }

  void _onDigitPressed(int digit) {
    if (_isProcessing || _enteredPin.length >= _pinLength) return;

    HapticFeedback.lightImpact();

    setState(() {
      _enteredPin += digit.toString();
      _isError = false;
    });

    // Trigger the dot pop animation
    _dotScaleController.forward(from: 0);

    if (_enteredPin.length == _pinLength) {
      _handlePinComplete();
    }
  }

  void _onBackspacePressed() {
    if (_isProcessing || _enteredPin.isEmpty) return;

    HapticFeedback.lightImpact();

    setState(() {
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      _isError = false;
    });
  }

  Future<void> _handlePinComplete() async {
    setState(() => _isProcessing = true);

    if (widget.isSetup) {
      await _handleSetupPin();
    } else {
      await _handleVerifyPin();
    }

    setState(() => _isProcessing = false);
  }

  Future<void> _handleSetupPin() async {
    if (!_isConfirmStep) {
      // First entry: save and ask to confirm
      _firstPin = _enteredPin;
      setState(() {
        _enteredPin = '';
        _isConfirmStep = true;
        _updateStatusMessage();
      });
    } else {
      // Confirm entry: check match
      if (_enteredPin == _firstPin) {
        await AuthService().setPin(_enteredPin);
        HapticFeedback.heavyImpact();
        widget.onUnlocked();
      } else {
        _triggerError("PINs don't match. Try again.");
        _firstPin = '';
        _isConfirmStep = false;
        _updateStatusMessage();
      }
    }
  }

  Future<void> _handleVerifyPin() async {
    final verified = await AuthService().verifyPin(_enteredPin);
    if (verified) {
      HapticFeedback.heavyImpact();
      widget.onUnlocked();
    } else {
      _triggerError('Wrong PIN. Try again.');
    }
  }

  void _triggerError(String message) {
    HapticFeedback.heavyImpact();
    _shakeController.forward(from: 0);
    setState(() {
      _statusMessage = message;
      _isError = true;
      _enteredPin = '';
    });
  }

  Future<void> _authenticateWithBiometric() async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    final success = await AuthService().authenticateWithBiometric();
    if (success && mounted) {
      HapticFeedback.heavyImpact();
      widget.onUnlocked();
    }

    if (mounted) {
      setState(() => _isProcessing = false);
    }
  }

  void _showForgotPinDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Forgot PIN?',
          style: TextStyle(
            color: AppTheme.textPrimaryDark,
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
        content: const Text(
          'To reset your PIN, you need to clear the app data from '
          'Settings > Apps > ExpenseWise > Clear Data.\n\n'
          'This will remove your PIN but your synced data will remain safe.',
          style: TextStyle(
            color: AppTheme.textSecondaryDark,
            fontSize: 14,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'OK, Got it',
              style: TextStyle(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldDark,
      body: SafeArea(
        child: Column(
          children: [
            // Top section: logo + status + dots
            Expanded(
              flex: 4,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // App icon
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: AppTheme.primaryColor,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'ExpenseWise',
                    style: TextStyle(
                      color: AppTheme.textPrimaryDark,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Status message
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      _statusMessage,
                      key: ValueKey(_statusMessage),
                      style: TextStyle(
                        color: _isError
                            ? AppTheme.accentRed
                            : AppTheme.textSecondaryDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // PIN dots with shake animation
                  AnimatedBuilder(
                    animation: _shakeAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(_shakeAnimation.value, 0),
                        child: child,
                      );
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_pinLength, (index) {
                        final isFilled = index < _enteredPin.length;
                        final isCurrentDot = index == _enteredPin.length - 1;

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: _buildDot(isFilled, isCurrentDot),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom section: keypad + forgot PIN
            Expanded(
              flex: 5,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildKeypad(),
                  const SizedBox(height: 16),
                  if (!widget.isSetup)
                    TextButton(
                      onPressed: _showForgotPinDialog,
                      child: const Text(
                        'Forgot PIN?',
                        style: TextStyle(
                          color: AppTheme.textSecondaryDark,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  SizedBox(height: bottomPadding > 0 ? 0 : 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDot(bool isFilled, bool isCurrentDot) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      width: isFilled ? 18 : 16,
      height: isFilled ? 18 : 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isFilled
            ? (_isError ? AppTheme.accentRed : AppTheme.primaryColor)
            : Colors.transparent,
        border: Border.all(
          color: _isError
              ? AppTheme.accentRed
              : (isFilled
                  ? AppTheme.primaryColor
                  : AppTheme.textSecondaryDark.withValues(alpha: 0.4)),
          width: 2,
        ),
        boxShadow: isFilled
            ? [
                BoxShadow(
                  color: (_isError ? AppTheme.accentRed : AppTheme.primaryColor)
                      .withValues(alpha: 0.4),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: isCurrentDot && isFilled
          ? AnimatedBuilder(
              animation: _dotScaleAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _dotScaleAnimation.value,
                  child: child,
                );
              },
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isError ? AppTheme.accentRed : AppTheme.primaryColor,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildKeypad() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row: 1 2 3
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildKeypadButton(digit: 1),
              _buildKeypadButton(digit: 2),
              _buildKeypadButton(digit: 3),
            ],
          ),
          const SizedBox(height: 12),
          // Row: 4 5 6
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildKeypadButton(digit: 4),
              _buildKeypadButton(digit: 5),
              _buildKeypadButton(digit: 6),
            ],
          ),
          const SizedBox(height: 12),
          // Row: 7 8 9
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildKeypadButton(digit: 7),
              _buildKeypadButton(digit: 8),
              _buildKeypadButton(digit: 9),
            ],
          ),
          const SizedBox(height: 12),
          // Row: biometric 0 backspace
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildKeypadButton(isBiometric: true),
              _buildKeypadButton(digit: 0),
              _buildKeypadButton(isBackspace: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKeypadButton({
    int? digit,
    bool isBackspace = false,
    bool isBiometric = false,
  }) {
    final bool isSpecialButton = isBackspace || isBiometric;
    final bool showBiometric = isBiometric && _biometricAvailable && !widget.isSetup;

    return SizedBox(
      width: 72,
      height: 72,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (digit != null) {
              _onDigitPressed(digit);
            } else if (isBackspace) {
              _onBackspacePressed();
            } else if (showBiometric) {
              _authenticateWithBiometric();
            }
          },
          borderRadius: BorderRadius.circular(36),
          splashColor: AppTheme.primaryColor.withValues(alpha: 0.15),
          highlightColor: AppTheme.primaryColor.withValues(alpha: 0.08),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSpecialButton
                  ? Colors.transparent
                  : AppTheme.cardDark.withValues(alpha: 0.6),
              border: isSpecialButton
                  ? null
                  : Border.all(
                      color: AppTheme.textSecondaryDark.withValues(alpha: 0.1),
                      width: 1,
                    ),
            ),
            child: Center(
              child: _buildKeypadButtonContent(
                digit: digit,
                isBackspace: isBackspace,
                isBiometric: isBiometric,
                showBiometric: showBiometric,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadButtonContent({
    int? digit,
    required bool isBackspace,
    required bool isBiometric,
    required bool showBiometric,
  }) {
    if (digit != null) {
      return Text(
        digit.toString(),
        style: const TextStyle(
          color: AppTheme.textPrimaryDark,
          fontSize: 28,
          fontWeight: FontWeight.w500,
        ),
      );
    }

    if (isBackspace) {
      return const Icon(
        Icons.backspace_outlined,
        color: AppTheme.textSecondaryDark,
        size: 24,
      );
    }

    if (showBiometric) {
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppTheme.primaryColor.withValues(alpha: 0.12),
        ),
        child: const Icon(
          Icons.fingerprint_rounded,
          color: AppTheme.primaryColor,
          size: 28,
        ),
      );
    }

    // Empty placeholder when biometric not available
    return const SizedBox.shrink();
  }
}
