import 'package:flutter/services.dart';

/// Vibration feedback. Android needs no permission for these, and stays quiet
/// if the user has switched touch vibration off.
class HapticsService {
  /// A short tap: an order has been filled.
  static Future<void> orderFilled() => HapticFeedback.mediumImpact();

  /// A longer buzz: a price alert has fired.
  static Future<void> alertFired() => HapticFeedback.vibrate();
}
