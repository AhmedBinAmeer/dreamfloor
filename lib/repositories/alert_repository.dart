import '../models/alert.dart';
import '../services/database_helper.dart';
import 'cloud_sync.dart';

/// Loads and saves price alerts: SQLite first, then the cloud copy.
class AlertRepository {
  AlertRepository(this._db, {this.cloud});

  final DatabaseHelper _db;
  final CloudSync? cloud; // null means keep alerts on this phone only

  Future<List<Alert>> load() => _db.fetchAlerts(); // newest first

  /// Returns the alert with the id SQLite gave it.
  Future<Alert> add(Alert alert) async {
    final saved = alert.withId(await _db.insertAlert(alert));
    await cloud?.alertSaved(saved);
    return saved;
  }

  Future<void> update(Alert alert) async {
    await _db.updateAlert(alert);
    await cloud?.alertSaved(alert);
  }

  Future<void> delete(Alert alert) async {
    await _db.deleteAlert(alert.id!);
    await cloud?.alertDeleted(alert);
  }
}
