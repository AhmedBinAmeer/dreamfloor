import '../models/leaderboard_entry.dart';
import '../services/firebase_service.dart';

/// The leaderboard in Firestore.
class LeaderboardRepository {
  LeaderboardRepository(this._firebase);

  final FirebaseService _firebase;

  Future<SocialRecord> loadRecord(String uid) async =>
      SocialRecord.fromJson(await _firebase.loadSocial(uid) ?? {});

  Future<void> saveRecord(String uid, SocialRecord record) =>
      _firebase.saveSocial(uid, record.toJson());

  Future<String> loadUsername(String uid) async =>
      (await _firebase.loadProfile(uid))?['username'] as String? ?? '';

  Future<List<LeaderboardEntry>> loadWeek(String week) async => [
    for (final entry in (await _firebase.loadLeaderboard(week)).entries)
      LeaderboardEntry.fromJson(entry.key, entry.value),
  ];

  Future<void> publish(LeaderboardEntry entry, String week) =>
      _firebase.saveLeaderboardEntry(entry.uid, {
        'username': entry.username,
        'week': week,
        'returnPercent': entry.returnPercent,
      });

  Future<void> remove(String uid) => _firebase.deleteLeaderboardEntry(uid);
}
