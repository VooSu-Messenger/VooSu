class User {
  const User({
    required this.id,
    this.displayName,
    this.username,
    this.email,
  });

  final String id;
  final String? displayName;
  final String? username;
  final String? email;
}
