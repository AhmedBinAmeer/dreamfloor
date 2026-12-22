import 'package:flutter/foundation.dart';

import '../models/alert.dart';
import '../models/order.dart';
import '../repositories/alert_repository.dart';
import '../services/notification_service.dart';
import '../views/widgets/formatters.dart';

/// The list of price alerts, and the check that fires them.
class AlertViewModel extends ChangeNotifier {
  AlertViewModel(this._repository, this._notifications);

  final AlertRepository _repository;
  final NotificationService _notifications;

  List<Alert> _alerts = [];

  List<Alert> get alerts => _alerts;

  Future<void> load() async {
    _alerts = await _repository.load();
    notifyListeners();
  }

  /// Back in the app: the background task may have fired some alerts. Saving
  /// those again also updates the cloud copy, which it could not do.
  Future<void> reload() async {
    final waiting = {
      for (final a in _alerts)
        if (a.isActive) a.id,
    };
    await load();
    for (final alert in _alerts) {
      if (!alert.isActive && waiting.contains(alert.id)) {
        await _repository.update(alert);
      }
    }
  }

  /// Saves a new alert. Returns false if notifications are not allowed.
  Future<bool> create({
    required String symbol,
    required bool isAbove,
    required double targetPrice,
  }) async {
    final allowed = await _notifications.requestPermission();
    await _repository.add(
      Alert(
        symbol: symbol,
        targetPrice: targetPrice,
        isAbove: isAbove,
        createdAt: DateTime.now(),
      ),
    );
    await load();
    return allowed;
  }

  Future<void> delete(Alert alert) async {
    // Dismissible needs the row gone at once, before the database finishes.
    _alerts = _alerts.where((a) => a.id != alert.id).toList();
    notifyListeners();
    await _repository.delete(alert);
  }

  /// Undo: saves the deleted alert again.
  Future<void> restore(Alert alert) async {
    await _repository.add(alert);
    await load();
  }

  /// Called with fresh prices. Fires every active alert that is reached.
  /// With [notify] off, the alert is only marked as triggered.
  /// Returns true if any alert fired.
  Future<bool> checkPrices(
    Map<String, double> prices, {
    bool notify = true,
    bool askPermission = true, // false in the background: there is no screen
  }) async {
    var fired = false;
    for (final alert in List.of(_alerts)) {
      final price = prices[alert.symbol];
      if (!alert.isActive || price == null || !alert.isReachedBy(price)) {
        continue;
      }
      fired = true;
      final triggered = alert.triggered();
      // Marked before any await, so the next price cannot fire it again.
      _alerts = [for (final a in _alerts) a.id == alert.id ? triggered : a];
      notifyListeners();
      await _repository.update(triggered);
      if (!notify) continue;
      // An alert restored from the cloud may be on a phone that was never
      // asked. Android only shows the question if it has not been answered.
      if (askPermission) await _notifications.requestPermission();
      await _notifications.show(
        alert.id!,
        'The Kick: ${coinName(alert.symbol)}',
        '${coinName(alert.symbol)} is ${alert.isAbove ? 'above' : 'below'} '
            '${formatPrice(alert.targetPrice)} '
            '(now ${formatPrice(price)} USDT)',
      );
    }
    return fired;
  }

  /// Tells the user that a waiting limit order has been filled, or with
  /// another [title] why a coin was sold.
  Future<void> notifyFill(Order order, {String title = 'Order filled'}) async {
    final side = order.side == OrderSide.buy ? 'Bought' : 'Sold';
    await _notifications.requestPermission();
    await _notifications.show(
      // Alert ids start at 1, so order ids are moved out of their way.
      100000 + (order.id ?? 0),
      title,
      '$side ${formatQuantity(order.quantity)} ${coinName(order.symbol)} '
      'at ${formatPrice(order.price)} USDT',
      channel: NotificationService.orderFills,
    );
  }
}
