import 'package:voosu/domain/entities/session.dart';
import 'package:voosu/domain/entities/user.dart';
import 'package:voosu/domain/repositories/auth_repository.dart';

class LoginToken {
  LoginToken(this._auth);

  final AuthRepository _auth;

  Future<({User user, Session session})?> call() async {
    final stored = await _auth.readSession();
    if (stored == null || stored.token.isEmpty) {
      return null;
    }
    
    return _auth.checkAuthenticationToken(stored.token);
  }
}
