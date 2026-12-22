import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The App PIN and lock settings of each account on this phone.
///
/// The PIN itself is never saved: only a salted SHA-256 hash of it. A 4-digit
/// PIN can still be guessed by someone who copies the app's data, so the lock
/// protects against a person picking up your phone, not against an expert.
class LockRepository {
  LockRepository(this._prefs);

  static const maxTries = 5;

  final SharedPreferences _prefs;

  bool hasPin(String uid) => _prefs.containsKey('pinHash_$uid');
  bool usesBiometrics(String uid) => _prefs.getBool('biometric_$uid') ?? false;

  Future<void> savePin(String uid, String pin) async {
    // The salt makes the same PIN hash differently on every phone.
    final random = Random.secure();
    final salt = base64Encode([
      for (var i = 0; i < 16; i++) random.nextInt(256),
    ]);
    await _prefs.setString('pinSalt_$uid', salt);
    await _prefs.setString('pinHash_$uid', _hash(salt, pin));
    await _prefs.remove('pinTries_$uid');
  }

  Future<void> setBiometrics(String uid, bool on) =>
      _prefs.setBool('biometric_$uid', on);

  /// Null if [pin] is right, otherwise how many tries are left. The count is
  /// saved, so closing the app does not give new tries.
  Future<int?> checkPin(String uid, String pin) async {
    final salt = _prefs.getString('pinSalt_$uid') ?? '';
    if (_hash(salt, pin) == _prefs.getString('pinHash_$uid')) {
      await _prefs.remove('pinTries_$uid');
      return null;
    }
    final wrong = (_prefs.getInt('pinTries_$uid') ?? 0) + 1;
    await _prefs.setInt('pinTries_$uid', wrong);
    return max(0, maxTries - wrong);
  }

  /// Turns the lock off for this account.
  Future<void> remove(String uid) async {
    for (final key in ['pinSalt', 'pinHash', 'pinTries', 'biometric']) {
      await _prefs.remove('${key}_$uid');
    }
  }

  String _hash(String salt, String pin) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();
}
