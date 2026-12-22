import 'package:dreamfloor/engine/leaderboard_engine.dart';
import 'package:dreamfloor/engine/strategy_code.dart';
import 'package:dreamfloor/models/leaderboard_entry.dart';
import 'package:dreamfloor/models/strategy_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 23, 10); // a Wednesday

  group('leaderboard rules', () {
    test('a week is named after its Monday', () {
      expect(weekOf(now), '2026-12-21');
      expect(weekOf(DateTime.utc(2026, 12, 21)), '2026-12-21');
      expect(weekOf(DateTime.utc(2026, 12, 27, 23, 59)), '2026-12-21');
      expect(weekOf(DateTime.utc(2027, 1, 1)), '2026-12-28');
    });

    test('return is counted from the start of the week', () {
      expect(weeklyReturn(100000, 101500), 1.5);
      expect(weeklyReturn(100000, 99000), -1);
      expect(weeklyReturn(100000, 99999.999).isNegative, isFalse);
      expect(weeklyReturn(0, 500), 0);
    });

    test('the best return comes first', () {
      LeaderboardEntry entry(String name, double percent) =>
          LeaderboardEntry(uid: name, username: name, returnPercent: percent);
      final list = ranked([entry('c', 1), entry('b', 3), entry('a', 1)]);
      expect(list.map((e) => e.username), ['b', 'a', 'c']);
    });
  });

  group('QR codes', () {
    final sma = StrategyConfig(
      name: 'Fast cross',
      type: 'smaCrossover',
      params: {'fast': 5, 'slow': 20},
      createdAt: now,
    );

    test('a strategy survives the trip through a code', () {
      final copy = decodeStrategy(encodeStrategy(sma), now);
      expect(copy.id, isNull);
      expect(copy.name, 'Fast cross');
      expect(copy.type, 'smaCrossover');
      expect(copy.params, {'fast': 5, 'slow': 20});
    });

    test('anything else is refused', () {
      final good = encodeStrategy(sma);
      final bad = [
        'https://example.com',
        '42',
        '{"app":"other"}',
        good.replaceFirst('"v":1', '"v":2'),
        good.replaceFirst('smaCrossover', 'magic'),
        good.replaceFirst('"fast":5', '"fast":1000000'),
        good.replaceFirst('"fast":5', '"fast":2.5'),
        good.replaceFirst('"fast":5', '"fast":"5"'),
        good.replaceFirst('"fast":5,', ''),
        good.replaceFirst('"fast":5', '"fast":30'), // not below slow
        good.replaceFirst('Fast cross', ' '),
        good.replaceFirst('Fast cross', 'x' * 41),
        good.replaceFirst('Fast cross', 'x' * 2000),
      ];
      for (final code in bad) {
        expect(
          () => decodeStrategy(code, now),
          throwsFormatException,
          reason: code,
        );
      }
    });

    test('a taken name gets a number, so nothing is overwritten', () {
      expect(freeName('A', ['B']), 'A');
      expect(freeName('A', ['A', 'A (2)']), 'A (3)');
    });
  });
}
