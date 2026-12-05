import 'package:voosu/data/data_sources/local/secure_token_storage.dart';
import 'package:voosu/data/data_sources/sdk/voosu_sdk_gateway.dart';
import 'package:voosu/domain/entities/connection_status.dart';
import 'package:voosu/domain/entities/session.dart';
import 'package:voosu/domain/entities/user.dart';
import 'package:voosu/domain/errors/auth_exception.dart';
import 'package:voosu/domain/repositories/auth_repository.dart';
import 'package:voosu_sdk/voosu_sdk.dart' as sdk;

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._tokens, this._sdkFactory);

  final SecureTokenStorage _tokens;
  final VooSuSdkGateway Function() _sdkFactory;

  VooSuSdkGateway get _sdk => _sdkFactory();

  @override
  Future<void> saveSession(Session session) => _tokens.save(session);

  @override
  Future<Session?> readSession() => _tokens.read();

  @override
  Future<void> clearSession() => _tokens.clear();

  @override
  bool get isConnected => _sdk.isConnected;

  @override
  Stream<ConnectionStatus> get connectionStatus => _sdk.status;

  @override
  Future<void> connect({String? authToken}) => _sdk.connect(authToken: authToken);

  @override
  Future<void> close() => _sdk.close();

  Future<void> _ensureConnected({String? authToken}) async {
    if (!_sdk.isConnected) {
      await _sdk.connect(authToken: authToken);
    }
  }

  Future<({User user, Session session})> _fromCtrl(
    sdk.CtrlMessage ctrl,
    String? email,
  ) async {
    if ((ctrl.code ?? 500) >= 300) {
      throw AuthException(ctrl.text ?? 'ошибка аутентификации', code: ctrl.code);
    }

    final token = _sdk.authToken;
    final userId = _sdk.userId;
    if (token == null || token.isEmpty || userId == null) {
      throw AuthException('сервер не вернул токен');
    }
    
    final session = Session(token: token, userId: userId, email: email);
    await saveSession(session);
    return (
      user: User(id: userId, email: email, username: email),
      session: session,
    );
  }

  @override
  Future<void> setAuthenticationEmailAddress(String email) async {
    await _ensureConnected();
    final ctrl = await _sdk.setAuthenticationEmailAddress(email);
    if ((ctrl.code ?? 500) >= 300) {
      throw AuthException(ctrl.text ?? 'не удалось отправить код', code: ctrl.code);
    }
  }

  @override
  Future<({User user, Session session})> verifyEmailCode(String email, String code) async {
    await _ensureConnected();
    final ctrl = await _sdk.checkAuthenticationCode(email, code);
    return _fromCtrl(ctrl, email);
  }

  @override
  Future<({User user, Session session})> checkAuthenticationToken(String token) async {
    await _ensureConnected(authToken: token);
    final ctrl = await _sdk.checkAuthenticationToken(token);
    final stored = await readSession();
    return _fromCtrl(ctrl, stored?.email);
  }
}
