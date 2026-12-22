import 'package:flutter/foundation.dart';

import '../models/journal_entry.dart';
import '../repositories/journal_repository.dart';

/// The notes and moods the user has added to trades.
class JournalViewModel extends ChangeNotifier {
  JournalViewModel(this._repository);

  final JournalRepository _repository;

  Map<int, JournalEntry> _entries = {};

  /// Null if this order has no note yet.
  JournalEntry? entry(int? orderId) => _entries[orderId];

  Future<void> load() async {
    _entries = await _repository.load();
    notifyListeners();
  }

  Future<void> save(JournalEntry entry) async {
    await _repository.save(entry);
    await load();
  }

  Future<void> delete(int orderId) async {
    await _repository.delete(orderId);
    await load();
  }
}
