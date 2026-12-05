import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/usecases/profile/get_profile.dart';
import 'package:voosu/domain/usecases/profile/update_display_name.dart';

class SettingsState {
  const SettingsState({
    this.displayName = '',
    this.userId,
    this.loading = true,
    this.saving = false,
    this.saved = false,
    this.error,
  });

  final String displayName;
  final String? userId;
  final bool loading;
  final bool saving;
  final bool saved;
  final String? error;

  SettingsState copyWith({
    String? displayName,
    String? userId,
    bool? loading,
    bool? saving,
    bool? saved,
    String? error,
    bool clearError = false,
    bool clearSaved = false,
  }) {
    return SettingsState(
      displayName: displayName ?? this.displayName,
      userId: userId ?? this.userId,
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      saved: clearSaved ? false : (saved ?? this.saved),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._getProfile, this._updateDisplayName)
    : super(const SettingsState());

  final GetProfile _getProfile;
  final UpdateDisplayName _updateDisplayName;

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true, clearSaved: true));
    try {
      final user = await _getProfile();
      emit(
        state.copyWith(
          loading: false,
          displayName: user.displayName ?? user.username ?? '',
          userId: user.id,
        ),
      );
    } catch (e) {
      emit(state.copyWith(loading: false, error: _message(e)));
    }
  }

  Future<void> save(String name) async {
    if (state.saving) {
      return;
    }
    emit(state.copyWith(saving: true, clearError: true, clearSaved: true));
    try {
      final user = await _updateDisplayName(name);
      emit(
        state.copyWith(
          saving: false,
          saved: true,
          displayName: user.displayName ?? user.username ?? name.trim(),
          userId: user.id,
        ),
      );
    } catch (e) {
      emit(state.copyWith(saving: false, error: _message(e)));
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
