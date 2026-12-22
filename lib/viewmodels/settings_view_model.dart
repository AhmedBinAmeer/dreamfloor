import 'package:flutter/material.dart';

import '../repositories/settings_repository.dart';
import '../services/exchange_rate_service.dart';

/// The user's preferences. MaterialApp watches it, so a theme change shows
/// at once.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._repository, [this._rates]);

  final SettingsRepository _repository;
  final ExchangeRateService? _rates;

  bool get showPkr => _repository.showPkr;
  double get pkrRate => _repository.pkrRate;

  /// The rupee rate to convert with, or null if rupees are switched off.
  double? get activePkrRate => showPkr && pkrRate > 0 ? pkrRate : null;

  Future<void> setShowPkr(bool on) async {
    await _save(_repository.saveShowPkr(on));
    if (on && pkrRate == 0) await refreshPkrRate();
  }

  Future<void> setPkrRate(double rate) => _save(_repository.savePkrRate(rate));

  /// False if the rate could not be downloaded; the old one is kept.
  Future<bool> refreshPkrRate() async {
    final rate = await _rates?.fetchPkrPerUsd();
    if (rate == null) return false;
    await setPkrRate(rate);
    return true;
  }

  Locale get locale => Locale(_repository.languageCode); // 'en' or 'ur'
  Future<void> setLanguage(String code) =>
      _save(_repository.saveLanguageCode(code));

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
