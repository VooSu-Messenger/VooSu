import 'package:voosu/domain/entities/connection_status.dart';
import 'package:voosu/domain/entities/session.dart';
import 'package:voosu/domain/entities/user.dart';

abstract class AuthRepository {
  // Сессия (локально)
  Future<void> saveSession(Session session);

  Future<Session?> readSession();

  Future<void> clearSession();

  // Соединение (WebSocket)
  bool get isConnected;

  Stream<ConnectionStatus> get connectionStatus;

  Future<void> connect({String? authToken});

  Future<void> close();

  /// Холодный старт офлайн: фоновый retry WS по сохранённому token
  void resumeSessionInBackground();

  // Выход: закрыть соединение и сбросить локальные данные SDK
  Future<void> logout();

  // Учётные данные (сервер)
  Future<void> setAuthenticationEmailAddress(String email);

  Future<({User user, Session session})> verifyEmailCode(
    String email,
    String code,
  );

  Future<({User user, Session session})> checkAuthenticationToken(String token);
}
