import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

/// Asks Android's WorkManager to run [dispatcher] now and then, even when the
/// app is closed.
class BackgroundScheduler {
  BackgroundScheduler(this.dispatcher);

  static const taskName = 'checkAlerts';

  final void Function() dispatcher;
  Future<void>? _ready;

  Future<void> _init() => _ready ??= Workmanager().initialize(dispatcher);

  Future<void> start() => _guard(() async {
    await _init();
    await Workmanager().registerPeriodicTask(
      taskName,
      taskName,
      // The shortest Android allows. It may run later to save battery.
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
      // Keep the schedule that is already there.
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  });

  Future<void> stop() => _guard(() async {
    await _init();
    await Workmanager().cancelByUniqueName(taskName);
  });

  Future<void> _guard(Future<void> Function() task) async {
    try {
      await task();
    } catch (e) {
      debugPrint('Background checks not scheduled: $e');
    }
  }
}
