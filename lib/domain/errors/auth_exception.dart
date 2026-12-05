class AuthException implements Exception {
  AuthException(this.message, {this.code, this.params});

  final String message;
  final int? code;
  final Map<String, dynamic>? params;

  @override
  String toString() => message;
}
