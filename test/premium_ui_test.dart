import 'package:dreamfloor/app/theme.dart';
import 'package:dreamfloor/models/leaderboard_entry.dart';
import 'package:dreamfloor/models/portfolio_summary.dart';
import 'package:dreamfloor/models/position.dart';
import 'package:dreamfloor/models/progress.dart';
import 'package:dreamfloor/viewmodels/progress_view_model.dart';
import 'package:dreamfloor/views/widgets/allocation_donut.dart';
import 'package:dreamfloor/views/widgets/badge_grid.dart';
import 'package:dreamfloor/views/widgets/celebration.dart';
import 'package:dreamfloor/views/widgets/empty_state.dart';
import 'package:dreamfloor/views/widgets/motion.dart';
import 'package:dreamfloor/views/widgets/podium.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_market_repository.dart';

/// A page with the app's theme, with animations on (or off with [still]).
Widget host(Widget child, {bool still = false}) => MaterialApp(
  theme: AppTheme.dark,
  builder: (context, page) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: still),
    child: page!,
  ),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('portfolio history', () {
    final btc = Position(symbol: 'BTCUSDT', quantity: 2, averagePrice: 100);
    final eth = Position(symbol: 'ETHUSDT', quantity: 1, averagePrice: 50);

    test('adds cash and each coin at every close', () {
      final history = PortfolioSummary.history(
        1000,
        [btc, eth],
        {
          'BTCUSDT': [100, 110, 120],
          // Longer: only its last three closes line up with BTC's.
          'ETHUSDT': [1, 40, 50, 60],
        },
      );
      expect(history, [1000 + 200 + 40, 1000 + 220 + 50, 1000 + 240 + 60]);
    });

    test('a coin without closes counts at its cost; none at all is empty', () {
      expect(
        PortfolioSummary.history(
          1000,
          [btc, eth],
          {
            'BTCUSDT': [100, 150],
          },
        ),
        [1000 + 200 + 50, 1000 + 300 + 50],
      );
      expect(PortfolioSummary.history(1000, [btc], {}), isEmpty);
      expect(PortfolioSummary.history(1000, [], {}), isEmpty);
    });
  });

  test('a new level counts as a level-up; loading saved XP does not', () async {
    final repository = FakeProgressRepository()
      ..saved = const Progress(xp: 250); // already level 3
    final viewModel = ProgressViewModel(
      repository,
      clock: () => DateTime(2026, 12, 23),
    );
    await viewModel.load();
    expect(viewModel.progress.level, 3);
    expect(viewModel.levelUps, 0);

    // 250 + 10 XP for each trade: the fifth one reaches 300, level 4.
    for (var i = 0; i < 4; i++) {
      await viewModel.record(ActivityType.trade);
    }
    expect(viewModel.levelUps, 0);
    await viewModel.record(ActivityType.trade);
    expect(viewModel.progress.level, greaterThanOrEqualTo(4));
    expect(viewModel.levelUps, 1);
  });

  testWidgets('a staggered row starts hidden and ends in place', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const StaggeredEntrance(index: 2, child: Text('Row'))),
    );
    Opacity opacity() => tester.widget(
      find.ancestor(of: find.text('Row'), matching: find.byType(Opacity)),
    );
    expect(opacity().opacity, 0); // still waiting for its turn
    await tester.pumpAndSettle();
    expect(opacity().opacity, 1);

    // With reduce motion the row is simply there.
    await tester.pumpWidget(
      host(const StaggeredEntrance(index: 2, child: Text('Row')), still: true),
    );
    expect(find.byType(Opacity), findsNothing);
  });

  testWidgets('pressing shrinks a little, releasing springs back', (
    tester,
  ) async {
    await tester.pumpWidget(host(const PressScale(child: Text('Card'))));
    double scale() =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Card')),
    );
    await tester.pump();
    expect(scale(), lessThan(1));
    await gesture.up();
    await tester.pump();
    expect(scale(), 1);
  });

  testWidgets('a shake moves sideways and comes back to rest', (tester) async {
    Widget shake(int count) =>
        host(Shake(count: count, child: const Text('Form')));
    await tester.pumpWidget(shake(0));
    final rest = tester.getCenter(find.text('Form')).dx;
    await tester.pumpWidget(shake(1)); // one failed attempt
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.getCenter(find.text('Form')).dx, isNot(rest));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('Form')).dx, rest);
  });

  testWidgets('the donut sweeps in and draws every slice', (tester) async {
    await tester.pumpWidget(
      host(
        const AllocationDonut(slices: [(60, Colors.amber), (40, Colors.blue)]),
      ),
    );
    DonutPainter painter() =>
        tester
                .widget<CustomPaint>(
                  find.descendant(
                    of: find.byType(AllocationDonut),
                    matching: find.byType(CustomPaint),
                  ),
                )
                .painter!
            as DonutPainter;
    expect(painter().sweep, 0);
    await tester.pumpAndSettle();
    expect(painter().sweep, 1);
  });

  testWidgets('the celebration plays once and removes itself', (tester) async {
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => celebrate(context),
            child: const Text('Fill'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Fill'));
    await tester.pump();
    expect(find.byType(Celebration), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump();
    expect(find.byType(Celebration), findsNothing);

    // Reduce motion: nothing is shown (the SnackBar says it instead).
    await tester.pumpWidget(
      host(
        still: true,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => celebrate(context),
            child: const Text('Fill'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Fill'));
    await tester.pump();
    expect(find.byType(Celebration), findsNothing);
  });

  testWidgets('the podium puts first in the middle and marks you', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const SizedBox(
          width: 360,
          child: Podium(
            ownUid: 'b',
            top: [
              LeaderboardEntry(uid: 'a', username: 'first', returnPercent: 9),
              LeaderboardEntry(uid: 'b', username: 'second', returnPercent: 5),
              LeaderboardEntry(uid: 'c', username: 'third', returnPercent: -1),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final first = tester.getCenter(find.text('first')).dx;
    final second = tester.getCenter(find.text('second (you)')).dx;
    final third = tester.getCenter(find.text('third')).dx;
    expect(second, lessThan(first));
    expect(first, lessThan(third));
    expect(tester.takeException(), isNull);
  });

  testWidgets('badges say whether they are earned', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      host(
        const SizedBox(
          width: 360,
          child: BadgeGrid(earned: {Achievement.firstTrade}),
        ),
      ),
    );
    expect(find.bySemanticsLabel('First trade. Earned'), findsOneWidget);
    expect(find.bySemanticsLabel('Scholar. Locked'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('empty states float, and keep still with reduce motion', (
    tester,
  ) async {
    const empty = EmptyState(icon: Icons.inbox, message: 'Nothing yet.');
    await tester.pumpWidget(host(empty));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpWidget(host(empty, still: true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
