import 'package:voosu/domain/repositories/auth_repository.dart';

class HasSession {
  HasSession(this._auth);

  final AuthRepository _auth;

  Future<bool> call() async {
    final s = await _auth.readSession();
    return s != null && s.token.isNotEmpty;
  }
}
