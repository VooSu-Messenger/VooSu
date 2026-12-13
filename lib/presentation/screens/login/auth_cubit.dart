import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/entities/connection_status.dart';
import 'package:voosu/domain/errors/auth_exception.dart';
import 'package:voosu/domain/usecases/auth/request_email_code.dart';
import 'package:voosu/domain/usecases/auth/verify_email_code.dart';
import 'package:voosu/domain/usecases/connection/connect.dart';
import 'package:voosu/domain/usecases/connection/watch_connection.dart';
import 'package:voosu_sdk/voosu_sdk.dart' as sdk;

class AuthState {
  const AuthState({
    required this.status,
    this.busy = false,
    this.error,
    this.userId,
    this.pendingEmail,
    this.resendCooldown = 0,
    this.codeSent = false,
  });

  final ConnectionStatus status;
  final bool busy;
  final String? error;
  final String? userId;
  final String? pendingEmail;
  final int resendCooldown;
  final bool codeSent;

  bool get canSubmit => !busy;

  AuthState copyWith({
    ConnectionStatus? status,
    bool? busy,
    String? error,
    String? userId,
    String? pendingEmail,
    int? resendCooldown,
    bool? codeSent,
    bool clearError = false,
    bool clearUser = false,
    bool clearPendingEmail = false,
    bool clearCodeSent = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      busy: busy ?? this.busy,
      error: clearError ? null : (error ?? this.error),
      userId: clearUser ? null : (userId ?? this.userId),
      pendingEmail: clearPendingEmail
          ? null
          : (pendingEmail ?? this.pendingEmail),
      resendCooldown: resendCooldown ?? this.resendCooldown,
      codeSent: clearCodeSent ? false : (codeSent ?? this.codeSent),
    );
  }
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required this._connect,
    required WatchConnection watchConnection,
    required this._requestEmailCode,
    required this._verifyEmailCode,
  }) : super(const AuthState(status: ConnectionStatus.disconnected)) {
    _sub = watchConnection().listen((status) {
      emit(
        state.copyWith(
          status: status,
          clearError: status == ConnectionStatus.connected,
        ),
      );
    });
  }

  final Connect _connect;
  final RequestEmailCode _requestEmailCode;
  final VerifyEmailCode _verifyEmailCode;
  late final StreamSubscription<ConnectionStatus> _sub;
  Timer? _cooldownTimer;

  Future<void> connectToServer() async {
    if (state.status == ConnectionStatus.connecting ||
        state.status == ConnectionStatus.connected) {
      return;
    }
    emit(state.copyWith(status: ConnectionStatus.connecting, clearError: true));
    try {
      await _connect();
    } catch (_) {
      emit(
        state.copyWith(
          status: ConnectionStatus.disconnected,
          error: 'Не удалось подключиться. Проверьте сеть и попробуйте снова.',
        ),
      );
    }
  }

  Future<bool> sendCode(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || !normalized.contains('@')) {
      emit(state.copyWith(error: 'Введите корректный email'));
      return false;
    }

    emit(state.copyWith(busy: true, clearError: true, clearCodeSent: true));
    try {
      if (state.status != ConnectionStatus.connected) {
        await _connect();
      }

      await _requestEmailCode(normalized);
      _startCooldown(60);
      final openedCodeScreen = state.pendingEmail != null;
      emit(
        state.copyWith(
          busy: false,
          pendingEmail: normalized,
          codeSent: !openedCodeScreen,
        ),
      );
      return true;
    } on sdk.ClientUpdateRequired {
      emit(state.copyWith(busy: false));
      return false;
    } on AuthException catch (e) {
      emit(state.copyWith(busy: false, error: e.message, clearCodeSent: true));
      return false;
    } catch (e) {
      emit(
        state.copyWith(busy: false, error: e.toString(), clearCodeSent: true),
      );
      return false;
    }
  }

  Future<bool> verifyCode(String code) async {
    final email = state.pendingEmail;
    if (email == null) {
      emit(state.copyWith(error: 'Сначала введите email'));
      return false;
    }

    if (code.trim().isEmpty) {
      emit(state.copyWith(error: 'Введите код из письма'));
      return false;
    }

    emit(state.copyWith(busy: true, clearError: true));
    try {
      if (state.status != ConnectionStatus.connected) {
        await _connect();
      }

      final result = await _verifyEmailCode(email, code);
      _stopCooldown();
      emit(state.copyWith(busy: false, userId: result.user.id));
      return true;
    } on sdk.ClientUpdateRequired {
      emit(state.copyWith(busy: false));
      return false;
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

  void resetToEmail() {
    _stopCooldown();
    emit(
      state.copyWith(
        clearError: true,
        clearPendingEmail: true,
        clearCodeSent: true,
        resendCooldown: 0,
      ),
    );
  }

  void acknowledgeNavigation() {
    if (state.codeSent) {
      emit(state.copyWith(clearCodeSent: true));
    }
  }

  void _startCooldown(int seconds) {
    _stopCooldown();
    emit(state.copyWith(resendCooldown: seconds));
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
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
