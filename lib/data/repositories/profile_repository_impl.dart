import 'dart:typed_data';

import 'package:voosu/core/errors/ctrl_messages.dart';
import 'package:voosu/data/data_sources/sdk/voosu_sdk_gateway.dart';
import 'package:voosu/domain/entities/user.dart';
import 'package:voosu/domain/repositories/profile_repository.dart';
import 'package:voosu_sdk/voosu_sdk.dart' as sdk;

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._sdk);

  final VooSuSdkGateway _sdk;

  sdk.VooSuSdk get _client => _sdk.client;

  Future<sdk.Me> _ensureMe() async {
    if (!_sdk.isConnected) {
      throw StateError('нет соединения с сервером');
    }

    final me = _client.getMe();
    if (!me.isOpen) {
      final ctrl = await me.open(me.startMetaQuery().build(), null);
      if (!CtrlMessages.isSuccess(ctrl.code)) {
        throw StateError(CtrlMessages.messageFor(ctrl.code));
      }
    }
    return me;
  }

  @override
  Future<User> getProfile() async {
    final me = await _ensureMe();
    return _userFromMe(me);
  }

  @override
  Future<User> updateProfileName({
    required String name,
    required String surname,
  }) async {
    final fn = name.trim();
    final ln = surname.trim();
    if (fn.isEmpty) {
      throw StateError('Введите имя');
    }
    if (fn.runes.length > 64 || ln.runes.length > 64) {
      throw StateError('Слишком длинное значение');
    }

    final me = await _ensureMe();
    final ctrl = await me.setMeta(
      sdk.SetParams(desc: sdk.ChatInfo(public: {'fn': fn, 'ln': ln})),
    );
    if (!CtrlMessages.isSuccess(ctrl.code)) {
      throw StateError(CtrlMessages.messageFor(ctrl.code));
    }

    return _userFromMe(me);
  }

  @override
  Future<User> updateUsername(String username) async {
    final un = username.trim().toLowerCase();
    if (un.isEmpty) {
      throw StateError('Введите имя пользователя');
    }

    if (!_isValidUsername(un)) {
      throw StateError('Имя пользователя: 3-32 символа, латиница, цифры и _');
    }

    final me = await _ensureMe();
    final ctrl = await me.setMeta(
      sdk.SetParams(desc: sdk.ChatInfo(public: {'un': un})),
    );
    if (!CtrlMessages.isSuccess(ctrl.code)) {
      throw StateError(
        ctrl.code == 400
            ? 'Имя пользователя недоступно или занято'
            : CtrlMessages.messageFor(ctrl.code),
      );
    }
    return _userFromMe(me);
  }

  @override
  Future<User> updatePhoto({
    required Uint8List bytes,
    required String mime,
    String name = '',
  }) async {
    final m = mime.trim().toLowerCase();
    if (!m.startsWith('image/')) {
      throw StateError('Выберите изображение (JPEG, PNG или WebP)');
    }

    final me = await _ensureMe();
    final uploaded = await _client.uploadFile(bytes, mime: m, name: name);
    final ctrl = await _client.setPhoto(uploaded.fileId) as sdk.CtrlMessage;
    if (!CtrlMessages.isSuccess(ctrl.code)) {
      throw StateError(CtrlMessages.messageFor(ctrl.code));
    }

    final user = _userFromMe(me);
    return user.photoFileId == uploaded.fileId
        ? user
        : _copyWithPhoto(user, uploaded.fileId);
  }

  @override
  Future<User> clearPhoto() async {
    final me = await _ensureMe();
    final ctrl = await _client.setPhoto(null) as sdk.CtrlMessage;
    if (!CtrlMessages.isSuccess(ctrl.code)) {
      throw StateError(CtrlMessages.messageFor(ctrl.code));
    }

    return _copyWithPhoto(_userFromMe(me), null);
  }

  User _copyWithPhoto(User user, String? fileId) {
    return User(
      id: user.id,
      name: user.name,
      surname: user.surname,
      username: user.username,
      photoFileId: fileId,
    );
  }

  User _userFromMe(sdk.Me me) {
    final public = me.public;
    return User(
      id: _sdk.userId ?? '',
      name: _field(public, 'fn'),
      surname: _field(public, 'ln'),
      username: _field(public, 'un'),
      photoFileId: _field(public, 'photo'),
    );
  }

  String? _field(dynamic public, String key) {
    if (public is Map && public[key] != null) {
      final value = public[key].toString().trim();
      return value.isEmpty ? null : value;
    }

    return null;
  }

  bool _isValidUsername(String value) {
    if (value.length < 3 || value.length > 32) {
      return false;
    }

    return RegExp(r'^[a-z0-9_]+$').hasMatch(value);
  }
}
