import 'package:voosu/domain/repositories/auth_repository.dart';

class Logout {
  Logout(this._auth);

  final AuthRepository _auth;

  Future<void> call() async {
    await _auth.clearSession();
    await _auth.close();
  }
}
