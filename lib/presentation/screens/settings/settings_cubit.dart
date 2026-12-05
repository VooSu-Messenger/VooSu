import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/usecases/profile/get_profile.dart';
import 'package:voosu/domain/usecases/profile/update_profile_name.dart';
import 'package:voosu/domain/usecases/profile/update_username.dart';

enum SettingsSaveKind { none, name, username }

class SettingsState {
  const SettingsState({
    this.firstName = '',
    this.lastName = '',
    this.username = '',
    this.userId,
    this.loading = true,
    this.savingName = false,
    this.savingUsername = false,
    this.savedKind = SettingsSaveKind.none,
    this.error,
  });

  final String firstName;
  final String lastName;
  final String username;
  final String? userId;
  final bool loading;
  final bool savingName;
  final bool savingUsername;
  final SettingsSaveKind savedKind;
  final String? error;

  SettingsState copyWith({
    String? firstName,
    String? lastName,
    String? username,
    String? userId,
    bool? loading,
    bool? savingName,
    bool? savingUsername,
    SettingsSaveKind? savedKind,
    String? error,
    bool clearError = false,
    bool clearSaved = false,
  }) {
    return SettingsState(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      username: username ?? this.username,
      userId: userId ?? this.userId,
      loading: loading ?? this.loading,
      savingName: savingName ?? this.savingName,
      savingUsername: savingUsername ?? this.savingUsername,
      savedKind: clearSaved
          ? SettingsSaveKind.none
          : (savedKind ?? this.savedKind),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._getProfile, this._updateProfileName, this._updateUsername)
    : super(const SettingsState());

  final GetProfile _getProfile;
  final UpdateProfileName _updateProfileName;
  final UpdateUsername _updateUsername;

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true, clearSaved: true));
    try {
      final user = await _getProfile();
      emit(
        state.copyWith(
          loading: false,
          firstName: user.firstName ?? '',
          lastName: user.lastName ?? '',
          username: user.username ?? '',
          userId: user.id,
        ),
      );
    } catch (e) {
      emit(state.copyWith(loading: false, error: _message(e)));
    }
  }

  Future<void> saveName(String firstName, String lastName) async {
    if (state.savingName || state.savingUsername) {
      return;
    }
    emit(state.copyWith(savingName: true, clearError: true, clearSaved: true));
    try {
      final user = await _updateProfileName(
        firstName: firstName,
        lastName: lastName,
      );
      emit(
        state.copyWith(
          savingName: false,
          savedKind: SettingsSaveKind.name,
          firstName: user.firstName ?? firstName.trim(),
          lastName: user.lastName ?? lastName.trim(),
          username: user.username ?? state.username,
          userId: user.id,
        ),
      );
    } catch (e) {
      emit(state.copyWith(savingName: false, error: _message(e)));
    }
  }

  Future<void> saveUsername(String username) async {
    if (state.savingName || state.savingUsername) {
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
          firstName: user.firstName ?? state.firstName,
          lastName: user.lastName ?? state.lastName,
          username: user.username ?? username.trim().toLowerCase(),
          userId: user.id,
        ),
      );
    } catch (e) {
      emit(state.copyWith(savingUsername: false, error: _message(e)));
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
