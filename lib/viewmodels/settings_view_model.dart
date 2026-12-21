import 'package:flutter/material.dart';

import '../repositories/settings_repository.dart';

/// The user's preferences. MaterialApp watches it, so a theme change shows
/// at once.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._repository);

  final SettingsRepository _repository;

  ThemeMode get themeMode => ThemeMode.values.byName(_repository.themeName);
  bool get priceAlerts => _repository.priceAlerts;
  bool get orderFills => _repository.orderFills;
  bool get shakeToRefresh => _repository.shakeToRefresh;
  bool get onboardingDone => _repository.onboardingDone;

  Future<void> setThemeMode(ThemeMode mode) =>
      _save(_repository.saveThemeName(mode.name));
  Future<void> setPriceAlerts(bool on) =>
      _save(_repository.savePriceAlerts(on));
  Future<void> setOrderFills(bool on) => _save(_repository.saveOrderFills(on));
  Future<void> setShakeToRefresh(bool on) =>
      _save(_repository.saveShakeToRefresh(on));
  Future<void> finishOnboarding() => _save(_repository.saveOnboardingDone());

  Future<void> _save(Future<void> write) async {
    await write;
    notifyListeners();
  }
}
