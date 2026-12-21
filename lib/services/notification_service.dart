import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows notifications made by the app itself (no server involved).
class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  Future<void> _init() => _ready ??= _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );

  /// Android 13 and newer ask the user. False means they said no.
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? true;
  }

  Future<void> show(int id, String title, String body) async {
    await _init();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      // Android groups notifications into channels the user can turn off.
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'price_alerts',
          'Price alerts',
          channelDescription: 'The Kick: a price crossed your target',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}
