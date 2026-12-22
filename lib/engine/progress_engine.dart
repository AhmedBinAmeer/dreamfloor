/// The rules of XP, badges and the daily challenge. Pure Dart, so it is easy
/// to unit test.
library;

import '../models/lesson.dart';
import '../models/progress.dart';

/// What a new activity changed: the new progress and messages for the user.
typedef ProgressUpdate = ({Progress progress, List<String> messages});

class ProgressEngine {
  static const challengeXp = 50;
  static const xpPerCorrectAnswer = 10;

  static const _xp = {
    ActivityType.trade: 10,
    ActivityType.backtest: 15,
    ActivityType.replayTrade: 5,
    ActivityType.quiz: 0, // counted per new correct answer instead
  };

  static const challenges = {
    ActivityType.trade: 'Make a paper trade in The Dream',
    ActivityType.backtest: 'Run a backtest in Deeper Level',
    ActivityType.quiz: 'Pass a Totem quiz',
    ActivityType.replayTrade: 'Make a trade in Replay mode',
  };

  /// A different challenge each day, taking turns.
  ActivityType challengeFor(DateTime now) {
    // UTC dates have no summer time, so every day is exactly 24 hours.
    final day = DateTime.utc(now.year, now.month, now.day);
    final number = day.difference(DateTime.utc(2025)).inDays;
    return challenges.keys.elementAt(number % challenges.length);
  }

  /// At least two thirds of the answers must be right.
  bool passed(int score, int total) => score * 3 >= total * 2;

  /// A trade, or a backtest with its result.
  ProgressUpdate record(
    Progress progress,
    ActivityType type,
    DateTime now, {
    double totalReturn = 0, // percent
    double maxDrawdown = 0, // percent, as a positive number
  }) {
    final earned = <Achievement>{
      if (type == ActivityType.trade) Achievement.firstTrade,
      if (type == ActivityType.backtest && totalReturn > 0) ...[
        Achievement.profitableBacktest,
        if (maxDrawdown >= 10) Achievement.survivedDrawdown,
      ],
    };
    return _finish(
      progress,
      progress.copyWith(xp: progress.xp + _xp[type]!),
      earned,
      type,
      now,
    );
  }

  ProgressUpdate recordQuiz(
    Progress progress,
    String lesson,
    int score,
    DateTime now,
  ) {
    final total = Lesson.all
        .firstWhere((l) => l.title == lesson)
        .questions
        .length;
    final best = progress.quizScores[lesson] ?? 0;
    // Only beating your best earns XP, so a quiz cannot be repeated for it.
    final gained = score > best ? (score - best) * xpPerCorrectAnswer : 0;
    final scores = {
      ...progress.quizScores,
      lesson: score > best ? score : best,
    };
    final allPassed = Lesson.all.every(
      (l) => passed(scores[l.title] ?? 0, l.questions.length),
    );
    return _finish(
      progress,
      progress.copyWith(xp: progress.xp + gained, quizScores: scores),
      {if (allPassed) Achievement.scholar},
      passed(score, total) ? ActivityType.quiz : null,
      now,
    );
  }

  /// Adds the daily challenge and new badges on top of [next].
  ProgressUpdate _finish(
    Progress before,
    Progress next,
    Set<Achievement> earned,
    ActivityType? done,
    DateTime now,
  ) {
    final messages = <String>[];
    var result = next;
    if (done == challengeFor(now) && !before.challengeDoneOn(now)) {
      result = result.copyWith(
        xp: result.xp + challengeXp,
        streak: before.streakOn(now) + 1,
        lastChallengeDay: DateTime(now.year, now.month, now.day),
      );
      messages.add('Daily challenge done: +$challengeXp XP');
    }
    final fresh = {
      ...earned,
      if (result.streak >= 7) Achievement.weekStreak,
    }.difference(before.badges);
    if (fresh.isNotEmpty) {
      result = result.copyWith(badges: {...before.badges, ...fresh});
      messages.addAll([for (final b in fresh) 'Badge earned: ${b.title}']);
    }
    if (result.level > before.level) {
      messages.add('Level ${result.level} reached!');
    }
    return (progress: result, messages: messages);
  }
}
