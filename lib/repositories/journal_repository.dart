import '../models/journal_entry.dart';
import '../services/database_helper.dart';

/// The trade journal. Kept on this phone, like the trade history it belongs to.
class JournalRepository {
  JournalRepository(this._db);

  final DatabaseHelper _db;

  /// A Map, so the entry of one order is found by its id.
  Future<Map<int, JournalEntry>> load() async {
    return {for (final e in await _db.fetchJournal()) e.orderId: e};
  }

  Future<void> save(JournalEntry entry) => _db.saveJournalEntry(entry);

  Future<void> delete(int orderId) => _db.deleteJournalEntry(orderId);
}
