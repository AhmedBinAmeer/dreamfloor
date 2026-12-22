import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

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
///   users/{uid}/progress/summary       XP, badges and quiz scores
///   users/{uid}/social/summary         leaderboard opt-in and week start
///   leaderboard/{uid}                  readable by all signed-in users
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
      await result.user!.sendEmailVerification();
      await result.user!.reload(); // so that the new name is included
      return _toAppUser(_auth.currentUser!);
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

  /// Null if the user closed the Google account chooser.
  Future<AppUser?> signInWithGoogle() async {
    final credential = await _googleCredential();
    if (credential == null) return null;
    return _guard(() async {
      final result = await _auth.signInWithCredential(credential);
      return _toAppUser(result.user!);
    });
  }

  Future<void>? _googleReady; // initialize() may only be called once

  /// Shows the account chooser. Google gives back an ID token, which Firebase
  /// accepts as proof of who this is. No time limit: the user is choosing.
  Future<OAuthCredential?> _googleCredential() async {
    try {
      await (_googleReady ??= GoogleSignIn.instance.initialize());
      final account = await GoogleSignIn.instance.authenticate();
      return GoogleAuthProvider.credential(
        idToken: account.authentication.idToken,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw AccountException(
        'Google sign-in failed. Check that this phone has a Google account.',
      );
    }
  }

  Future<void> signOut() async {
    if (!isReady) return;
    await _auth.signOut();
    // Also forget the Google account, so the chooser is shown next time.
    if (_googleReady != null) await GoogleSignIn.instance.signOut();
  }

  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  Future<void> sendVerification() =>
      _guard(() => _auth.currentUser!.sendEmailVerification());

  /// Asks Firebase again, e.g. after the verification link was clicked.
  Future<AppUser> reloadUser() {
    return _guard(() async {
      await _auth.currentUser!.reload();
      return _toAppUser(_auth.currentUser!);
    });
  }

  /// Firebase wants a fresh proof of identity before changing a password or
  /// deleting the account. A null [password] means "use Google". False if the
  /// user closed the Google chooser.
  Future<bool> reauthenticate(String? password) async {
    final AuthCredential? credential = password == null
        ? await _googleCredential()
        : EmailAuthProvider.credential(
            email: _auth.currentUser!.email!,
            password: password,
          );
    if (credential == null) return false;
    await _guard(
      () => _auth.currentUser!.reauthenticateWithCredential(credential),
    );
    return true;
  }

  Future<void> updatePassword(String password) =>
      _guard(() => _auth.currentUser!.updatePassword(password));

  Future<void> deleteUser() => _guard(() => _auth.currentUser!.delete());

  AppUser _toAppUser(User user) => AppUser(
    uid: user.uid,
    email: user.email ?? '',
    name: user.displayName ?? '',
    emailVerified: user.emailVerified,
    hasPassword: user.providerData.any((p) => p.providerId == 'password'),
    createdAt: user.metadata.creationTime,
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

  Future<Map<String, dynamic>?> loadProfile(String uid) =>
      _guard(() async => (await _user(uid).get()).data());

  Future<void> updateProfile(String uid, Map<String, dynamic> data) =>
      _guard(() => _user(uid).set(data, SetOptions(merge: true)));

  /// Firestore does not delete sub-collections with their parent document, so
  /// each one is emptied first.
  Future<void> deleteCloudData(String uid) {
    return _guard(() async {
      for (final name in [
        'portfolio',
        'strategies',
        'alerts',
        'progress',
        'social',
      ]) {
        final result = await _user(uid).collection(name).get(_fromServer);
        for (final doc in result.docs) {
          await doc.reference.delete();
        }
      }
      try {
        await _leaderboard.doc(uid).delete();
      } on FirebaseException catch (e) {
        // Without the leaderboard rules nothing could have been written.
        if (e.code != 'permission-denied') rethrow;
      }
      await _user(uid).delete();
    });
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

  /// XP, badges, streak and quiz scores. Null if never synced.
  Future<Map<String, dynamic>?> loadProgress(String uid) {
    return _guard(() async {
      final doc = await _user(uid)
          .collection('progress')
          .doc('summary')
          .get(_fromServer);
      return doc.data();
    });
  }

  Future<void> saveProgress(String uid, Map<String, dynamic> data) {
    return _user(uid).collection('progress').doc('summary').set(data);
  }

  // ---------- Leaderboard ----------

  CollectionReference<Map<String, dynamic>> get _leaderboard =>
      FirebaseFirestore.instance.collection('leaderboard');

  Future<Map<String, dynamic>?> loadSocial(String uid) => _guard(
    () async =>
        (await _user(uid).collection('social').doc('summary').get()).data(),
  );

  Future<void> saveSocial(String uid, Map<String, dynamic> data) =>
      _guard(() => _user(uid).collection('social').doc('summary').set(data));

  /// The lines of [week], by user id.
  Future<Map<String, Map<String, dynamic>>> loadLeaderboard(String week) {
    return _guard(() async {
      final result = await _leaderboard
          .where('week', isEqualTo: week)
          .limit(200)
          .get(_fromServer);
      return {for (final doc in result.docs) doc.id: doc.data()};
    });
  }

  Future<void> saveLeaderboardEntry(String uid, Map<String, dynamic> data) =>
      _guard(
        () => _leaderboard.doc(uid).set({
          ...data,
          'updatedAt': FieldValue.serverTimestamp(),
        }),
      );

  Future<void> deleteLeaderboardEntry(String uid) =>
      _guard(() => _leaderboard.doc(uid).delete());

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
