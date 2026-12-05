import 'package:voosu/domain/entities/connection_status.dart';
import 'package:voosu/domain/repositories/auth_repository.dart';

class WatchConnection {
  WatchConnection(this._auth);

  final AuthRepository _auth;

  Stream<ConnectionStatus> call() => _auth.connectionStatus;
}
