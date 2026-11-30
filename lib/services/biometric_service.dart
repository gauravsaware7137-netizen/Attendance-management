import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

/// Centralized Biometric Authentication Service (Fingerprint / FaceID / TouchID).
/// Provides device hardware checks, fallback logic, and biometric prompt execution.
class BiometricService {
  final LocalAuthentication _auth;

  BiometricService({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  /// Checks whether this device hardware supports biometric authentication
  Future<bool> isBiometricsSupported() async {
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      return false;
    }
    try {
      final isSupported = await _auth.isDeviceSupported();
      if (!isSupported) return false;
      return await _auth.canCheckBiometrics;
    } catch (e) {
      debugPrint('isBiometricsSupported error: $e');
      return false;
    }
  }

  /// Lists available biometric types (e.g. fingerprint, face, iris)
  Future<List<BiometricType>> getAvailableBiometrics() async {
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      return [];
    }
    try {
      return await _auth.getAvailableBiometrics();
    } catch (e) {
      debugPrint('getAvailableBiometrics error: $e');
      return [];
    }
  }

  /// Prompts the user with the native OS biometric scanner
  Future<bool> authenticate({
    String reason = 'Scan fingerprint or Face ID to unlock Admin Console',
  }) async {
    try {
      final supported = await isBiometricsSupported();
      if (!supported) return false;

      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (e) {
      debugPrint('Biometric authenticate error: $e');
      return false;
    }
  }
}
