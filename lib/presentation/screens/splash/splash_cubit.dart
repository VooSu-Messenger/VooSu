import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/usecases/auth/has_session.dart';
import 'package:voosu/domain/usecases/auth/login_token.dart';

enum SplashStatus { loading, authenticated, unauthenticated }

class SplashState {
  const SplashState(this.status, {this.error});

  final SplashStatus status;
  final String? error;
}

class SplashCubit extends Cubit<SplashState> {
  SplashCubit(this._hasSession, this._checkAuthenticationToken) : super(const SplashState(SplashStatus.loading));

  final HasSession _hasSession;
  final LoginToken _checkAuthenticationToken;

  Future<void> bootstrap() async {
    emit(const SplashState(SplashStatus.loading));
    final hasStored = await _hasSession();
    if (!hasStored) {
      emit(const SplashState(SplashStatus.unauthenticated));
      return;
    }

    try {
      final result = await _checkAuthenticationToken();
      if (result == null) {
        emit(const SplashState(SplashStatus.unauthenticated));
        return;
      }
      
      emit(const SplashState(SplashStatus.authenticated));
    } catch (e) {
      emit(SplashState(SplashStatus.unauthenticated, error: e.toString()));
    }
  }
}
