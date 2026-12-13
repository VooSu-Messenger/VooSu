import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:voosu/data/local/avatar_cache.dart';
import 'package:voosu/domain/entities/group_member.dart';
import 'package:voosu/domain/repositories/auth_repository.dart';
import 'package:voosu/domain/usecases/chat/clear_group_photo.dart';
import 'package:voosu/domain/usecases/chat/delete_group.dart';
import 'package:voosu/domain/usecases/chat/get_group_photo.dart';
import 'package:voosu/domain/usecases/chat/invite_to_group.dart';
import 'package:voosu/domain/usecases/chat/kick_group_member.dart';
import 'package:voosu/domain/usecases/chat/leave_chat.dart';
import 'package:voosu/domain/usecases/chat/list_group_members.dart';
import 'package:voosu/domain/usecases/chat/set_group_photo.dart';

class GroupInfoState {
  const GroupInfoState({
    this.members = const [],
    this.photoFileId,
    this.loading = true,
    this.busy = false,
    this.uploadingPhoto = false,
    this.left = false,
    this.error,
  });

  final List<GroupMember> members;
  final String? photoFileId;
  final bool loading;
  final bool busy;
  final bool uploadingPhoto;
  final bool left;
  final String? error;

  GroupInfoState copyWith({
    List<GroupMember>? members,
    String? photoFileId,
    bool clearPhotoFileId = false,
    bool? loading,
    bool? busy,
    bool? uploadingPhoto,
    bool? left,
    String? error,
    bool clearError = false,
  }) {
    return GroupInfoState(
      members: members ?? this.members,
      photoFileId: clearPhotoFileId ? null : (photoFileId ?? this.photoFileId),
      loading: loading ?? this.loading,
      busy: busy ?? this.busy,
      uploadingPhoto: uploadingPhoto ?? this.uploadingPhoto,
      left: left ?? this.left,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class GroupInfoCubit extends Cubit<GroupInfoState> {
  GroupInfoCubit(
    this._topicId,
    this._myUserId,
    this._listMembers,
    this._getPhoto,
    this._setPhoto,
    this._clearPhoto,
    this._invite,
    this._kick,
    this._leave,
    this._deleteGroup,
    this._avatars,
    this._auth, {
    String? initialPhotoFileId,
  }) : super(GroupInfoState(photoFileId: initialPhotoFileId));

  final String _topicId;
  final String? _myUserId;
  final ListGroupMembers _listMembers;
  final GetGroupPhoto _getPhoto;
  final SetGroupPhoto _setPhoto;
  final ClearGroupPhoto _clearPhoto;
  final InviteToGroup _invite;
  final KickGroupMember _kick;
  final LeaveChat _leave;
  final DeleteGroup _deleteGroup;
  final AvatarCache _avatars;
  final AuthRepository _auth;
  final _picker = ImagePicker();

  static const _offlinePhotoMessage =
      'Нет подключения к сети. Изменить фото группы можно только онлайн';

  String? get myUserId => _myUserId;

  String _photoErrorMessage(Object e) {
    if (!_auth.isConnected) return _offlinePhotoMessage;
    if (e is StateError) {
      final msg = e.message.toString();
      if (msg == 'offline') return _offlinePhotoMessage;

      if (RegExp(r'[А-Яа-яЁё]').hasMatch(msg)) return msg;
    }

    return 'Не удалось обновить фото группы. Попробуйте ещё раз';
  }

  GroupMember? get me {
    final id = _myUserId;
    if (id == null) {
      return null;
    }

    for (final m in state.members) {
      if (m.userId == id) return m;
    }

    return null;
  }

  bool get canInvite => me?.canManage ?? false;

  bool get canManagePhoto => me?.canManage ?? false;

  bool get canDeleteGroup => me?.isOwner ?? false;

  bool canKick(GroupMember member) {
    final self = me;
    if (self == null || !self.canManage) {
      return false;
    }

    if (member.userId == _myUserId) {
      return false;
    }

    if (member.isOwner) {
      return false;
    }

    if (self.isOwner) {
      return true;
    }

    return !member.canManage;
  }

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final members = await _listMembers(_topicId);
      final photo = await _getPhoto(_topicId);
      emit(
        state.copyWith(
          members: members,
          photoFileId: photo,
          clearPhotoFileId: photo == null,
          loading: false,
        ),
      );
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> changePhoto({ImageSource source = ImageSource.gallery}) async {
    if (state.busy || state.uploadingPhoto || !canManagePhoto) return;

    final Uint8List bytes;
    final String name;
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        imageQuality: 85,
      );
      if (file == null) return;
      bytes = await file.readAsBytes();
      name = file.name;
    } catch (_) {
      emit(state.copyWith(error: 'Не удалось выбрать изображение'));
      return;
    }

    if (!_auth.isConnected) {
      emit(state.copyWith(error: _offlinePhotoMessage));
      return;
    }

    final mime = _sniffImageMime(bytes);
    if (mime == null) {
      emit(state.copyWith(error: 'Выберите изображение (JPEG, PNG или WebP)'));
      return;
    }

    final oldId = state.photoFileId;
    emit(state.copyWith(uploadingPhoto: true, clearError: true));
    try {
      final newId = await _setPhoto(
        _topicId,
        bytes: bytes,
        mime: mime,
        name: name,
      );
      if (newId != null) {
        await _avatars.put(newId, bytes);
      }
      if (oldId != null && oldId != newId) {
        await _avatars.remove(oldId);
      }
      emit(
        state.copyWith(
          uploadingPhoto: false,
          photoFileId: newId,
          clearPhotoFileId: newId == null,
        ),
      );
    } catch (e) {
      emit(state.copyWith(uploadingPhoto: false, error: _photoErrorMessage(e)));
    }
  }

  Future<void> removePhoto() async {
    if (state.busy || state.uploadingPhoto || !canManagePhoto) return;
    if (!_auth.isConnected) {
      emit(state.copyWith(error: _offlinePhotoMessage));
      return;
    }
    final oldId = state.photoFileId;
    emit(state.copyWith(uploadingPhoto: true, clearError: true));
    try {
      await _clearPhoto(_topicId);
      if (oldId != null) await _avatars.remove(oldId);
      emit(state.copyWith(uploadingPhoto: false, clearPhotoFileId: true));
    } catch (e) {
      emit(state.copyWith(uploadingPhoto: false, error: _photoErrorMessage(e)));
    }
  }

  Future<void> invite(String userId) async {
    if (state.busy) return;

    emit(state.copyWith(busy: true, clearError: true));
    try {
      await _invite(_topicId, userId);
      final members = await _listMembers(_topicId);
      emit(state.copyWith(members: members, busy: false));
    } catch (e) {
      emit(state.copyWith(busy: false, error: e.toString()));
    }
  }

  Future<void> kick(String userId) async {
    if (state.busy) return;

    emit(state.copyWith(busy: true, clearError: true));
    try {
      await _kick(_topicId, userId);
      final members = await _listMembers(_topicId);
      emit(state.copyWith(members: members, busy: false));
    } catch (e) {
      emit(state.copyWith(busy: false, error: e.toString()));
    }
  }

  Future<void> leave() async {
    if (state.busy) return;

    emit(state.copyWith(busy: true, clearError: true));
    try {
      await _leave(_topicId);
      emit(state.copyWith(busy: false, left: true));
    } catch (e) {
      emit(state.copyWith(busy: false, error: e.toString()));
    }
  }

  Future<void> deleteGroup() async {
    if (state.busy) return;

    emit(state.copyWith(busy: true, clearError: true));
    try {
      await _deleteGroup(_topicId);
      emit(state.copyWith(busy: false, left: true));
    } catch (e) {
      emit(state.copyWith(busy: false, error: e.toString()));
    }
  }

  String? _sniffImageMime(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    return null;
  }
}
