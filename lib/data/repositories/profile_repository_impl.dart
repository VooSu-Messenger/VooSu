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
  Future<User> updateDisplayName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw StateError('Введите имя');
    }

    if (trimmed.runes.length > 64) {
      throw StateError('Имя слишком длинное');
    }

    final me = await _ensureMe();
    final ctrl = await me.setMeta(
      sdk.SetParams(desc: sdk.ChatInfo(public: {'fn': trimmed})),
    );
    if (!CtrlMessages.isSuccess(ctrl.code)) {
      throw StateError(
        ctrl.code == 400
            ? 'Имя недоступно или уже занято'
            : CtrlMessages.messageFor(ctrl.code),
      );
    }
    return _userFromMe(me);
  }

  User _userFromMe(sdk.Me me) {
    final fn = _publicFn(me.public);
    return User(id: _sdk.userId ?? '', displayName: fn, username: fn);
  }

  String? _publicFn(dynamic public) {
    if (public is Map && public['fn'] != null) {
      final value = public['fn'].toString().trim();
      return value.isEmpty ? null : value;
    }

    return null;
  }
}
