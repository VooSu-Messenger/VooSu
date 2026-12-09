import 'dart:async';

import 'package:voosu_sdk/voosu_sdk.dart' as sdk;
import 'package:voosu/core/config/app_config.dart';
import 'package:voosu/data/data_sources/local/secure_token_storage.dart';
import 'package:voosu/domain/entities/connection_status.dart';
import 'package:rxdart/rxdart.dart';

class VooSuSdkGateway {
  VooSuSdkGateway(AppConfig config, this._tokens)
    : _client = sdk.VooSuSdk(
        'VooSU',
        sdk.ConnectionOptions(
          config.host,
          config.apiKey,
          secure: config.secure,
        ),
        false,
      ) {
    _client.onConnected.listen((_) {
      _status.add(ConnectionStatus.connected);
      _reconnectAttempt = 0;
    });
    _client.onDisconnect.listen((_) {
      _status.add(ConnectionStatus.disconnected);
      _scheduleReconnect();
    });
  }

  final SecureTokenStorage _tokens;
  final sdk.VooSuSdk _client;
  final BehaviorSubject<ConnectionStatus> _status =
      BehaviorSubject<ConnectionStatus>.seeded(ConnectionStatus.disconnected);

  Timer? _reconnectTimer;
  int _reconnectAttempt = 0;
  bool _autoReconnect = true;
  bool _reconnectInFlight = false;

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
      await _client
          .connect(authToken: authToken)
          .timeout(const Duration(seconds: 12));
      _status.add(ConnectionStatus.connected);
      _reconnectAttempt = 0;
    } catch (_) {
      _status.add(ConnectionStatus.disconnected);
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
      await _client.connect(authToken: token);
      if (!_client.isAuthorized) {
        await _client.checkAuthenticationToken(token);
      }
      _status.add(ConnectionStatus.connected);
      _reconnectAttempt = 0;
    } catch (_) {
      _status.add(ConnectionStatus.disconnected);
      _scheduleReconnect();
    } finally {
      _reconnectInFlight = false;
    }
  }

  Future<sdk.CtrlMessage> setAuthenticationEmailAddress(String email) {
    return _client.setAuthenticationEmailAddress(email);
  }

  Future<sdk.CtrlMessage> checkAuthenticationCode(String email, String code) {
    return _client.checkAuthenticationCode(email, code);
  }

  Future<sdk.CtrlMessage> checkAuthenticationToken(String token) {
    return _client.checkAuthenticationToken(token);
  }

  void dispose() {
    _autoReconnect = false;
    _reconnectTimer?.cancel();
    _status.close();
  }
}
