import 'dart:math';

import 'package:sensors_plus/sensors_plus.dart';

/// Turns accelerometer readings into "the phone was shaken" events.
class ShakeDetector {
  ShakeDetector({Stream<AccelerometerEvent> Function()? readings})
    : _readings = readings ?? _phoneReadings;

  final Stream<AccelerometerEvent> Function() _readings;

  static Stream<AccelerometerEvent> _phoneReadings() =>
      accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval);

  /// The accelerometer includes gravity, so a phone lying still reads 1 g
  /// (9.81 m/s²). Walking or picking it up stays below about 2 g, so 2.7 g
  /// is only reached by a deliberate shake.
  static const threshold = 2.7; // in g

  /// One shake gives many strong readings, so ignore the ones that follow.
  static const cooldown = Duration(seconds: 2);

  Stream<void> get shakes {
    DateTime? last;
    return _readings().where((r) {
      // Length of the (x, y, z) vector: direction does not matter.
      final g = sqrt(r.x * r.x + r.y * r.y + r.z * r.z) / 9.81;
      if (g < threshold) return false;
      if (last != null && r.timestamp.difference(last!) < cooldown) {
        return false;
      }
      last = r.timestamp;
      return true;
    });
  }
}
