import 'package:flutter/foundation.dart';

import '../repositories/lock_repository.dart';
import '../services/biometric_service.dart';
import 'auth_view_model.dart';

/// Decides when the app is locked and checks the PIN or fingerprint.
class LockViewModel extends ChangeNotifier {
  LockViewModel(
    this._repository,
    this._biometrics,
    this._auth, {
    this.now = DateTime.now,
  }) {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  /// A short trip away (camera, another app) does not lock the app.
  static const gracePeriod = Duration(seconds: 30);

  final LockRepository _repository;
  final BiometricService _biometrics;
  final AuthViewModel _auth;
  final DateTime Function() now; // replaced by tests

  String? _uid;
  bool _isLocked = false;
  DateTime? _leftAt; // when the app went to the background
  String? _error;

  bool get isLocked => _isLocked;
  bool get isEnabled => _uid != null && _repository.hasPin(_uid!);
  bool get usesBiometrics => _uid != null && _repository.usesBiometrics(_uid!);
  String? get error => _error;

  void _onAuthChanged() {
    final uid = _auth.isSignedIn ? _auth.user!.uid : null;
    if (uid == _uid) return;
    _uid = uid;
    // Lock when the app opens with a saved session, not straight after
    // someone has just typed their password.
    _isLocked = uid != null && _auth.isSavedSession && isEnabled;
    _error = null;
    notifyListeners();
  }

  // ---------- Lifecycle (called by LifecycleWatcher) ----------

  void onBackground() => _leftAt ??= now();

  void onForeground() {
    final left = _leftAt;
    _leftAt = null;
    if (left == null || !isEnabled || _isLocked) return;
    if (now().difference(left) >= gracePeriod) {
      _isLocked = true;
      _error = null;
      notifyListeners();
    }
  }

  // ---------- Unlocking ----------

  Future<void> unlockWithPin(String pin) async {
    final left = await _repository.checkPin(_uid!, pin);
    if (left == null) {
      _isLocked = false;
      _error = null;
    } else if (left == 0) {
      await usePasswordInstead();
      return;
    } else {
      _error = 'Wrong PIN. Tries left: $left';
    }
    notifyListeners();
  }

  Future<void> unlockWithBiometrics() async {
    if (!_isLocked || !usesBiometrics) return;
    if (!await _biometrics.authenticate()) return; // the PIN still works
    _isLocked = false;
    _error = null;
    notifyListeners();
  }

  /// The fallback that always works: turn the lock off and sign out, so that
  /// only someone who knows the password can get back in.
  Future<void> usePasswordInstead() async {
    await _repository.remove(_uid!);
    await _auth.signOut(); // _onAuthChanged then unlocks
  }

  // ---------- Settings (used by the Profile screen) ----------

  Future<bool> canUseBiometrics() => _biometrics.isAvailable();

  Future<void> setPin(String pin) async {
    await _repository.savePin(_uid!, pin);
    notifyListeners();
  }

  /// Turning it on asks for the fingerprint once, to show that it works.
  Future<void> setBiometrics(bool on) async {
    if (on && !await _biometrics.authenticate()) return;
    await _repository.setBiometrics(_uid!, on);
    notifyListeners();
  }

  Future<void> turnOff() async {
    await _repository.remove(_uid!);
    notifyListeners();
  }

  /// After the account has been deleted.
  Future<void> forget(String uid) => _repository.remove(uid);

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
