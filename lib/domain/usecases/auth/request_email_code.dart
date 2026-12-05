import 'package:voosu/domain/repositories/auth_repository.dart';

class RequestEmailCode {
  RequestEmailCode(this._auth);

  final AuthRepository _auth;

  Future<void> call(String email) =>
      _auth.setAuthenticationEmailAddress(email.trim().toLowerCase());
}
