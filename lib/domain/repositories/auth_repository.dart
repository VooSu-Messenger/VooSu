import 'package:voosu/domain/entities/connection_status.dart';
import 'package:voosu/domain/entities/session.dart';
import 'package:voosu/domain/entities/user.dart';

abstract class AuthRepository {
  Future<void> saveSession(Session session);

  Future<Session?> readSession();

  Future<void> clearSession();

  bool get isConnected;

  Stream<ConnectionStatus> get connectionStatus;

  Future<void> connect({String? authToken});

  Future<void> close();

  void resumeSessionInBackground();

  Future<void> logout();

  Future<void> setAuthenticationEmailAddress(String email);

  Future<({User user, Session session})> verifyEmailCode(
    String email,
    String code,
  );

  Future<({User user, Session session})> checkAuthenticationToken(String token);

  Future<void> requestEmailChange(String newEmail);

  Future<String> confirmEmailChange(String newEmail, String code);
}
