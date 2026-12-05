import 'package:voosu/domain/repositories/auth_repository.dart';

class Disconnect {
  Disconnect(this._auth);

  final AuthRepository _auth;

  Future<void> call() => _auth.close();
}
