import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

/// Fingerprint or face check, done by Android itself. The app only learns
/// "yes" or "no" and never sees the fingerprint.
class BiometricService {
  final _auth = LocalAuthentication();

  /// True if this phone has a fingerprint or face set up.
  Future<bool> isAvailable() async {
    try {
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (e) {
      debugPrint('Biometrics not available: $e');
      return false;
    }
  }

  Future<bool> authenticate() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Unlock Dreamfloor',
        biometricOnly: true, // our own PIN is the fallback
      );
    } catch (e) {
      debugPrint('Biometric check failed: $e'); // e.g. the user cancelled
      return false;
    }
  }
}
