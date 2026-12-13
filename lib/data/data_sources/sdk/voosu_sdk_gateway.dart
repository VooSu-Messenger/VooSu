import 'dart:async';

import 'package:rxdart/rxdart.dart';
import 'package:voosu/core/config/app_config.dart';
import 'package:voosu/data/data_sources/local/secure_token_storage.dart';
import 'package:voosu/domain/entities/connection_status.dart';
import 'package:voosu_sdk/voosu_sdk.dart' as sdk;

class VooSuSdkGateway {
  VooSuSdkGateway(
    AppConfig config,
    this._tokens, {
    required String appVersion,
    required int appBuild,
  }) : _client = sdk.VooSuSdk(
        'VooSU',
        sdk.ConnectionOptions(
          config.host,
          config.apiKey,
          secure: config.secure,
        ),
        false,
        appVersion: appVersion,
        appBuild: appBuild,
      ) {
    _client.onConnected.listen((_) {
      _status.add(ConnectionStatus.connected);
      _reconnectAttempt = 0;
    });
    _client.onDisconnect.listen((_) {
      _status.add(ConnectionStatus.disconnected);
      _scheduleReconnect();
    });
    _unauthorizedSub = _client.onUnauthorized.listen((_) {
      _autoReconnect = false;
      _reconnectTimer?.cancel();
      unawaited(_tokens.clear());
      onUnauthorized?.call();
    });
  }

  final SecureTokenStorage _tokens;
  final sdk.VooSuSdk _client;
  final BehaviorSubject<ConnectionStatus> _status =
      BehaviorSubject<ConnectionStatus>.seeded(ConnectionStatus.disconnected);

  StreamSubscription<void>? _unauthorizedSub;
  Timer? _reconnectTimer;
  int _reconnectAttempt = 0;
  bool _autoReconnect = true;
  bool _reconnectInFlight = false;

  void Function()? onUnauthorized;

  void Function(sdk.ClientUpdatePolicy policy)? onUpdatePolicy;

  sdk.VooSuSdk get client => _client;

  Stream<ConnectionStatus> get status => _status.stream;

  bool get isConnected => _client.isConnected;

  bool get isAuthorized => _client.isAuthorized;

  String? get userId => _client.isAuthorized ? _client.userId : null;

  String? get authToken => _client.token?.token;

  Future<void> connect({String? authToken}) async {
    _autoReconnect = true;
    _reconnectTimer?.cancel();
    _status.add(ConnectionStatus.connecting);
    try {
      await _client.connect().timeout(const Duration(seconds: 12));
      if (authToken != null && authToken.isNotEmpty) {
        await _loginOrReject(authToken);
      }

      _status.add(ConnectionStatus.connected);
      _reconnectAttempt = 0;
      onUpdatePolicy?.call(_client.updatePolicy());
    } on sdk.ClientUpdateRequired catch (e) {
      _autoReconnect = false;
      _reconnectTimer?.cancel();
      _status.add(ConnectionStatus.disconnected);
      onUpdatePolicy?.call(e.policy);
      rethrow;
    } catch (e) {
      _status.add(ConnectionStatus.disconnected);
      if (!_autoReconnect) {
        rethrow;
      }

      _scheduleReconnect();
      rethrow;
    }
  }

  Future<void> setDeviceToken(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty || !_client.isConnected) return;
    await _client.hello(deviceToken: trimmed);
  }

  Future<void> close() async {
    _autoReconnect = false;
    _reconnectTimer?.cancel();
    try {
      await _client.close();
    } catch (_) {
    } finally {
      _status.add(ConnectionStatus.disconnected);
    }
  }

  Future<void> logout() async {
    _autoReconnect = false;
    _reconnectTimer?.cancel();
    try {
      await _client.logout();
    } catch (_) {
      _client.clearLocalState();
    } finally {
      _status.add(ConnectionStatus.disconnected);
    }
  }

  void clearLocalState() {
    _client.clearLocalState();
  }

  void resumeSessionInBackground() {
    _autoReconnect = true;
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (!_autoReconnect || _reconnectInFlight) return;
    _reconnectTimer?.cancel();
    final attempt = _reconnectAttempt;
    final seconds = (1 << (attempt.clamp(0, 5))).clamp(1, 30);
    _reconnectTimer = Timer(Duration(seconds: seconds), () {
      unawaited(_tryReconnect());
    });
  }

  Future<void> _tryReconnect() async {
    if (!_autoReconnect || _client.isConnected || _reconnectInFlight) return;
    _reconnectInFlight = true;
    _reconnectAttempt++;
    try {
      final session = await _tokens.read();
      final token = session?.token;
      if (token == null || token.isEmpty) {
        _autoReconnect = false;
        return;
      }
      _status.add(ConnectionStatus.connecting);
      await _client.connect();
      onUpdatePolicy?.call(_client.updatePolicy());
      await _loginOrReject(token);
      _status.add(ConnectionStatus.connected);
      _reconnectAttempt = 0;
    } on sdk.ClientUpdateRequired catch (e) {
      _autoReconnect = false;
      onUpdatePolicy?.call(e.policy);
    } catch (_) {
      if (!_autoReconnect) {
        return;
      }
      _status.add(ConnectionStatus.disconnected);
      _scheduleReconnect();
    } finally {
      _reconnectInFlight = false;
    }
  }

  Future<void> _loginOrReject(String token) async {
    final ctrl = await _client.authenticateWithToken(token);
    final code = ctrl.code ?? 500;
    if (code >= 200 && code < 300) {
      return;
    }

    await _rejectStoredSession();
    throw StateError('session rejected: $code');
  }

  Future<void> _rejectStoredSession() async {
    _autoReconnect = false;
    _reconnectTimer?.cancel();
    await _tokens.clear();
    _client.clearLocalState();
    _status.add(ConnectionStatus.disconnected);
    onUnauthorized?.call();
  }

  Future<sdk.CtrlMessage> setAuthenticationEmailAddress(String email) {
    return _guardUpdate(() => _client.setAuthenticationEmailAddress(email));
  }

  Future<sdk.CtrlMessage> checkAuthenticationCode(String email, String code) {
    return _guardUpdate(() => _client.checkAuthenticationCode(email, code));
  }

  Future<sdk.CtrlMessage> changeEmailRequest(String newEmail) {
    return _guardUpdate(() => _client.changeEmailRequest(newEmail));
  }

  Future<sdk.CtrlMessage> changeEmailConfirm(String newEmail, String code) {
    return _guardUpdate(() => _client.changeEmailConfirm(newEmail, code));
  }

  Future<sdk.CtrlMessage> checkAuthenticationToken(String token) {
    return _guardUpdate(() => _client.checkAuthenticationToken(token));
  }

  Future<T> _guardUpdate<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on sdk.ClientUpdateRequired catch (e) {
      onUpdatePolicy?.call(e.policy);
      rethrow;
    }
  }

  void dispose() {
    _autoReconnect = false;
    _reconnectTimer?.cancel();
    _unauthorizedSub?.cancel();
    _status.close();
  }
}
