class AuthException implements Exception {
  AuthException(this.message, {this.code});

  final String message;
  final int? code;

  @override
  String toString() => message;
}
