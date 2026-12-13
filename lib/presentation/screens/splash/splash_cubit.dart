import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/core/auth/session_expired_guard.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/domain/errors/auth_exception.dart';
import 'package:voosu/domain/usecases/auth/has_session.dart';
import 'package:voosu/domain/usecases/auth/login_token.dart';

enum SplashStatus { loading, authenticated, unauthenticated }

class SplashState {
  const SplashState(this.status, {this.error});

  final SplashStatus status;
  final String? error;
}

class SplashCubit extends Cubit<SplashState> {
  SplashCubit(this._hasSession, this._checkAuthenticationToken)
    : super(const SplashState(SplashStatus.loading));

  static const _authTimeout = Duration(seconds: 12);
  static const _retryDelay = Duration(seconds: 2);

  final HasSession _hasSession;
  final LoginToken _checkAuthenticationToken;

  bool _bootstrapping = false;

  Future<void> bootstrap() async {
    if (isClosed || _bootstrapping) return;
    _bootstrapping = true;
    try {
      emit(const SplashState(SplashStatus.loading));

      final hasStored = await _hasSession();
      if (isClosed) return;

      if (!hasStored) {
        emit(const SplashState(SplashStatus.unauthenticated));
        return;
      }

      try {
        final result = await _checkAuthenticationToken().timeout(_authTimeout);
        if (isClosed) return;

        if (result == null) {
          await _rejectSession();
          return;
        }

        emit(const SplashState(SplashStatus.authenticated));
      } on AuthException catch (_) {
        if (isClosed) return;
        await _rejectSession();
      } on TimeoutException {
        if (isClosed) return;
        await _retryLater();
      } catch (_) {
        if (isClosed) return;
        await _retryLater();
      }
    } finally {
      _bootstrapping = false;
    }
  }

  Future<void> _retryLater() async {
    emit(const SplashState(SplashStatus.loading, error: 'retry'));
    await Future<void>.delayed(_retryDelay);
    if (!isClosed) {
      unawaited(bootstrap());
    }
  }

  Future<void> _rejectSession() async {
    await getIt<SessionExpiredGuard>().handle();
    if (!isClosed) {
      emit(const SplashState(SplashStatus.unauthenticated));
    }
  }
}
