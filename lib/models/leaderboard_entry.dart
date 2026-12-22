/// One line of the weekly leaderboard. Only what others may see: a chosen
/// username and a percentage. Never an email address or a balance.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.uid,
    required this.username,
    required this.returnPercent,
  });

  final String uid; // to mark the user's own line
  final String username;
  final double returnPercent;

  factory LeaderboardEntry.fromJson(String uid, Map<String, dynamic> json) =>
      LeaderboardEntry(
        uid: uid,
        username: json['username'] as String? ?? '?',
        returnPercent: (json['returnPercent'] as num?)?.toDouble() ?? 0,
      );
}

/// The user's private leaderboard settings.
class SocialRecord {
  const SocialRecord({
    this.optedIn = false,
    this.week = '',
    this.startValue = 0,
  });

  final bool optedIn;
  final String week; // the week [startValue] belongs to
  final double startValue; // portfolio value when the week began

  factory SocialRecord.fromJson(Map<String, dynamic> json) => SocialRecord(
    optedIn: json['optedIn'] as bool? ?? false,
    week: json['week'] as String? ?? '',
    startValue: (json['startValue'] as num?)?.toDouble() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'optedIn': optedIn,
    'week': week,
    'startValue': startValue,
  };
}
