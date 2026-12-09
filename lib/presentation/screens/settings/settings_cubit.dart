import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/entities/session.dart';
import 'package:voosu/domain/repositories/auth_repository.dart';
import 'package:voosu/domain/usecases/auth/logout.dart';
import 'package:voosu/domain/usecases/profile/get_profile.dart';
import 'package:voosu/domain/usecases/profile/update_profile_name.dart';
import 'package:voosu/domain/usecases/profile/update_username.dart';

enum SettingsSaveKind { none, name, username, email }

class SettingsState {
  const SettingsState({
    this.name = '',
    this.surname = '',
    this.username = '',
    this.email = '',
    this.loading = true,
    this.savingName = false,
    this.savingUsername = false,
    this.savingEmail = false,
    this.loggingOut = false,
    this.loggedOut = false,
    this.savedKind = SettingsSaveKind.none,
    this.error,
  });

  final String name;
  final String surname;
  final String username;
  final String email;
  final bool loading;
  final bool savingName;
  final bool savingUsername;
  final bool savingEmail;
  final bool loggingOut;
  final bool loggedOut;
  final SettingsSaveKind savedKind;
  final String? error;

  SettingsState copyWith({
    String? name,
    String? surname,
    String? username,
    String? email,
    bool? loading,
    bool? savingName,
    bool? savingUsername,
    bool? savingEmail,
    bool? loggingOut,
    bool? loggedOut,
    SettingsSaveKind? savedKind,
    String? error,
    bool clearError = false,
    bool clearSaved = false,
  }) {
    return SettingsState(
      name: name ?? this.name,
      surname: surname ?? this.surname,
      username: username ?? this.username,
      email: email ?? this.email,
      loading: loading ?? this.loading,
      savingName: savingName ?? this.savingName,
      savingUsername: savingUsername ?? this.savingUsername,
      savingEmail: savingEmail ?? this.savingEmail,
      loggingOut: loggingOut ?? this.loggingOut,
      loggedOut: loggedOut ?? this.loggedOut,
      savedKind: clearSaved
          ? SettingsSaveKind.none
          : (savedKind ?? this.savedKind),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(
    this._getProfile,
    this._updateProfileName,
    this._updateUsername,
    this._auth,
    this._logout,
  ) : super(const SettingsState());

  final GetProfile _getProfile;
  final UpdateProfileName _updateProfileName;
  final UpdateUsername _updateUsername;
  final AuthRepository _auth;
  final Logout _logout;

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true, clearSaved: true));
    try {
      final session = await _auth.readSession();
      final user = await _getProfile();
      emit(
        state.copyWith(
          loading: false,
          name: user.name ?? '',
          surname: user.surname ?? '',
          username: user.username ?? '',
          email: session?.email ?? '',
        ),
      );
    } catch (e) {
      emit(state.copyWith(loading: false, error: _message(e)));
    }
  }

  Future<void> saveName(String name, String surname) async {
    if (state.savingName ||
        state.savingUsername ||
        state.savingEmail ||
        state.loggingOut) {
      return;
    }
    emit(state.copyWith(savingName: true, clearError: true, clearSaved: true));
    try {
      final user = await _updateProfileName(name: name, surname: surname);
      emit(
        state.copyWith(
          savingName: false,
          savedKind: SettingsSaveKind.name,
          name: user.name ?? name.trim(),
          surname: user.surname ?? surname.trim(),
          username: user.username ?? state.username,
        ),
      );
    } catch (e) {
      emit(state.copyWith(savingName: false, error: _message(e)));
    }
  }

  Future<void> saveUsername(String username) async {
    if (state.savingName ||
        state.savingUsername ||
        state.savingEmail ||
        state.loggingOut) {
      return;
    }
    emit(
      state.copyWith(savingUsername: true, clearError: true, clearSaved: true),
    );
    try {
      final user = await _updateUsername(username);
      emit(
        state.copyWith(
          savingUsername: false,
          savedKind: SettingsSaveKind.username,
          name: user.name ?? state.name,
          surname: user.surname ?? state.surname,
          username: user.username ?? username.trim().toLowerCase(),
        ),
      );
    } catch (e) {
      emit(state.copyWith(savingUsername: false, error: _message(e)));
    }
  }

  Future<void> saveEmail(String email) async {
    if (state.savingName ||
        state.savingUsername ||
        state.savingEmail ||
        state.loggingOut) {
      return;
    }
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || !_isValidEmail(normalized)) {
      emit(state.copyWith(error: 'Введите корректный email'));
      return;
    }
    emit(
      state.copyWith(savingEmail: true, clearError: true, clearSaved: true),
    );
    try {
      final session = await _auth.readSession();
      if (session == null || session.token.isEmpty) {
        throw StateError('Нет активной сессии');
      }
      await _auth.saveSession(
        Session(
          token: session.token,
          userId: session.userId,
          email: normalized,
        ),
      );
      emit(
        state.copyWith(
          savingEmail: false,
          savedKind: SettingsSaveKind.email,
          email: normalized,
        ),
      );
    } catch (e) {
      emit(state.copyWith(savingEmail: false, error: _message(e)));
    }
  }

  bool _isValidEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
  }

  Future<void> logout() async {
    if (state.loggingOut) return;
    emit(state.copyWith(loggingOut: true, clearError: true));
    try {
      await _logout();
      emit(state.copyWith(loggingOut: false, loggedOut: true));
    } catch (e) {
      emit(state.copyWith(loggingOut: false, error: _message(e)));
    }
  }

  String _message(Object e) {
    final text = e.toString();
    const prefixes = ['Bad state: ', 'Exception: '];
    for (final prefix in prefixes) {
      if (text.startsWith(prefix)) {
        return text.substring(prefix.length);
      }
    }
    return text;
  }
}
