class Session {
  const Session({required this.token, this.userId, this.email});

  final String token;
  final String? userId;
  final String? email;

  bool get isEmpty => token.isEmpty;
}
