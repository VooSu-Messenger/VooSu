import 'package:voosu/core/errors/ctrl_messages.dart';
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
  Future<void> connect({String? authToken}) =>
      _sdk.connect(authToken: authToken);

  @override
  Future<void> close() => _sdk.close();

  @override
  void resumeSessionInBackground() => _sdk.resumeSessionInBackground();

  @override
  Future<void> logout() => _sdk.logout();

  Future<void> _ensureConnected() async {
    if (!_sdk.isConnected) {
      await _sdk.connect();
    }
  }

  Map<String, dynamic>? _paramsOf(sdk.CtrlMessage ctrl) {
    final raw = ctrl.params;
    if (raw is Map<String, dynamic>) {
      return raw;
    }

    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }

    return null;
  }

  Never _throwCtrl(sdk.CtrlMessage ctrl) {
    final params = _paramsOf(ctrl);
    throw AuthException(
      CtrlMessages.messageFor(ctrl.code, params: params),
      code: ctrl.code,
      params: params,
    );
  }

  Future<({User user, Session session})> _fromCtrl(
    sdk.CtrlMessage ctrl,
    String? email,
  ) async {
    if (!CtrlMessages.isSuccess(ctrl.code)) {
      _throwCtrl(ctrl);
    }

    final token = _sdk.authToken;
    final userId = _sdk.userId;
    if (token == null || token.isEmpty || userId == null) {
      throw AuthException(CtrlMessages.messageFor(500), code: 500);
    }

    final session = Session(token: token, userId: userId, email: email);
    await saveSession(session);
    return (
      user: User(id: userId, name: _defaultUsername(email), surname: null),
      session: session,
    );
  }

  @override
  Future<void> setAuthenticationEmailAddress(String email) async {
    await _ensureConnected();
    try {
      final ctrl = await _sdk.setAuthenticationEmailAddress(email);
      if (!CtrlMessages.isSuccess(ctrl.code)) {
        _throwCtrl(ctrl);
      }
    } on ArgumentError catch (e) {
      throw AuthException(
        e.message?.toString() ?? CtrlMessages.messageFor(400),
        code: 400,
      );
    }
  }

  @override
  Future<({User user, Session session})> verifyEmailCode(
    String email,
    String code,
  ) async {
    await _ensureConnected();
    try {
      final ctrl = await _sdk.checkAuthenticationCode(email, code);
      return await _fromCtrl(ctrl, email);
    } on ArgumentError catch (e) {
      throw AuthException(
        e.message?.toString() ?? CtrlMessages.messageFor(400),
        code: 400,
      );
    }
  }

  @override
  Future<({User user, Session session})> checkAuthenticationToken(
    String token,
  ) async {
    await _ensureConnected();
    final ctrl = await _sdk.checkAuthenticationToken(token);
    final stored = await readSession();
    return _fromCtrl(ctrl, stored?.email);
  }

  @override
  Future<void> requestEmailChange(String newEmail) async {
    _requireAuthorized();
    try {
      final ctrl = await _sdk.changeEmailRequest(newEmail);
      if (!CtrlMessages.isSuccess(ctrl.code)) {
        _throwEmailCtrl(ctrl);
      }
    } on ArgumentError catch (e) {
      throw AuthException(
        e.message?.toString() ?? CtrlMessages.messageFor(400),
        code: 400,
      );
    }
  }

  @override
  Future<String> confirmEmailChange(String newEmail, String code) async {
    _requireAuthorized();
    final normalized = newEmail.trim().toLowerCase();
    try {
      final ctrl = await _sdk.changeEmailConfirm(normalized, code);
      if (!CtrlMessages.isSuccess(ctrl.code)) {
        _throwEmailCtrl(ctrl);
      }
      final params = _paramsOf(ctrl);
      final confirmed =
          params?['email']?.toString().trim().toLowerCase() ?? normalized;
      final stored = await readSession();
      if (stored != null) {
        await saveSession(
          Session(token: stored.token, userId: stored.userId, email: confirmed),
        );
      }
      return confirmed;
    } on ArgumentError catch (e) {
      throw AuthException(
        e.message?.toString() ?? CtrlMessages.messageFor(400),
        code: 400,
      );
    }
  }

  void _requireAuthorized() {
    if (!_sdk.isConnected || !_sdk.isAuthorized) {
      throw AuthException('Нет соединения с сервером', code: 503);
    }
  }

  Never _throwEmailCtrl(sdk.CtrlMessage ctrl) {
    if (ctrl.code == 409) {
      throw AuthException('Этот email уже занят', code: 409);
    }
    _throwCtrl(ctrl);
  }

  String? _defaultUsername(String? email) {
    if (email == null || email.isEmpty) {
      return null;
    }

    final at = email.indexOf('@');
    if (at <= 0) {
      return email;
    }

    return email.substring(0, at);
  }
}
