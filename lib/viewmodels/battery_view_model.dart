import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/battery_service.dart';

/// Battery-aware mode: on when the battery is under 20%.
class BatteryViewModel extends ChangeNotifier {
  BatteryViewModel(BatteryService? service) {
    _subscription = service?.lowBattery.listen((low) {
      if (low == _isSaving) return;
      _isSaving = low;
      notifyListeners();
    });
  }

  StreamSubscription<bool>? _subscription;
  bool _isSaving = false;

  bool get isSaving => _isSaving;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
