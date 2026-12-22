import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/alert.dart';
import '../models/app_user.dart';
import '../models/portfolio_snapshot.dart';
import '../models/progress.dart';
import '../models/strategy_config.dart';
import '../services/database_helper.dart';
import '../services/firebase_service.dart';
import 'cloud_sync.dart';

/// The user's account and the cloud copy of their data.
///
/// SQLite stays the source of truth on this phone. The cloud copy is read when
/// someone logs in, and written after each change.
class AccountRepository implements CloudSync {
  AccountRepository(this._firebase, this._db);

  final FirebaseService _firebase;
  final DatabaseHelper _db;

  AppUser? get currentUser => _firebase.currentUser;

  Future<AppUser> register(String name, String email, String password) =>
      _firebase.register(name, email, password);

  Future<AppUser> signIn(String email, String password) =>
      _firebase.signIn(email, password);

  Future<AppUser?> signInWithGoogle() => _firebase.signInWithGoogle();

  Future<void> signOut() => _firebase.signOut();

  Future<void> sendPasswordReset(String email) =>
      _firebase.sendPasswordReset(email);

  Future<void> sendVerification() => _firebase.sendVerification();

  Future<AppUser> reloadUser() => _firebase.reloadUser();

  Future<void> changePassword(String current, String next) async {
    await _firebase.reauthenticate(current);
    await _firebase.updatePassword(next);
  }

  /// Deletes the cloud data, the login and then the data on this phone.
  /// False if the user backed out of the Google chooser.
  Future<bool> deleteAccount(String? password) async {
    final uid = currentUser!.uid;
    // Asked first, so a wrong password stops before anything is deleted.
    if (!await _firebase.reauthenticate(password)) return false;
    await _firebase.deleteCloudData(uid);
    await _firebase.deleteUser();
    await _db.clearUserData();
    await _firebase.signOut();
    return true;
  }

  /// True if the data on this phone already belongs to [user].
  Future<bool> isRestored(AppUser user) async =>
      await _db.fetchOwner() == user.uid;

  /// Makes the phone's data match the account that just logged in.
  Future<void> restore(AppUser user) async {
    // Read the cloud first: if this fails, nothing on the phone has changed.
    final portfolio = await _firebase.loadPortfolio(user.uid);
    final strategies = await _firebase.loadStrategies(user.uid);
    final alerts = await _firebase.loadAlerts(user.uid);
    final progress = await _firebase.loadProgress(user.uid);

    // Never show one person's trades to another.
    final owner = await _db.fetchOwner();
    if (owner != null && owner != user.uid) await _db.clearUserData();

    if (portfolio != null) {
      // Synced before (maybe on another phone), so the cloud copy wins.
      final saved = PortfolioSnapshot.fromJson(portfolio);
      await _db.replacePortfolio(saved.wallet, saved.positions);
      await _db.replaceStrategies([
        for (final s in strategies) StrategyConfig.fromJson(s),
      ]);
      await _db.replaceAlerts([for (final a in alerts) Alert.fromJson(a)]);
      await _db.saveOwner(user.uid);
      // An account from an older version has no progress in the cloud yet.
      if (progress != null) {
        await _db.saveProgress(Progress.fromJson(progress));
      } else {
        await progressSaved(await _db.fetchProgress());
      }
    } else {
      // A new account keeps what is on the phone and uploads it.
      await _db.saveOwner(user.uid);
      await portfolioChanged();
      for (final s in await _db.fetchStrategies()) {
        await strategySaved(s);
      }
      for (final a in await _db.fetchAlerts()) {
        await alertSaved(a);
      }
      await progressSaved(await _db.fetchProgress());
    }
    _upload(() => _firebase.saveProfile(user));
  }

  // ---------- Uploads after a change ----------

  /// Called at start up, to finish uploads left over from being offline.
  void resumeUploads() => _upload(_firebase.sendPendingWrites);

  @override
  Future<void> portfolioChanged() async {
    final uid = await _syncingUid();
    if (uid == null) return;
    final snapshot = PortfolioSnapshot(
      wallet: (await _db.fetchWallet())!,
      positions: await _db.fetchPositions(),
    );
    _upload(() => _firebase.savePortfolio(uid, snapshot.toJson()));
  }

  @override
  Future<void> strategySaved(StrategyConfig strategy) async {
    final uid = await _syncingUid();
    if (uid == null) return;
    // The local row number differs between phones, so it is not uploaded.
    final data = strategy.toJson()..remove('id');
    _upload(() => _firebase.saveStrategy(uid, _docId(strategy), data));
  }

  @override
  Future<void> strategyDeleted(StrategyConfig strategy) async {
    final uid = await _syncingUid();
    if (uid == null) return;
    _upload(() => _firebase.deleteStrategy(uid, _docId(strategy)));
  }

  @override
  Future<void> alertSaved(Alert alert) async {
    final uid = await _syncingUid();
    if (uid == null) return;
    final data = alert.toJson()..remove('id');
    _upload(() => _firebase.saveAlert(uid, _alertId(alert), data));
  }

  @override
  Future<void> alertDeleted(Alert alert) async {
    final uid = await _syncingUid();
    if (uid == null) return;
    _upload(() => _firebase.deleteAlert(uid, _alertId(alert)));
  }

  @override
  Future<void> progressSaved(Progress progress) async {
    final uid = await _syncingUid();
    if (uid == null) return;
    _upload(() => _firebase.saveProgress(uid, progress.toJson()));
  }

  String _alertId(Alert a) => '${a.createdAt.millisecondsSinceEpoch}';

  // The creation time is the same on every phone, so it names the document.
  String _docId(StrategyConfig s) => '${s.createdAt.millisecondsSinceEpoch}';

  /// Null if nobody is signed in, or the local data is someone else's.
  Future<String?> _syncingUid() async {
    final uid = currentUser?.uid;
    if (uid == null || await _db.fetchOwner() != uid) return null;
    return uid;
  }

  /// Starts an upload without waiting for it: offline, Firestore keeps the
  /// write and only finishes when the internet is back.
  void _upload(Future<void> Function() write) {
    unawaited(
      write().catchError((Object e) => debugPrint('Cloud sync failed: $e')),
    );
  }
}
