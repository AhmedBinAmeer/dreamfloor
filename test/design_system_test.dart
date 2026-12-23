import 'package:dreamfloor/app/theme.dart';
import 'package:dreamfloor/views/widgets/candle_loader.dart';
import 'package:dreamfloor/views/widgets/candle_refresh.dart';
import 'package:dreamfloor/views/widgets/dream_background.dart';
import 'package:dreamfloor/views/widgets/glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget host(Widget child, {bool still = false, ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? AppTheme.dark,
    builder: (context, page) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: still),
      child: page!,
    ),
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  test('the loader wave moves from left to right', () {
    // Candle i is brightest at 240 + 90i ms of the 1200 ms loop.
    for (var i = 0; i < 9; i++) {
      final peak = (240 + 90 * i) / 1200;
      expect(candlePulse(i, peak), closeTo(1, 0.001), reason: 'candle $i');
    }
    // At the start only nothing is lit; at 240 ms the first leads the second.
    expect(candlePulse(1, 0), 0);
    expect(candlePulse(0, 0.2), greaterThan(candlePulse(1, 0.2)));
    expect(candlePulse(8, 1), closeTo(0, 0.001));
  });

  testWidgets('the loader has three sizes and says "Loading"', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      host(
        const Column(
          children: [
            CandleLoader.badge(),
            CandleLoader.medium(),
            CandleLoader.large(),
          ],
        ),
      ),
    );
    expect(find.bySemanticsLabel('Loading'), findsNWidgets(3));
    final sizes = [
      for (final e in find.byType(CandleLoader).evaluate())
        (e.renderObject as RenderBox).size.width,
    ];
    expect(sizes, [22, 48, 120]);
    expect(tester.hasRunningAnimations, isTrue);
    semantics.dispose();
  });

  testWidgets('reduce motion stops the loader and the background', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const DreamBackground(child: CandleLoader.large()), still: true),
    );
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(
      host(const DreamBackground(child: CandleLoader.large())),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('glass widgets work in both themes with very large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final widgets = <Widget>[
      // An app bar is normally given its height by the Scaffold.
      const SizedBox(
        height: kToolbarHeight,
        child: GlassAppBar(title: Text('Bar')),
      ),
      const GlassCard(child: Text('Card')),
      const GlassSheet(child: Text('Sheet')),
      GlassDialog(
        title: 'A dialog with a fairly long title',
        content: Text('Body text. ' * 20),
        actions: [
          TextButton(onPressed: () {}, child: const Text('Cancel')),
          FilledButton(onPressed: () {}, child: const Text('Save')),
        ],
      ),
    ];
    for (final theme in [AppTheme.dark, AppTheme.light]) {
      for (final widget in widgets) {
        await tester.pumpWidget(host(widget, theme: theme, still: true));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$widget');
        expect(find.byType(BackdropFilter), findsOneWidget);
      }
    }
  });

  testWidgets('pulling down shows the loader while refreshing', (tester) async {
    var refreshed = 0;
    await tester.pumpWidget(
      host(
        still: true,
        CandleRefresh(
          onRefresh: () async {
            refreshed++;
            await Future<void>.delayed(const Duration(seconds: 1));
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: const [Text('Row')],
          ),
        ),
      ),
    );
    expect(find.byType(CandleLoader), findsNothing);
    await tester.fling(find.text('Row'), const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(refreshed, 1);
    expect(find.byType(CandleLoader), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(CandleLoader), findsNothing);
  });
}
