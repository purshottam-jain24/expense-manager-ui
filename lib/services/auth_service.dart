import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static const String _pinKey = 'app_pin';
  static const String _biometricEnabledKey = 'biometric_enabled';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  final LocalAuthentication _localAuth = LocalAuthentication();

  bool _initialized = false;
  bool _pinSet = false;
  bool _biometricEnabled = false;

  Future<void> initialize() async {
    if (_initialized) return;

    final pin = await _secureStorage.read(key: _pinKey);
    _pinSet = pin != null;

    final biometric = await _secureStorage.read(key: _biometricEnabledKey);
    _biometricEnabled = biometric == 'true';

    _initialized = true;
  }

  // ---------------------------------------------------------------------------
  // PIN Management
  // ---------------------------------------------------------------------------

  bool isPinSet() => _pinSet;

  Future<void> setPin(String pin) async {
    await _secureStorage.write(key: _pinKey, value: pin);
    _pinSet = true;
  }

  Future<bool> verifyPin(String pin) async {
    final storedPin = await _secureStorage.read(key: _pinKey);
    return storedPin == pin;
  }

  Future<void> removePin() async {
    await _secureStorage.delete(key: _pinKey);
    _pinSet = false;
  }

  // ---------------------------------------------------------------------------
  // Biometric Authentication
  // ---------------------------------------------------------------------------

  bool isBiometricEnabled() => _biometricEnabled;

  Future<bool> canCheckBiometrics() async {
    try {
      return await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();
    } catch (e) {
      return false;
    }
  }

  Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await canCheckBiometrics();
      if (!canCheck) return false;

      final availableBiometrics = await _localAuth.getAvailableBiometrics();
      return availableBiometrics.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _secureStorage.write(
      key: _biometricEnabledKey,
      value: enabled.toString(),
    );
    _biometricEnabled = enabled;
  }

  Future<bool> authenticateWithBiometric() async {
    try {
      final isAvailable = await isBiometricAvailable();
      if (!isAvailable) return false;

      return await _localAuth.authenticate(
        localizedReason: 'Authenticate to access the app',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
    } catch (e) {
      return false;
    }
  }
}
