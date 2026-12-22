import '../models/progress.dart';
import '../services/database_helper.dart';
import 'cloud_sync.dart';

/// Loads and saves XP, badges, the streak and quiz scores.
class ProgressRepository {
  ProgressRepository(this._db, {this.cloud});

  final DatabaseHelper _db;
  final CloudSync? cloud; // null means keep it on this phone only

  Future<Progress> load() => _db.fetchProgress();

  Future<void> save(Progress progress) async {
    await _db.saveProgress(progress);
    await cloud?.progressSaved(progress);
  }
}
