import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/core/config/app_config.dart';
import 'package:voosu/domain/entities/connection_status.dart';
import 'package:voosu/domain/errors/auth_exception.dart';
import 'package:voosu/domain/usecases/auth/request_email_code.dart';
import 'package:voosu/domain/usecases/auth/verify_email_code.dart';
import 'package:voosu/domain/usecases/connection/connect.dart';
import 'package:voosu/domain/usecases/connection/disconnect.dart';
import 'package:voosu/domain/usecases/connection/watch_connection.dart';

enum AuthStep { email, code }

class AuthState {
  const AuthState({
    required this.envName,
    required this.host,
    required this.scheme,
    required this.apiKeyMasked,
    required this.status,
    required this.step,
    this.busy = false,
    this.error,
    this.userId,
    this.pendingEmail,
    this.resendCooldown = 0,
  });

  final String envName;
  final String host;
  final String scheme;
  final String apiKeyMasked;
  final ConnectionStatus status;
  final AuthStep step;
  final bool busy;
  final String? error;
  final String? userId;
  final String? pendingEmail;
  final int resendCooldown;

  String get serverUrl => '$scheme://$host';

  String get statusLabel => switch (status) {
    ConnectionStatus.disconnected => 'Нет соединения',
    ConnectionStatus.connecting => 'Подключение...',
    ConnectionStatus.connected => 'Подключено',
  };

  AuthState copyWith({
    ConnectionStatus? status,
    AuthStep? step,
    bool? busy,
    String? error,
    String? userId,
    String? pendingEmail,
    int? resendCooldown,
    bool clearError = false,
    bool clearUser = false,
    bool clearPendingEmail = false,
  }) {
    return AuthState(
      envName: envName,
      host: host,
      scheme: scheme,
      apiKeyMasked: apiKeyMasked,
      status: status ?? this.status,
      step: step ?? this.step,
      busy: busy ?? this.busy,
      error: clearError ? null : (error ?? this.error),
      userId: clearUser ? null : (userId ?? this.userId),
      pendingEmail: clearPendingEmail ? null : (pendingEmail ?? this.pendingEmail),
      resendCooldown: resendCooldown ?? this.resendCooldown,
    );
  }
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required AppConfig config,
    required this._connect,
    required this._disconnect,
    required WatchConnection watchConnection,
    required this._requestEmailCode,
    required this._verifyEmailCode,
  })  : super(AuthState(
          envName: config.envName,
          host: config.host,
          scheme: config.secure ? 'wss' : 'ws',
          apiKeyMasked: _maskKey(config.apiKey),
          status: ConnectionStatus.disconnected,
          step: AuthStep.email,
        )) {
    _sub = watchConnection().listen((status) {
      emit(state.copyWith(status: status, clearError: status == ConnectionStatus.connected));
    });
  }

  final Connect _connect;
  final Disconnect _disconnect;
  final RequestEmailCode _requestEmailCode;
  final VerifyEmailCode _verifyEmailCode;
  late final StreamSubscription<ConnectionStatus> _sub;
  Timer? _cooldownTimer;

  static String _maskKey(String key) {
    if (key.length <= 8) {
      return '*****';
    }

    return '${key.substring(0, 4)}...${key.substring(key.length - 4)}';
  }

  Future<void> connectToServer() async {
    emit(state.copyWith(status: ConnectionStatus.connecting, busy: true, clearError: true));
    try {
      await _connect();
    } catch (e) {
      emit(state.copyWith(
        status: ConnectionStatus.disconnected,
        busy: false,
        error: e.toString(),
      ));
      return;
    }
    emit(state.copyWith(busy: false));
  }

  Future<void> disconnectFromServer() async {
    emit(state.copyWith(busy: true, clearError: true));
    try {
      await _disconnect();
    } catch (e) {
      emit(state.copyWith(busy: false, error: e.toString()));
      return;
    }

    _stopCooldown();
    emit(state.copyWith(
      busy: false,
      clearUser: true,
      step: AuthStep.email,
      clearPendingEmail: true,
      resendCooldown: 0,
    ));
  }

  Future<bool> sendCode(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || !normalized.contains('@')) {
      emit(state.copyWith(error: 'Введите корректный email'));
      return false;
    }

    emit(state.copyWith(busy: true, clearError: true));
    try {
      if (!state.status.isConnected) {
        await _connect();
      }

      await _requestEmailCode(normalized);
      _startCooldown(60);
      emit(state.copyWith(
        busy: false,
        step: AuthStep.code,
        pendingEmail: normalized,
      ));
      return true;
    } on AuthException catch (e) {
      emit(state.copyWith(busy: false, error: e.message));
      return false;
    } catch (e) {
      emit(state.copyWith(busy: false, error: e.toString()));
      return false;
    }
  }

  Future<bool> verifyCode(String code) async {
    final email = state.pendingEmail;
    if (email == null) {
      emit(state.copyWith(error: 'Сначала введите email', step: AuthStep.email));
      return false;
    }

    if (code.trim().isEmpty) {
      emit(state.copyWith(error: 'Введите код из письма'));
      return false;
    }

    emit(state.copyWith(busy: true, clearError: true));
    try {
      if (!state.status.isConnected) {
        await _connect();
      }

      final result = await _verifyEmailCode(email, code);
      _stopCooldown();
      emit(state.copyWith(
        busy: false,
        userId: result.user.id,
      ));
      return true;
    } on AuthException catch (e) {
      emit(state.copyWith(busy: false, error: e.message));
      return false;
    } catch (e) {
      emit(state.copyWith(busy: false, error: e.toString()));
      return false;
    }
  }

  Future<void> resendCode() async {
    final email = state.pendingEmail;
    if (email == null || state.resendCooldown > 0) {
      return;
    }
    
    await sendCode(email);
  }

  void backToEmail() {
    _stopCooldown();
    emit(state.copyWith(
      step: AuthStep.email,
      clearError: true,
      clearPendingEmail: true,
      resendCooldown: 0,
    ));
  }

  void _startCooldown(int seconds) {
    _stopCooldown();
    emit(state.copyWith(resendCooldown: seconds));
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final next = state.resendCooldown - 1;
      if (next <= 0) {
        _stopCooldown();
        emit(state.copyWith(resendCooldown: 0));
      } else {
        emit(state.copyWith(resendCooldown: next));
      }
    });
  }

  void _stopCooldown() {
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
  }

  @override
  Future<void> close() async {
    _stopCooldown();
    await _sub.cancel();
    return super.close();
  }
}

extension on ConnectionStatus {
  bool get isConnected => this == ConnectionStatus.connected;
}
