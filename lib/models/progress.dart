/// Things the user can do that earn XP.
enum ActivityType { trade, backtest, replayTrade, quiz }

/// The badges that can be earned. (Flutter already has a widget called Badge.)
enum Achievement {
  firstTrade('First trade', 'Make your first paper trade.'),
  profitableBacktest('First profit', 'Run a backtest that makes money.'),
  survivedDrawdown(
    'Survivor',
    'Finish a backtest in profit after a 10% drawdown.',
  ),
  weekStreak('7-day streak', 'Do the daily challenge 7 days in a row.'),
  scholar('Scholar', 'Pass the quiz of every Totem lesson.');

  const Achievement(this.title, this.description);

  final String title;
  final String description;
}

/// XP, badges, the daily challenge streak and the best quiz scores.
class Progress {
  const Progress({
    this.xp = 0,
    this.badges = const {},
    this.streak = 0,
    this.lastChallengeDay,
    this.quizScores = const {},
  });

  static const xpPerLevel = 100;

  final int xp;
  final Set<Achievement> badges;
  final int streak; // days in a row, up to [lastChallengeDay]
  final DateTime? lastChallengeDay; // midnight of that day
  final Map<String, int> quizScores; // lesson title -> correct answers

  int get level => 1 + xp ~/ xpPerLevel;
  int get xpIntoLevel => xp % xpPerLevel;

  /// The streak is broken once a whole day has been missed.
  int streakOn(DateTime now) {
    final last = lastChallengeDay;
    if (last == null) return 0;
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    return last.isBefore(yesterday) ? 0 : streak;
  }

  bool challengeDoneOn(DateTime now) =>
      lastChallengeDay == DateTime(now.year, now.month, now.day);

  Progress copyWith({
    int? xp,
    Set<Achievement>? badges,
    int? streak,
    DateTime? lastChallengeDay,
    Map<String, int>? quizScores,
  }) {
    return Progress(
      xp: xp ?? this.xp,
      badges: badges ?? this.badges,
      streak: streak ?? this.streak,
      lastChallengeDay: lastChallengeDay ?? this.lastChallengeDay,
      quizScores: quizScores ?? this.quizScores,
    );
  }

  factory Progress.fromJson(Map<String, dynamic> json) {
    final day = json['lastChallengeDay'] as String?;
    final names = (json['badges'] as List?) ?? const [];
    final scores = (json['quizScores'] as Map?) ?? const {};
    return Progress(
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      // An unknown name (from a newer version) is skipped.
      badges: {
        for (final badge in Achievement.values)
          if (names.contains(badge.name)) badge,
      },
      streak: (json['streak'] as num?)?.toInt() ?? 0,
      lastChallengeDay: day == null ? null : DateTime.parse(day),
      quizScores: {
        for (final entry in scores.entries)
          entry.key as String: (entry.value as num).toInt(),
      },
    );
  }

  Map<String, dynamic> toJson() => {
    'xp': xp,
    'badges': [for (final badge in badges) badge.name],
    'streak': streak,
    // Only the date, so another time zone does not move it to another day.
    'lastChallengeDay': lastChallengeDay?.toIso8601String().substring(0, 10),
    'quizScores': quizScores,
  };
}
