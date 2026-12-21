/// The signed-in person, without any Firebase types.
class AppUser {
  const AppUser({required this.uid, required this.email, this.name = ''});

  final String uid; // Firebase's unique id for the account
  final String email;
  final String name;
}
