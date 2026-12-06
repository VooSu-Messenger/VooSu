import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/repositories/auth_repository.dart';
import 'package:voosu/domain/usecases/auth/has_session.dart';
import 'package:voosu/domain/usecases/auth/login_token.dart';

enum SplashStatus { loading, authenticated, unauthenticated }

class SplashState {
  const SplashState(this.status, {this.error});

  final SplashStatus status;
  final String? error;
}

class SplashCubit extends Cubit<SplashState> {
  SplashCubit(this._hasSession, this._checkAuthenticationToken, this._auth)
    : super(const SplashState(SplashStatus.loading));

  static const _authTimeout = Duration(seconds: 8);

  final HasSession _hasSession;
  final LoginToken _checkAuthenticationToken;
  final AuthRepository _auth;

  Future<void> bootstrap() async {
    if (isClosed) return;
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
        emit(const SplashState(SplashStatus.unauthenticated));
        return;
      }

      emit(const SplashState(SplashStatus.authenticated));
    } catch (_) {
      if (isClosed) return;
      _auth.resumeSessionInBackground();
      emit(const SplashState(SplashStatus.authenticated));
    }
  }
}
