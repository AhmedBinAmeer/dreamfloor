import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../repositories/account_repository.dart';
import '../services/firebase_service.dart';

/// Who is signed in. The route guard and the login screen listen to this.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._account, {required this.restoreData});

  final AccountRepository _account;

  /// Runs the restore and then reloads the screens' data.
  final Future<void> Function(Future<void> Function() restore) restoreData;

  AppUser? _user;
  bool _isStarting = true; // still checking for a saved session
  bool _isBusy = false; // a login or register is running
  String? _error;

  AppUser? get user => _user;
  bool get isSignedIn => _user != null;
  bool get isStarting => _isStarting;
  bool get isBusy => _isBusy;
  String? get error => _error;

  /// Called once at start up: stays signed in from last time, even offline.
  Future<void> start() async {
    final saved = _account.currentUser;
    if (saved != null) {
      if (await _account.isRestored(saved)) {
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

  Future<void> _enter(Future<AppUser> Function() authenticate) async {
    _isBusy = true;
    _error = null;
    notifyListeners();
    try {
      final user = await authenticate();
      await restoreData(() => _account.restore(user));
      _user = user; // only now does the route guard let them in
    } on AccountException catch (e) {
      _error = e.message;
      // Do not stay half signed in if the data could not be loaded.
      await _account.signOut();
    }
    _isBusy = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _account.signOut();
    _user = null;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
