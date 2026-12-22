import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../repositories/profile_repository.dart';
import '../services/avatar_picker.dart';
import '../services/firebase_service.dart';

/// Username and avatar of the signed-in user.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._repository, this._picker, this._uid);

  final ProfileRepository _repository;
  final AvatarPicker _picker;
  final String _uid;

  String _username = '';
  Uint8List? _avatar;
  bool _isBusy = false;
  bool _isClosed = false;

  String get username => _username;
  Uint8List? get avatar => _avatar;
  bool get isBusy => _isBusy;

  Future<void> load() async {
    UserProfile profile = const UserProfile();
    try {
      profile = await _repository.load(_uid);
    } on AccountException catch (e) {
      debugPrint('Profile not loaded: $e'); // offline: show the local avatar
    }
    _username = profile.username;
    _avatar = await _repository.loadAvatar(_uid, profile);
    _notify();
  }

  // These return null when they work, otherwise the message to show.

  Future<String?> saveUsername(String username) => _run(() async {
    await _repository.saveUsername(_uid, username);
    _username = username;
  });

  Future<String?> changeAvatar({required bool fromCamera}) => _run(() async {
    final bytes = await _picker.pick(fromCamera: fromCamera);
    if (bytes == null) return; // the user went back
    await _repository.saveAvatar(_uid, bytes);
    _avatar = bytes;
  });

  Future<void> deleteAvatarFile() => _repository.deleteAvatarFile(_uid);

  Future<String?> _run(Future<void> Function() task) async {
    _isBusy = true;
    _notify();
    String? problem;
    try {
      await task();
    } on AccountException catch (e) {
      problem = e.message;
    } catch (e) {
      debugPrint('Profile change failed: $e');
      problem = 'That did not work. Please try again.';
    }
    _isBusy = false;
    _notify();
    return problem;
  }

  // The screen may be closed while a task is still running.
  void _notify() {
    if (!_isClosed) notifyListeners();
  }

  @override
  void dispose() {
    _isClosed = true;
    super.dispose();
  }
}
