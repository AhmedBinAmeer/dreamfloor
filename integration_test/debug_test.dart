/// One whole journey on a real device: log in, buy, check Reality Check.
///
/// The app is real; the account, prices and storage are the fakes of the widget
/// tests, so no real account is used and saved data is not touched.
///
///   flutter test integration_test --no-uninstall
///
/// Keep --no-uninstall: without it Flutter removes the app afterwards, and
/// with it everything saved on the device.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/fake_market_repository.dart';
import '../test/widget_test.dart' show Fakes, app, finishSplash;

/// A real device is not as quick as the test clock: the keyboard slides away
/// and screens slide in. So wait for a widget instead of expecting it at once.
Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsWidgets);
  await tester.pumpAndSettle();
}

/// Closes the keyboard and waits until it has gone, so that it covers nothing.
Future<void> closeKeyboard(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  for (var i = 0; i < 100 && tester.view.viewInsets.bottom > 0; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('log in, buy a coin and see it in Reality Check', (tester) async {
    // Endless animations (background, loader) would stall pumpAndSettle.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final fakes = Fakes();
    final account = FakeAccountRepository(signedIn: false);
    await tester.pumpWidget(app(null, null, null, null, account, fakes));
    await finishSplash(tester);

    // Log in.
    await tester.enterText(find.byKey(const Key('email')), 'ali@example.com');
    await tester.enterText(find.byKey(const Key('password')), 'secret1');
    await closeKeyboard(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigationBar), findsOneWidget);

    // Buy ETH for about 1,001 USDT at the fake price of 100.
    await tester.tap(find.text('ETH'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Buy'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '1001');
    await closeKeyboard(tester);
    await tester.ensureVisible(find.text('Review order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review order'));
    await waitFor(tester, find.text('Confirm'));
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final texts = [
      for (final e in find.byType(Text).evaluate())
        (e.widget as Text).data ?? (e.widget as Text).textSpan?.toPlainText(),
    ];
    // ignore: avoid_print
    print('DEBUG TEXTS: $texts');
    await waitFor(tester, find.text('Bought 10 ETH'));

    // Reality Check lists the trade.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('Reality Check'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Total portfolio value'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Trade history'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);
    expect(fakes.trading.filled.single.symbol, 'ETHUSDT');
  });
}
