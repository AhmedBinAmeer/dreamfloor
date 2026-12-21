import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows notifications made by the app itself (no server involved).
class NotificationService {
  // Android groups notifications into channels the user can turn off.
  static const priceAlerts = (id: 'price_alerts', name: 'Price alerts');
  static const orderFills = (id: 'order_fills', name: 'Order fills');

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  Future<void> _init() => _ready ??= _plugin.initialize(
    settings: const InitializationSettings(
      // A white picture on transparent: res/drawable/ic_notification.xml
      android: AndroidInitializationSettings('ic_notification'),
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

  Future<void> show(
    int id,
    String title,
    String body, {
    ({String id, String name}) channel = priceAlerts,
  }) async {
    await _init();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          color: const Color(0xFF2DE2C4),
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}
