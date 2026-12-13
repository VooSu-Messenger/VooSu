import 'dart:async';
import 'dart:typed_data';

import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voosu/core/utils/public_name.dart';
import 'package:voosu/data/data_sources/sdk/voosu_sdk_gateway.dart';
import 'package:voosu/data/local/avatar_cache.dart';
import 'package:voosu/domain/entities/connection_status.dart';
import 'package:voosu/domain/entities/user.dart';
import 'package:voosu/domain/repositories/profile_repository.dart';

class OwnProfileSnapshot {
  const OwnProfileSnapshot({
    this.title = '',
    this.photoFileId,
    this.bytes,
    this.loading = true,
  });

  final String title;
  final String? photoFileId;
  final Uint8List? bytes;
  final bool loading;
}

class OwnProfileStore {
  OwnProfileStore(this._sdk, this._avatars, this._profile, this._prefs);

  static const _prefsPhotoKey = 'own_photo_file_id';
  static const _prefsTitleKey = 'own_profile_title';

  final VooSuSdkGateway _sdk;
  final AvatarCache _avatars;
  final ProfileRepository _profile;
  final SharedPreferences _prefs;

  final _subject = BehaviorSubject.seeded(const OwnProfileSnapshot());

  StreamSubscription<ConnectionStatus>? _connSub;
  StreamSubscription<dynamic>? _meDescSub;
  bool _started = false;
  Future<void>? _refreshJob;

  Stream<OwnProfileSnapshot> get changes => _subject.stream;
  OwnProfileSnapshot get current => _subject.value;

  void start() {
    if (_started) return;
    _started = true;
    unawaited(_hydrate());
    _connSub = _sdk.status.listen((status) {
      if (status == ConnectionStatus.connected && _sdk.isAuthorized) {
        _attachMe();
        unawaited(refresh());
      }
    });
    if (_sdk.isConnected && _sdk.isAuthorized) {
      _attachMe();
      unawaited(refresh());
    }
  }

  Future<void> refresh() {
    return _refreshJob ??= _doRefresh().whenComplete(() => _refreshJob = null);
  }

  Future<void> applyUser(User user, {Uint8List? bytes}) {
    return _commit(
      title: user.displayName,
      photoFileId: user.photoFileId,
      bytes: bytes,
    );
  }

  Future<void> clear() async {
    _meDescSub?.cancel();
    _meDescSub = null;
    await _prefs.remove(_prefsPhotoKey);
    await _prefs.remove(_prefsTitleKey);
    _emit(const OwnProfileSnapshot(loading: false));
  }

  void dispose() {
    _connSub?.cancel();
    _meDescSub?.cancel();
    _subject.close();
  }

  Future<void> _doRefresh() async {
    Object? lastError;
    for (var attempt = 0; attempt < 6; attempt++) {
      if (!_sdk.isConnected || !_sdk.isAuthorized) {
        return;
      }
      if (attempt > 0) {
        await Future<void>.delayed(Duration(milliseconds: 250 * attempt));
      }
      try {
        _attachMe();

        await _pullFromMePublic();
        final user = await _profile.getProfile();
        await applyUser(user);
        return;
      } catch (e) {
        lastError = e;
      }
    }
    if (lastError != null) {
      _emit(
        OwnProfileSnapshot(
          title: current.title,
          photoFileId: current.photoFileId,
          bytes: current.bytes,
          loading: false,
        ),
      );
    }
  }

  void _attachMe() {
    final me = _sdk.client.getMe();
    _meDescSub?.cancel();
    _meDescSub = me.onMetaDesc.listen((_) {
      unawaited(_pullFromMePublic());
    });
    unawaited(_pullFromMePublic());
  }

  Future<void> _pullFromMePublic() async {
    final public = _sdk.client.getMe().public;
    if (public is! Map) return;
    final title = titleFromPublic(public);
    final photo = photoFromPublic(public);
    final nextPhoto = photo ?? current.photoFileId;
    if (title.isEmpty && nextPhoto == null) return;
    if (title == current.title &&
        nextPhoto == current.photoFileId &&
        (nextPhoto == null || current.bytes != null)) {
      return;
    }
    await _commit(
      title: title.isNotEmpty ? title : current.title,
      photoFileId: nextPhoto,
    );
  }

  Future<void> _hydrate() async {
    final id = _prefs.getString(_prefsPhotoKey)?.trim();
    final title = _prefs.getString(_prefsTitleKey)?.trim() ?? '';
    final photoId = (id == null || id.isEmpty) ? null : id;
    final bytes = photoId == null
        ? null
        : (_avatars.peek(photoId) ?? await _avatars.get(photoId));
    _emit(
      OwnProfileSnapshot(
        title: title,
        photoFileId: photoId,
        bytes: bytes,
        loading: photoId != null && bytes == null,
      ),
    );
  }

  Future<void> _commit({
    required String title,
    required String? photoFileId,
    Uint8List? bytes,
  }) async {
    final cleanTitle = title.trim();
    final cleanId = photoFileId?.trim();
    final id = (cleanId == null || cleanId.isEmpty) ? null : cleanId;
    final cur = current;

    if (cleanTitle.isNotEmpty) {
      await _prefs.setString(_prefsTitleKey, cleanTitle);
    }
    if (id == null) {
      final old = cur.photoFileId;
      if (old != null && old.isNotEmpty) {
        await _avatars.remove(old);
      }
      await _prefs.remove(_prefsPhotoKey);
    } else {
      await _prefs.setString(_prefsPhotoKey, id);
      if (bytes != null && bytes.isNotEmpty) {
        await _avatars.put(id, bytes);
      }
    }

    final sameId = id != null && id == cur.photoFileId;
    final nextBytes = bytes != null && bytes.isNotEmpty
        ? bytes
        : (sameId ? cur.bytes ?? _avatars.peek(id) : null);

    _emit(
      OwnProfileSnapshot(
        title: cleanTitle.isNotEmpty ? cleanTitle : cur.title,
        photoFileId: id,
        bytes: nextBytes,
        loading: id != null && nextBytes == null,
      ),
    );

    if (id != null && nextBytes == null) {
      final loaded = await _avatars.get(id);
      if (current.photoFileId != id) return;
      _emit(
        OwnProfileSnapshot(
          title: current.title,
          photoFileId: id,
          bytes: loaded,
          loading: false,
        ),
      );
    }
  }

  void _emit(OwnProfileSnapshot next) {
    if (!_subject.isClosed) {
      _subject.add(next);
    }
  }
}
