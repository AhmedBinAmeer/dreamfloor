import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

/// A sign-in or sync problem, with a message that can be shown to the user.
class AccountException implements Exception {
  AccountException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The only class that talks to Firebase Authentication and Cloud Firestore.
///
/// Firestore layout (each user can only reach their own part):
///   users/{uid}                        profile
///   users/{uid}/portfolio/summary      balance and positions
///   users/{uid}/strategies/{createdAt} one document per saved strategy
///   users/{uid}/alerts/{createdAt}     one document per price alert
class FirebaseService {
  FirebaseService({required this.isReady});

  /// False if Firebase could not start, e.g. it is not configured yet.
  final bool isReady;

  // Getters, so Firebase is only touched after it has been initialised.
  FirebaseAuth get _auth => FirebaseAuth.instance;

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  // ---------- Authentication ----------

  /// Firebase remembers the session, so this is set again after a restart.
  AppUser? get currentUser {
    if (!isReady) return null;
    final user = _auth.currentUser;
    return user == null ? null : _toAppUser(user);
  }

  Future<AppUser> register(String name, String email, String password) {
    return _guard(() async {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await result.user!.updateDisplayName(name);
      return AppUser(uid: result.user!.uid, email: email, name: name);
    });
  }

  Future<AppUser> signIn(String email, String password) {
    return _guard(() async {
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _toAppUser(result.user!);
    });
  }

  Future<void> signOut() async {
    if (isReady) await _auth.signOut();
  }

  AppUser _toAppUser(User user) => AppUser(
    uid: user.uid,
    email: user.email ?? '',
    name: user.displayName ?? '',
  );

  // ---------- Firestore CRUD ----------

  // Source.server: when reading at login we want the real cloud copy, not an
  // empty offline cache that would look like "this account has no data".
  static const _fromServer = GetOptions(source: Source.server);
  static const _timeout = Duration(seconds: 15);

  Future<void> saveProfile(AppUser user) {
    // merge: true updates these fields and keeps any others.
    return _user(user.uid).set({
      'name': user.name,
      'email': user.email,
      'lastLogin': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Null if this account has never been synced.
  Future<Map<String, dynamic>?> loadPortfolio(String uid) {
    return _guard(() async {
      final doc = await _user(uid)
          .collection('portfolio')
          .doc('summary')
          .get(_fromServer);
      return doc.data();
    });
  }

  Future<void> savePortfolio(String uid, Map<String, dynamic> data) {
    return _user(uid).collection('portfolio').doc('summary').set(data);
  }

  Future<List<Map<String, dynamic>>> loadStrategies(String uid) {
    return _guard(() async {
      final result = await _user(uid).collection('strategies').get(_fromServer);
      return [for (final doc in result.docs) doc.data()];
    });
  }

  /// Creates the document, or overwrites it if the id already exists.
  Future<void> saveStrategy(String uid, String id, Map<String, dynamic> data) {
    return _user(uid).collection('strategies').doc(id).set(data);
  }

  Future<void> deleteStrategy(String uid, String id) {
    return _user(uid).collection('strategies').doc(id).delete();
  }

  Future<List<Map<String, dynamic>>> loadAlerts(String uid) {
    return _guard(() async {
      final result = await _user(uid).collection('alerts').get(_fromServer);
      return [for (final doc in result.docs) doc.data()];
    });
  }

  Future<void> saveAlert(String uid, String id, Map<String, dynamic> data) {
    return _user(uid).collection('alerts').doc(id).set(data);
  }

  Future<void> deleteAlert(String uid, String id) {
    return _user(uid).collection('alerts').doc(id).delete();
  }

  /// Uploads writes that were still waiting when the app was last closed.
  /// Firestore keeps them on the phone, but only sends them once it is in use.
  Future<void> sendPendingWrites() async {
    if (isReady) await FirebaseFirestore.instance.waitForPendingWrites();
  }

  // ---------- Errors ----------

  /// Runs a Firebase call and turns its errors into readable messages.
  Future<T> _guard<T>(Future<T> Function() task) async {
    if (!isReady) {
      throw AccountException(
        'Firebase is not set up yet. See docs/FIREBASE_SETUP.md.',
      );
    }
    try {
      return await task().timeout(_timeout);
    } on FirebaseException catch (e) {
      // FirebaseAuthException is a kind of FirebaseException.
      throw AccountException(_message(e));
    } on Exception {
      throw AccountException('Could not reach the server. Try again.');
    }
  }

  String _message(FirebaseException e) {
    return switch (e.code) {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => 'Wrong email or password.',
      'email-already-in-use' => 'That email already has an account.',
      'invalid-email' => 'That email address is not valid.',
      'weak-password' => 'Choose a stronger password.',
      'too-many-requests' => 'Too many attempts. Wait a little and try again.',
      'network-request-failed' ||
      'unavailable' => 'No connection. Check the internet and try again.',
      'permission-denied' => 'The cloud database refused access.',
      _ => e.message ?? 'Something went wrong (${e.code}).',
    };
  }
}
