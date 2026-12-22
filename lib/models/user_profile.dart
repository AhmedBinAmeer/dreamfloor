/// The parts of the profile the user chooses, as stored in Firestore.
class UserProfile {
  const UserProfile({this.username = '', this.avatar = ''});

  final String username;
  final String avatar; // small JPEG as base64 text, empty if there is none

  static final usernameFormat = RegExp(r'^[A-Za-z0-9_]{3,20}$');

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    username: json['username'] as String? ?? '',
    avatar: json['avatar'] as String? ?? '',
  );
}
