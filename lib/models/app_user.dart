/// The signed-in person, without any Firebase types.
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    this.name = '',
    this.emailVerified = true,
    this.hasPassword = true,
    this.createdAt,
  });

  final String uid; // Firebase's unique id for the account
  final String email;
  final String name;
  final bool emailVerified; // Google accounts are always verified
  final bool hasPassword; // false if they only ever used Google
  final DateTime? createdAt; // "member since"
}
