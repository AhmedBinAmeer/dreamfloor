import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/user_profile.dart';
import '../services/firebase_service.dart';

/// Username and avatar. The avatar is a file on the phone, plus a base64 copy
/// in the Firestore profile so that another phone can show it too.
class ProfileRepository {
  ProfileRepository(
    this._firebase, {
    this.folder = getApplicationDocumentsDirectory,
  });

  /// Firestore keeps the text inside the profile document.
  static const maxAvatarLength = 100 * 1024;

  final FirebaseService _firebase;
  final Future<Directory> Function() folder; // replaced by tests

  Future<File> _file(String uid) async =>
      File('${(await folder()).path}/avatar_$uid.jpg');

  Future<UserProfile> load(String uid) async =>
      UserProfile.fromJson(await _firebase.loadProfile(uid) ?? {});

  /// The picture saved on this phone, or else a copy of the cloud one.
  Future<Uint8List?> loadAvatar(String uid, UserProfile profile) async {
    final file = await _file(uid);
    // The cloud copy is newer if it was changed on another phone.
    if (profile.avatar.isNotEmpty) {
      final bytes = base64Decode(profile.avatar);
      await file.writeAsBytes(bytes);
      return bytes;
    }
    return await file.exists() ? file.readAsBytes() : null;
  }

  Future<void> saveUsername(String uid, String username) =>
      _firebase.updateProfile(uid, {'username': username});

  Future<void> saveAvatar(String uid, Uint8List bytes) async {
    final text = base64Encode(bytes);
    if (text.length > maxAvatarLength) {
      throw AccountException('That picture is too large. Choose another.');
    }
    // Cloud first: if it fails, the phone and the cloud still match.
    await _firebase.updateProfile(uid, {'avatar': text});
    await (await _file(uid)).writeAsBytes(bytes);
  }

  Future<void> deleteAvatarFile(String uid) async {
    final file = await _file(uid);
    if (await file.exists()) await file.delete();
  }
}
