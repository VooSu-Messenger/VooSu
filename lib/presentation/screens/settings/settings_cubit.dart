import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:voosu/data/local/own_profile_store.dart';
import 'package:voosu/domain/repositories/auth_repository.dart';
import 'package:voosu/domain/usecases/auth/logout.dart';
import 'package:voosu/domain/usecases/profile/clear_profile_photo.dart';
import 'package:voosu/domain/usecases/profile/get_profile.dart';
import 'package:voosu/domain/usecases/profile/update_profile_name.dart';
import 'package:voosu/domain/usecases/profile/update_profile_photo.dart';
import 'package:voosu/domain/usecases/profile/update_username.dart';

enum SettingsSaveKind { none, name, username, email, photo, photoRemoved }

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
    this.emailPending,
    this.loggingOut = false,
    this.loggedOut = false,
    this.photoFileId,
    this.uploadingPhoto = false,
    this.photoPreview,
    this.photoError,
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
  final String? emailPending;
  final bool loggingOut;
  final bool loggedOut;
  final String? photoFileId;
  final bool uploadingPhoto;
  final Uint8List? photoPreview;
  final String? photoError;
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
    String? emailPending,
    bool clearEmailPending = false,
    bool? loggingOut,
    bool? loggedOut,
    String? photoFileId,
    bool clearPhotoFileId = false,
    bool? uploadingPhoto,
    Uint8List? photoPreview,
    bool clearPhotoPreview = false,
    String? photoError,
    bool clearPhotoError = false,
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
      emailPending: clearEmailPending
          ? null
          : (emailPending ?? this.emailPending),
      loggingOut: loggingOut ?? this.loggingOut,
      loggedOut: loggedOut ?? this.loggedOut,
      photoFileId: clearPhotoFileId ? null : (photoFileId ?? this.photoFileId),
      uploadingPhoto: uploadingPhoto ?? this.uploadingPhoto,
      photoPreview: clearPhotoPreview
          ? null
          : (photoPreview ?? this.photoPreview),
      photoError: clearPhotoError ? null : (photoError ?? this.photoError),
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
    this._updatePhoto,
    this._clearPhoto,
    this._ownProfile,
  ) : super(const SettingsState());

  final GetProfile _getProfile;
  final UpdateProfileName _updateProfileName;
  final UpdateUsername _updateUsername;
  final AuthRepository _auth;
  final Logout _logout;
  final UpdateProfilePhoto _updatePhoto;
  final ClearProfilePhoto _clearPhoto;
  final OwnProfileStore _ownProfile;
  final ImagePicker _picker = ImagePicker();

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true, clearSaved: true));
    try {
      final session = await _auth.readSession();
      final user = await _getProfile();
      await _ownProfile.applyUser(user);
      emit(
        state.copyWith(
          loading: false,
          name: user.name ?? '',
          surname: user.surname ?? '',
          username: user.username ?? '',
          email: session?.email ?? '',
          photoFileId: user.photoFileId,
          clearPhotoFileId: user.photoFileId == null,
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

  Future<void> requestEmailChange(String email) async {
    if (_busy) return;
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || !_isValidEmail(normalized)) {
      emit(state.copyWith(error: 'Введите корректный email'));
      return;
    }
    if (normalized == state.email.trim().toLowerCase()) {
      emit(state.copyWith(error: 'Это ваш текущий email'));
      return;
    }
    emit(state.copyWith(savingEmail: true, clearError: true, clearSaved: true));
    try {
      await _auth.requestEmailChange(normalized);
      emit(state.copyWith(savingEmail: false, emailPending: normalized));
    } catch (e) {
      emit(state.copyWith(savingEmail: false, error: _message(e)));
    }
  }

  Future<void> confirmEmailChange(String code) async {
    final pending = state.emailPending;
    if (_busy || pending == null) return;
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      emit(state.copyWith(error: 'Введите код из письма'));
      return;
    }
    emit(state.copyWith(savingEmail: true, clearError: true, clearSaved: true));
    try {
      final confirmed = await _auth.confirmEmailChange(pending, trimmed);
      emit(
        state.copyWith(
          savingEmail: false,
          savedKind: SettingsSaveKind.email,
          email: confirmed,
          clearEmailPending: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(savingEmail: false, error: _message(e)));
    }
  }

  void cancelEmailChange() {
    emit(state.copyWith(clearEmailPending: true, clearError: true));
  }

  bool get _busy =>
      state.savingName ||
      state.savingUsername ||
      state.savingEmail ||
      state.uploadingPhoto ||
      state.loggingOut;

  Future<void> changePhoto({ImageSource source = ImageSource.gallery}) async {
    if (_busy) return;
    emit(
      state.copyWith(clearPhotoError: true, clearSaved: true, clearError: true),
    );

    final Uint8List bytes;
    final String name;
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 85,
      );
      if (file == null) {
        return;
      }

      bytes = await file.readAsBytes();
      name = file.name;
    } catch (_) {
      emit(state.copyWith(photoError: ''));
      return;
    }

    final mime = _sniffImageMime(bytes);
    if (mime == null) {
      emit(
        state.copyWith(photoError: 'Выберите изображение (JPEG, PNG или WebP)'),
      );
      return;
    }

    emit(state.copyWith(uploadingPhoto: true, photoPreview: bytes));
    try {
      final user = await _updatePhoto(bytes: bytes, mime: mime, name: name);
      await _ownProfile.applyUser(user, bytes: bytes);
      emit(
        state.copyWith(
          uploadingPhoto: false,
          clearPhotoPreview: true,
          photoFileId: user.photoFileId,
          clearPhotoFileId: user.photoFileId == null,
          savedKind: SettingsSaveKind.photo,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          uploadingPhoto: false,
          clearPhotoPreview: true,
          photoError: _message(e),
        ),
      );
    }
  }

  Future<void> removePhoto() async {
    if (_busy) {
      return;
    }

    emit(
      state.copyWith(
        uploadingPhoto: true,
        clearPhotoError: true,
        clearSaved: true,
        clearError: true,
      ),
    );
    try {
      final user = await _clearPhoto();
      await _ownProfile.applyUser(user);
      emit(
        state.copyWith(
          uploadingPhoto: false,
          clearPhotoFileId: true,
          clearPhotoPreview: true,
          savedKind: SettingsSaveKind.photoRemoved,
        ),
      );
    } catch (e) {
      emit(state.copyWith(uploadingPhoto: false, photoError: _message(e)));
    }
  }

  String? _sniffImageMime(Uint8List b) {
    if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) {
      return 'image/jpeg';
    }

    if (b.length >= 8 &&
        b[0] == 0x89 &&
        b[1] == 0x50 &&
        b[2] == 0x4E &&
        b[3] == 0x47) {
      return 'image/png';
    }

    if (b.length >= 12 &&
        String.fromCharCodes(b.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(b.sublist(8, 12)) == 'WEBP') {
      return 'image/webp';
    }

    return null;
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
