import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/connectivity_service.dart';

/// Keeps track of online/offline so screens can show the banner.
class ConnectivityViewModel extends ChangeNotifier {
  ConnectivityViewModel(this._service) {
    // Listen for changes, and also ask once for the current state.
    _subscription = _service.onlineChanges.listen(_update);
    _service.isOnline().then(_update);
  }

  final ConnectivityService _service;
  late final StreamSubscription<bool> _subscription;

  bool _isOffline = false;
  bool _isDisposed = false;

  bool get isOffline => _isOffline;

  void _update(bool online) {
    if (_isDisposed || _isOffline == !online) return; // nothing changed
    _isOffline = !online;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _subscription.cancel(); // stop listening, to avoid a memory leak
    super.dispose();
  }
}
