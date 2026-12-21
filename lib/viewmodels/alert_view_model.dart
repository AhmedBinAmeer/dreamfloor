import 'package:flutter/foundation.dart';

import '../models/alert.dart';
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
  Future<void> checkPrices(Map<String, double> prices) async {
    for (final alert in List.of(_alerts)) {
      final price = prices[alert.symbol];
      if (!alert.isActive || price == null || !alert.isReachedBy(price)) {
        continue;
      }
      final triggered = alert.triggered();
      // Marked before any await, so the next price cannot fire it again.
      _alerts = [for (final a in _alerts) a.id == alert.id ? triggered : a];
      notifyListeners();
      await _repository.update(triggered);
      // An alert restored from the cloud may be on a phone that was never
      // asked. Android only shows the question if it has not been answered.
      await _notifications.requestPermission();
      await _notifications.show(
        alert.id!,
        'The Kick: ${coinName(alert.symbol)}',
        '${coinName(alert.symbol)} is ${alert.isAbove ? 'above' : 'below'} '
            '${formatPrice(alert.targetPrice)} '
            '(now ${formatPrice(price)} USDT)',
      );
    }
  }
}
