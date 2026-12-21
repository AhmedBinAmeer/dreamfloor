import 'package:shared_preferences/shared_preferences.dart';

/// Small settings kept with shared_preferences (key-value pairs).
/// They belong to the phone, not to an account, so they are not synced.
class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs; // loaded once in main(), then read at once

  String get themeName => _prefs.getString('theme') ?? 'dark';
  bool get priceAlerts => _prefs.getBool('priceAlerts') ?? true;
  bool get orderFills => _prefs.getBool('orderFills') ?? true;
  bool get shakeToRefresh => _prefs.getBool('shakeToRefresh') ?? true;
  bool get onboardingDone => _prefs.getBool('onboardingDone') ?? false;

  Future<void> saveThemeName(String name) => _prefs.setString('theme', name);
  Future<void> savePriceAlerts(bool on) => _prefs.setBool('priceAlerts', on);
  Future<void> saveOrderFills(bool on) => _prefs.setBool('orderFills', on);
  Future<void> saveShakeToRefresh(bool on) =>
      _prefs.setBool('shakeToRefresh', on);
  Future<void> saveOnboardingDone() => _prefs.setBool('onboardingDone', true);
}
