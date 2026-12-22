import 'package:flutter/foundation.dart';

import '../engine/leaderboard_engine.dart';
import '../models/leaderboard_entry.dart';
import '../models/portfolio_summary.dart';
import '../models/user_profile.dart';
import '../repositories/leaderboard_repository.dart';
import '../services/firebase_service.dart';
import 'auth_view_model.dart';
import 'live_price_view_model.dart';
import 'trading_view_model.dart';

/// Joining the leaderboard, keeping the user's line current and reading it.
class LeaderboardViewModel extends ChangeNotifier {
  LeaderboardViewModel(
    this._repository,
    this._auth,
    this._trading,
    this._live, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _auth.addListener(_onAuth);
    _trading.addListener(_onChange);
    _live.addListener(_onChange);
    _onAuth();
  }

  // Prices move all the time; the leaderboard does not need every move.
  static const _pause = Duration(minutes: 5);

  final LeaderboardRepository _repository;
  final AuthViewModel _auth;
  final TradingViewModel _trading;
  final LivePriceViewModel _live;
  final DateTime Function() _clock;

  String? _uid; // whose [_record] this is
  SocialRecord? _record; // null until loaded
  List<LeaderboardEntry> _entries = [];
  DateTime? _publishedAt;
  bool _isBusy = false;
  bool _isPublishing = false;

  /// True while the data is being changed on purpose (reset, deletion), so
  /// that nothing half-done is published.
  bool isSuspended = false;
  bool _isClosed = false;
  String? _error;

  bool get isJoined => _record?.optedIn ?? false;
  bool get isBusy => _isBusy;
  String? get error => _error;
  String? get uid => _uid;
  List<LeaderboardEntry> get entries => _entries;

  void _onAuth() {
    final uid = _auth.isSignedIn ? _auth.user?.uid : null;
    if (uid == _uid) return;
    // Another account: forget everything about the last one.
    _uid = uid;
    _record = null;
    _entries = [];
    _publishedAt = null;
    _error = null;
    _notify();
    if (uid != null) _loadRecord(uid);
  }

  Future<void> _loadRecord(String uid) async {
    try {
      final record = await _repository.loadRecord(uid);
      if (uid != _uid) return; // logged out while loading
      _record = record;
      _notify();
      await _publishIfDue();
    } on AccountException catch (e) {
      debugPrint('Leaderboard settings not loaded: $e'); // offline
    }
  }

  void _onChange() => _publishIfDue();

  /// The portfolio at current prices, or null while one is still missing.
  PortfolioSummary? _summary() {
    if (!_trading.isLoaded) return null;
    final prices = <String, double>{};
    for (final position in _trading.positions) {
      final ticker = _live.latest(position.symbol);
      if (ticker == null) return null;
      prices[position.symbol] = ticker.price;
    }
    return PortfolioSummary(_trading.wallet, _trading.positions, prices);
  }

  Future<void> _publishIfDue() async {
    final last = _publishedAt;
    if (!isJoined || _isPublishing || isSuspended) return;
    if (last != null && _clock().difference(last) < _pause) return;
    _isPublishing = true;
    try {
      await _publish();
    } on AccountException catch (e) {
      debugPrint('Leaderboard not updated: $e');
    }
    _isPublishing = false;
  }

  /// Writes the user's line, starting a new week first if one has begun.
  Future<void> _publish() async {
    final uid = _uid;
    final summary = _summary();
    if (uid == null || summary == null) return;
    final username = await _repository.loadUsername(uid);
    if (!UserProfile.usernameFormat.hasMatch(username)) {
      throw AccountException('Choose a username in Profile first.');
    }
    var record = _record!;
    final week = weekOf(_clock());
    if (record.week != week) {
      record = SocialRecord(
        optedIn: true,
        week: week,
        startValue: summary.total,
      );
      await _repository.saveRecord(uid, record);
      _record = record;
    }
    await _repository.publish(
      LeaderboardEntry(
        uid: uid,
        username: username,
        returnPercent: weeklyReturn(record.startValue, summary.total),
      ),
      week,
    );
    _publishedAt = _clock();
  }

  Future<void> join() => _busy(() async {
    final uid = _uid!;
    if (_summary() == null) {
      throw AccountException('Still loading prices. Try again in a moment.');
    }
    final before = _record ?? await _repository.loadRecord(uid);
    _record = SocialRecord(
      optedIn: true,
      week: before.week,
      startValue: before.startValue,
    );
    try {
      await _publish();
      // Saved even if the week had not changed.
      await _repository.saveRecord(uid, _record!);
    } on AccountException {
      _record = before; // joining failed, so do not show it as joined
      rethrow;
    }
    await _read();
  });

  Future<void> leave() => _busy(() async {
    final uid = _uid!;
    await _repository.remove(uid);
    // The week's starting value is kept: otherwise leaving and joining again
    // would wipe out a bad week.
    final record = SocialRecord(
      week: _record?.week ?? '',
      startValue: _record?.startValue ?? 0,
    );
    _record = record;
    await _repository.saveRecord(uid, record);
    _entries = _entries.where((e) => e.uid != uid).toList();
  });

  Future<void> refresh() => _busy(() async {
    final uid = _uid!;
    _record ??= await _repository.loadRecord(uid);
    if (isJoined) await _publish();
    await _read();
  });

  /// Runs a wallet [reset] and then counts again from the new balance, or the
  /// reset itself would look like a gain.
  Future<void> restartWeek(Future<void> Function() reset) async {
    isSuspended = true;
    try {
      await reset();
    } finally {
      isSuspended = false;
    }
    final uid = _uid;
    // Also after leaving, so that joining again does not use the old value.
    if (uid == null || _record == null) return;
    _record = SocialRecord(optedIn: isJoined);
    _publishedAt = null;
    try {
      await _repository.saveRecord(uid, _record!);
      await _publishIfDue();
    } on AccountException catch (e) {
      debugPrint('Leaderboard week not restarted: $e');
    }
  }

  Future<void> _read() async =>
      _entries = ranked(await _repository.loadWeek(weekOf(_clock())));

  Future<void> _busy(Future<void> Function() task) async {
    if (_isBusy || _uid == null) return;
    _isBusy = true;
    _error = null;
    _notify();
    try {
      await task();
    } on AccountException catch (e) {
      _error = e.message;
    }
    _isBusy = false;
    _notify();
  }

  void _notify() {
    if (!_isClosed) notifyListeners();
  }

  @override
  void dispose() {
    _isClosed = true;
    _auth.removeListener(_onAuth);
    _trading.removeListener(_onChange);
    _live.removeListener(_onChange);
    super.dispose();
  }
}
