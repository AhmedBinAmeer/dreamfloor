import 'package:dreamfloor/models/alert.dart';
import 'package:dreamfloor/services/shake_detector.dart';
import 'package:dreamfloor/viewmodels/alert_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'fake_market_repository.dart';

void main() {
  Alert alert({required bool isAbove}) => Alert(
    symbol: 'BTCUSDT',
    targetPrice: 100,
    isAbove: isAbove,
    createdAt: DateTime(2026),
  );

  test('an alert is reached at or beyond its target', () {
    expect(alert(isAbove: true).isReachedBy(99), isFalse);
    expect(alert(isAbove: true).isReachedBy(100), isTrue);
    expect(alert(isAbove: false).isReachedBy(101), isFalse);
    expect(alert(isAbove: false).isReachedBy(90), isTrue);
  });

  test('a reached alert notifies once, even if prices come fast', () async {
    final repository = FakeAlertRepository();
    final notifications = FakeNotificationService();
    await repository.add(alert(isAbove: true));
    final viewModel = AlertViewModel(repository, notifications);
    await viewModel.load();

    await viewModel.checkPrices({'BTCUSDT': 99, 'ETHUSDT': 500});
    expect(notifications.shown, isEmpty);

    // A second price arrives before the first has been saved.
    await Future.wait([
      viewModel.checkPrices({'BTCUSDT': 101}),
      viewModel.checkPrices({'BTCUSDT': 102}),
    ]);
    expect(notifications.shown, hasLength(1));
    expect(repository.alerts.single.isActive, isFalse);
  });

  test('a shake needs a strong movement and counts once', () async {
    final start = DateTime(2026);
    AccelerometerEvent reading(double x, int ms) =>
        AccelerometerEvent(x, 0, 0, start.add(Duration(milliseconds: ms)));
    final detector = ShakeDetector(
      readings: () => Stream.fromIterable([
        reading(9.8, 0), // lying still
        reading(30, 100), // shake
        reading(35, 200), // the same shake
        reading(30, 5000), // a second shake
      ]),
    );
    expect(await detector.shakes.length, 2);
  });
}
