/// The rules of the weekly leaderboard. Pure Dart.
library;

import '../models/leaderboard_entry.dart';

/// The Monday that starts the week of [now], e.g. "2026-12-21". UTC, so all
/// users change week at the same moment.
String weekOf(DateTime now) {
  final utc = now.toUtc();
  // weekday is 1 for Monday, so this steps back to Monday.
  final monday = DateTime.utc(utc.year, utc.month, utc.day - utc.weekday + 1);
  return monday.toIso8601String().substring(0, 10);
}

/// Percent gained or lost since [start].
double weeklyReturn(double start, double value) {
  if (start <= 0) return 0;
  final percent = (value - start) / start * 100;
  // Two decimals; adding 0.0 turns "minus zero" into zero.
  return double.parse(percent.toStringAsFixed(2)) + 0.0;
}

/// Best first; equal returns in alphabetical order.
List<LeaderboardEntry> ranked(List<LeaderboardEntry> entries) =>
    [...entries]..sort((a, b) {
      final byReturn = b.returnPercent.compareTo(a.returnPercent);
      return byReturn != 0 ? byReturn : a.username.compareTo(b.username);
    });
