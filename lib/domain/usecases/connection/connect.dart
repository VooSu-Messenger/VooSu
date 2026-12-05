import 'package:voosu/domain/repositories/auth_repository.dart';

class Connect {
  Connect(this._auth);

  final AuthRepository _auth;

  Future<void> call() => _auth.connect();
}
