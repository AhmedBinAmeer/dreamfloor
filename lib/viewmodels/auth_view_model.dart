import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../repositories/account_repository.dart';
import '../services/firebase_service.dart';

/// Who is signed in. The route guard and the login screens listen to this.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._account, {required this.restoreData});

  final AccountRepository _account;

  /// Runs a change to the stored data and then reloads the screens' data.
  final Future<void> Function(Future<void> Function() change) restoreData;

  AppUser? _user;
  bool _isStarting = true; // still checking for a saved session
  bool _isBusy = false; // a login or register is running
  bool _isSavedSession = false; // signed in since an earlier launch
  String? _error;

  AppUser? get user => _user;

  /// Logged in AND the email is verified: the main app may be shown.
  bool get isSignedIn => _user?.emailVerified ?? false;

  /// Logged in, but the verification link has not been clicked yet.
  bool get needsVerification => _user != null && !_user!.emailVerified;

  bool get isStarting => _isStarting;
  bool get isBusy => _isBusy;
  bool get isSavedSession => _isSavedSession;
  String? get error => _error;

  /// Called once at start up: stays signed in from last time, even offline.
  Future<void> start() async {
    final saved = _account.currentUser;
    if (saved != null) {
      _isSavedSession = true;
      if (!saved.emailVerified) {
        _user = saved; // the guard shows the verify screen
      } else if (await _account.isRestored(saved)) {
        _user = saved;
        _account.resumeUploads();
      } else {
        // The app was closed half way through a login, so finish it.
        await _enter(() async => saved);
      }
    }
    _isStarting = false;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) =>
      _enter(() => _account.signIn(email, password));

  Future<void> register(String name, String email, String password) =>
      _enter(() => _account.register(name, email, password));

  Future<void> signInWithGoogle() => _enter(_account.signInWithGoogle);

  /// [authenticate] returns null if the user backed out.
  Future<void> _enter(Future<AppUser?> Function() authenticate) async {
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      final user = await authenticate();
      if (user != null) {
        // Nothing is synced until the email address is verified.
        if (user.emailVerified) {
          await restoreData(() => _account.restore(user));
        }
        _user = user; // only now does the route guard let them in
      }
    } on AccountException catch (e) {
      _error = e.message;
      // Do not stay half signed in if the data could not be loaded.
      _user = null;
      await _account.signOut();
    }
    _isBusy = false;
    notifyListeners();
  }

  /// "I've verified": asks Firebase again and lets them in if it is true.
  Future<void> checkVerification() async {
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      final user = await _account.reloadUser();
      if (user.emailVerified) {
        _isSavedSession = false;
        await _enter(() async => user);
        return;
      }
      _error = 'Not verified yet. Open the link in the email first.';
    } on AccountException catch (e) {
      _error = e.message;
    }
    _isBusy = false;
    notifyListeners();
  }

  // These return null when they work, otherwise the message to show.

  Future<String?> resendVerification() => _attempt(_account.sendVerification);

  Future<String?> sendPasswordReset(String email) =>
      _attempt(() => _account.sendPasswordReset(email));

  Future<String?> changePassword(String current, String next) =>
      _attempt(() => _account.changePassword(current, next));

  Future<String?> deleteAccount(String? password) async {
    var deleted = false;
    final problem = await _attempt(
      () => restoreData(() async {
        deleted = await _account.deleteAccount(password);
      }),
    );
    if (problem != null) return problem;
    if (!deleted) return 'Cancelled. Nothing was deleted.';
    _user = null;
    notifyListeners();
    return null;
  }

  Future<String?> _attempt(Future<void> Function() task) async {
    try {
      await task();
      return null;
    } on AccountException catch (e) {
      return e.message;
    }
  }

  Future<void> signOut() async {
    await _account.signOut();
    _user = null;
    _isSavedSession = false;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
