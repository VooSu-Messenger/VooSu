import 'package:voosu/domain/entities/session.dart';
import 'package:voosu/domain/entities/user.dart';
import 'package:voosu/domain/repositories/auth_repository.dart';

class VerifyEmailCode {
  VerifyEmailCode(this._auth);

  final AuthRepository _auth;

  Future<({User user, Session session})> call(String email, String code) {
    return _auth.verifyEmailCode(email.trim().toLowerCase(), code.trim());
  }
}
