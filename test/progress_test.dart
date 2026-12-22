import 'package:dreamfloor/engine/progress_engine.dart';
import 'package:dreamfloor/models/lesson.dart';
import 'package:dreamfloor/models/progress.dart';
import 'package:dreamfloor/viewmodels/replay_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_market_repository.dart';

void main() {
  final engine = ProgressEngine();

  /// A day whose challenge is [type].
  DateTime dayFor(ActivityType type, [int after = 0]) {
    var day = DateTime(2026, 3, 1 + after);
    while (engine.challengeFor(day) != type) {
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return day;
  }

  test('the first trade gives XP and a badge only once', () {
    final day = dayFor(ActivityType.backtest); // so no challenge bonus
    final first = engine.record(const Progress(), ActivityType.trade, day);
    expect(first.progress.xp, 10);
    expect(first.messages, ['Badge earned: First trade']);

    final second = engine.record(first.progress, ActivityType.trade, day);
    expect(second.progress.xp, 20);
    expect(second.messages, isEmpty);
  });

  test('backtest badges need a profit, and the survivor a 10% fall', () {
    final day = dayFor(ActivityType.quiz);
    Set<Achievement> badges(double profit, double drawdown) => engine
        .record(
          const Progress(),
          ActivityType.backtest,
          day,
          totalReturn: profit,
          maxDrawdown: drawdown,
        )
        .progress
        .badges;

    expect(badges(-5, 30), isEmpty);
    expect(badges(5, 9), {Achievement.profitableBacktest});
    expect(badges(5, 10), {
      Achievement.profitableBacktest,
      Achievement.survivedDrawdown,
    });
  });

  test('the challenge counts once a day and builds a streak', () {
    var progress = const Progress();
    var day = DateTime(2026, 3, 1);
    for (var i = 0; i < 7; i++) {
      final type = engine.challengeFor(day);
      progress = type == ActivityType.quiz
          ? engine.recordQuiz(progress, Lesson.all.first.title, 3, day).progress
          : engine.record(progress, type, day).progress;
      expect(progress.streakOn(day), i + 1);
      // Doing it again the same day changes nothing about the streak.
      expect(engine.record(progress, type, day).progress.streak, i + 1);
      day = DateTime(day.year, day.month, day.day + 1);
    }
    expect(progress.badges, contains(Achievement.weekStreak));

    // Still alive the next day, broken after a whole day is missed.
    expect(progress.streakOn(day), 7);
    expect(progress.streakOn(day.add(const Duration(days: 1))), 0);
  });

  test('a quiz only pays for beating the best score', () {
    final day = dayFor(ActivityType.trade);
    final lesson = Lesson.all.first.title;
    var progress = engine.recordQuiz(const Progress(), lesson, 2, day).progress;
    expect(progress.xp, 20);
    progress = engine.recordQuiz(progress, lesson, 1, day).progress;
    expect(progress.xp, 20);
    expect(progress.quizScores[lesson], 2);
    progress = engine.recordQuiz(progress, lesson, 3, day).progress;
    expect(progress.xp, 30);
  });

  test('passing every quiz earns the Scholar badge', () {
    var progress = const Progress();
    for (final lesson in Lesson.all) {
      expect(progress.badges, isNot(contains(Achievement.scholar)));
      progress = engine
          .recordQuiz(progress, lesson.title, 2, DateTime(2026, 3, 1))
          .progress;
    }
    expect(progress.badges, contains(Achievement.scholar));
  });

  test('every quiz question has a valid answer', () {
    for (final lesson in Lesson.all) {
      expect(lesson.questions, hasLength(3), reason: lesson.title);
      for (final q in lesson.questions) {
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
      }
    }
  });

  test('progress survives JSON and levels up every 100 XP', () {
    final progress = Progress(
      xp: 250,
      badges: {Achievement.firstTrade},
      streak: 2,
      lastChallengeDay: DateTime(2026, 3, 9),
      quizScores: {'Drawdown': 3},
    );
    final copy = Progress.fromJson(progress.toJson());
    expect(copy.toJson(), progress.toJson());
    expect(copy.level, 3);
    expect(copy.xpIntoLevel, 50);
    expect(copy.challengeDoneOn(DateTime(2026, 3, 9, 23)), isTrue);
  });

  test('replay reveals candles one by one and trades its own wallet', () async {
    final replay = ReplayViewModel(FakeBacktestRepository());
    final date = DateTime(2025, 1, 10);
    await replay.start('BTCUSDT', '1h', date);

    // The fake history starts 50 candles before the date.
    expect(replay.shown, hasLength(50));
    expect(replay.shown.last.openTime.isBefore(date), isTrue);
    expect(replay.remaining, 250);

    final bought = replay.price;
    expect(replay.sell(1), isFalse); // nothing to sell yet
    expect(replay.buy(1), isTrue);
    expect(replay.balance, closeTo(0, 0.001));
    expect(replay.profit, closeTo(-9.99, 0.01)); // the 0.1% fee

    replay.step();
    expect(replay.shown, hasLength(51));
    expect(replay.price, greaterThan(bought));
    expect(replay.sell(1), isTrue);
    expect(replay.holding, 0);
    expect(replay.profit, greaterThan(0));

    replay.stop();
    expect(replay.hasStarted, isFalse);
    expect(replay.balance, ReplayViewModel.startBalance);
  });

  testWidgets('play moves at the chosen speed and stops at the end', (
    tester,
  ) async {
    final replay = ReplayViewModel(FakeBacktestRepository());
    await replay.start('BTCUSDT', '1h', DateTime(2025, 1, 10));
    replay.setSpeed(5);
    replay.play();
    await tester.pump(const Duration(seconds: 2));
    expect(replay.shown, hasLength(60));
    replay.pause();
    await tester.pump(const Duration(seconds: 2));
    expect(replay.shown, hasLength(60));

    replay.play();
    await tester.pump(const Duration(seconds: 60));
    expect(replay.isFinished, isTrue);
    expect(replay.isPlaying, isFalse);
  });
}
