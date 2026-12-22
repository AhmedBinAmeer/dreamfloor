import 'dart:async';

import 'package:battery_plus/battery_plus.dart';

/// How full the battery is.
class BatteryService {
  final _battery = Battery();

  /// True under 20% while not charging. Checked at the start, when a charger
  /// is plugged in or out, and once a minute (Android sends no level events).
  Stream<bool> get lowBattery {
    final controller = StreamController<bool>();
    StreamSubscription<BatteryState>? changes;
    Timer? timer;
    Future<void> check() async {
      try {
        final level = await _battery.batteryLevel;
        final state = await _battery.batteryState;
        if (!controller.isClosed) {
          controller.add(level < 20 && state != BatteryState.charging);
        }
      } catch (_) {
        // A device without a battery is never low.
      }
    }

    controller.onListen = () {
      check();
      changes = _battery.onBatteryStateChanged.listen(
        (_) => check(),
        onError: (_) {},
      );
      timer = Timer.periodic(const Duration(minutes: 1), (_) => check());
    };
    controller.onCancel = () {
      changes?.cancel();
      timer?.cancel();
    };
    return controller.stream;
  }

  /// Android's battery saver switch.
  Future<bool> isSaveMode() async {
    try {
      return await _battery.isInBatterySaveMode;
    } catch (_) {
      return false;
    }
  }
}
