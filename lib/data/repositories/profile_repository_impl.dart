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
    required String firstName,
    required String lastName,
  }) async {
    final fn = firstName.trim();
    final ln = lastName.trim();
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

  User _userFromMe(sdk.Me me) {
    final public = me.public;
    return User(
      id: _sdk.userId ?? '',
      firstName: _field(public, 'fn'),
      lastName: _field(public, 'ln'),
      username: _field(public, 'un'),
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
