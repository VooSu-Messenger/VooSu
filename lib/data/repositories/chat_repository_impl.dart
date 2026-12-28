import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';
import 'package:voosu/core/errors/ctrl_guard.dart';
import 'package:voosu/core/utils/public_name.dart';
import 'package:voosu/data/data_sources/sdk/voosu_sdk_gateway.dart';
import 'package:voosu/data/local/avatar_cache.dart';
import 'package:voosu/data/local/local_message_database.dart';
import 'package:voosu/data/local/media_cache.dart';
import 'package:voosu/data/local/outbox_worker.dart';
import 'package:voosu/data/local/pending_upload_store.dart';
import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/entities/connection_status.dart';
import 'package:voosu/domain/entities/group_member.dart';
import 'package:voosu/domain/entities/message_attachment.dart';
import 'package:voosu/domain/entities/message_delivery_status.dart';
import 'package:voosu/domain/repositories/chat_repository.dart';
import 'package:voosu_sdk/voosu_sdk.dart' as sdk;

class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl(
    this._sdk,
    this._db,
    this._outbox,
    this._avatars,
    this._media,
    this._pendingUploads,
  ) {
    _connectionSub = _sdk.status.listen((status) {
      if (status == ConnectionStatus.connected) {
        unawaited(_onReconnected());
      }
    });
  }

  final VooSuSdkGateway _sdk;
  final LocalMessageDatabase _db;
  final OutboxWorker _outbox;
  final AvatarCache _avatars;
  final MediaCache _media;
  final PendingUploadStore _pendingUploads;
  final Set<String> _resumingUploads = {};
  final _uuid = const Uuid();

  sdk.Me? _me;
  StreamSubscription<ConnectionStatus>? _connectionSub;
  StreamSubscription<dynamic>? _meSubsUpdated;
  StreamSubscription<dynamic>? _meContactUpdate;
  bool _bootstrapping = false;
  final Map<String, bool> _onlineByTopic = {};
  final StreamController<void> _onlineTick = StreamController<void>.broadcast();

  sdk.VooSuSdk get _client => _sdk.client;

  static const int _syncPageSize = 100;

  Future<void> _onReconnected() async {
    try {
      await bootstrap();
      await _outbox.flush();
    } catch (_) {}
    unawaited(_avatars.retryPending());
    unawaited(_prefetchAvatarsFromDb());
    unawaited(_resumePendingUploads());
  }

  Future<void> _resumePendingUploads() async {
    for (final item in _pendingUploads.list()) {
      if (!_sdk.isConnected) return;
      if (_resumingUploads.contains(item.id)) continue;
      if (_pendingUploads.isStale(item)) {
        await _pendingUploads.remove(item.id);
        continue;
      }
      final bytes = await _pendingUploads.readBytes(item);
      if (bytes == null || bytes.isEmpty) {
        await _pendingUploads.remove(item.id);
        continue;
      }
      await _pendingUploads.bumpAttempts(item);
      try {
        await _sendAttachment(
          item.topicId,
          bytes: bytes,
          mime: item.mime,
          name: item.name,
          head: item.head,
          pending: item,
        );
      } catch (_) {
        //
      }
    }
  }

  Future<void> _prefetchAvatarsFromDb() async {
    try {
      final rows = await _db.allDialogs();
      await _avatars.prefetch([
        for (final r in rows)
          if (r.photoFileId.trim().isNotEmpty) r.photoFileId,
      ]);
    } catch (_) {}
  }

  int _serverSeqOf(int? seq) {
    final value = seq ?? 0;
    return value > 0 && value < kLocalSeqId ? value : 0;
  }

  Future<int> _targetServerSeq(String topicId) async {
    final dialog = await _db.dialogById(topicId);
    final fromDb = _serverSeqOf(dialog?.lastSeq);
    if (fromDb > 0) return fromDb;

    final me = _me;
    if (me != null) {
      for (final c in me.dialogs) {
        if (c.topic == topicId) {
          return _serverSeqOf(c.seq);
        }
      }
    }
    return 0;
  }

  Future<void> _catchUpKnownTopics() async {
    if (!_sdk.isConnected) {
      return;
    }
    final dialogs = await _db.allDialogs();

    dialogs.sort((a, b) {
      final at = a.touched ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bt = b.touched ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bt.compareTo(at);
    });

    final deadline = DateTime.now().add(const Duration(seconds: 45));
    for (final d in dialogs) {
      if (DateTime.now().isAfter(deadline) || !_sdk.isConnected) {
        break;
      }
      try {
        final localMax = await _db.maxServerSeq(d.topicId);
        final target = await _targetServerSeq(d.topicId);
        final hasOutbox = await _db
            .pendingOutbox(topicId: d.topicId)
            .then((v) => v.isNotEmpty);
        if (target > localMax || hasOutbox) {
          await _syncTopic(d.topicId);
        }
      } catch (_) {}
    }
  }

  Future<String> _resolveTopicId(String topicId) async {
    final topic = _client.getChat(topicId);
    if (!topic.isOpen) {
      final ctrl = await topic.open(topic.startMetaQuery().build(), null);
      ensureCtrlSuccess(ctrl.code);
    }
    final resolved = topic.name ?? topicId;
    if (resolved != topicId) {
      await _db.remapTopicId(topicId, resolved);
    }
    return resolved;
  }

  Future<void> _syncTopic(String topicId) async {
    if (!_sdk.isConnected) return;
    final resolvedId = await _resolveTopicId(topicId);
    try {
      await _sdk.ensureE2eReady();
      await _client.prepareTopicE2e(resolvedId);
    } catch (_) {}
    final topic = _client.getChat(resolvedId);

    await _outbox.flushTopic(resolvedId);

    var target = await _targetServerSeq(resolvedId);
    if (target <= 0) {
      target = topic.maxSeq;
    }
    if (target <= 0) {
      final since = await _db.maxServerSeq(resolvedId);
      await topic.syncFrom(sinceSeq: since, limit: _syncPageSize);
      await topic.fillGaps(limit: _syncPageSize);
      await _persistSdkMessages(resolvedId, topic.messages);
      return;
    }

    var since = await _db.maxServerSeq(resolvedId);
    var guard = 0;
    final deadline = DateTime.now().add(const Duration(seconds: 8));
    while (since < target && guard < 40) {
      if (DateTime.now().isAfter(deadline) || !_sdk.isConnected) {
        break;
      }
      guard++;
      final sdkBefore = topic.maxSeq;
      await topic.syncFrom(sinceSeq: since, limit: _syncPageSize);
      await topic.fillGaps(limit: _syncPageSize);
      final page = topic.messages
          .where((m) => (m.seq ?? 0) > since && (m.hi == null || m.hi == 0))
          .toList(growable: false);
      await _persistSdkMessages(
        resolvedId,
        page.isEmpty ? topic.messages : page,
      );

      final next = await _db.maxServerSeq(resolvedId);
      final sdkGrew = topic.maxSeq > sdkBefore;
      final pageShort = topic.maxSeq - sdkBefore < _syncPageSize;

      if (next > since) {
        since = next;
      } else if (sdkGrew) {
        since = topic.maxSeq;
      } else {
        break;
      }

      if (pageShort && since >= target) {
        break;
      }
      if (pageShort && !sdkGrew) {
        break;
      }
    }
  }

  void _detachMeLive() {
    _meSubsUpdated?.cancel();
    _meContactUpdate?.cancel();
    _meSubsUpdated = null;
    _meContactUpdate = null;
  }

  void _syncOnlineFromMe(sdk.Me me) {
    for (final d in me.dialogs) {
      final topicId = d.topic;
      if (topicId == null || topicId.isEmpty || topicId.startsWith('grp')) {
        continue;
      }
      _setOnline(topicId, d.online == true);
    }
  }

  void _setOnline(String topicId, bool online) {
    if (_onlineByTopic[topicId] == online) {
      return;
    }
    _onlineByTopic[topicId] = online;
    if (!_onlineTick.isClosed) {
      _onlineTick.add(null);
    }
  }

  void _attachMeLive(sdk.Me me) {
    _detachMeLive();
    void onLive() {
      unawaited(_persistDialogs(me.dialogs));
    }

    _meSubsUpdated = me.onSubsUpdated.listen((_) {
      _syncOnlineFromMe(me);
      onLive();
    });
    _meContactUpdate = me.onContactUpdate.listen((event) {
      final topicId = event.contact.topic;
      if (event.what == 'gone') {
        if (topicId != null && topicId.isNotEmpty) {
          _onlineByTopic.remove(topicId);
          if (!_onlineTick.isClosed) {
            _onlineTick.add(null);
          }
          unawaited(_db.deleteDialogAndMessages(topicId));
        }
        return;
      }
      if ((event.what == 'on' || event.what == 'off') &&
          topicId != null &&
          topicId.isNotEmpty) {
        _setOnline(topicId, event.what == 'on');
        if (event.what == 'off' && !topicId.startsWith('grp')) {
          final seenAt = event.contact.lastSeen ?? DateTime.now();
          unawaited(_db.updateDialogLastSeen(topicId, seenAt));
        }
        return;
      }
      onLive();
    });
  }

  Future<void> _waitMeContacts(sdk.Me me) async {
    if (me.dialogs.isNotEmpty) return;

    final ready = Completer<void>();
    final sub = me.onSubsUpdated.listen((_) {
      if (!ready.isCompleted) ready.complete();
    });
    final poll = Timer.periodic(const Duration(milliseconds: 40), (_) {
      if (me.dialogs.isNotEmpty && !ready.isCompleted) {
        ready.complete();
      }
    });
    try {
      await ready.future.timeout(const Duration(seconds: 3));
    } on TimeoutException {
      //
    } finally {
      await sub.cancel();
      poll.cancel();
    }
  }

  @override
  Future<void> clearLocal() async {
    _detachMeLive();
    _me = null;
    _onlineByTopic.clear();
    _outbox.stop();
    await _db.clearAll();
    await _media.clearAll();
  }

  void dispose() {
    _connectionSub?.cancel();
    _detachMeLive();
    _outbox.stop();
    _onlineTick.close();
  }

  @override
  Future<void> bootstrap() async {
    if (!_sdk.isConnected || _bootstrapping) {
      return;
    }
    _bootstrapping = true;
    try {
      await _sdk.ensureE2eReady();
      final me = _client.getMe();
      final waiting = _waitMeContacts(me);
      if (!me.isOpen) {
        await me.open(me.startMetaQuery().build(), null);
      }
      await waiting;

      _me = me;
      await _persistDialogs(me.dialogs);
      _syncOnlineFromMe(me);
      _attachMeLive(me);
      _outbox.start();
      await _catchUpKnownTopics();
    } finally {
      _bootstrapping = false;
    }
  }

  @override
  Stream<List<Chat>> watchChatList() {
    return Stream<List<Chat>>.multi((controller) async {
      final subscriptions = <StreamSubscription<dynamic>>[];
      List<DialogRow> lastRows = const [];

      void emitFromDb(List<DialogRow> rows) {
        lastRows = rows;
        if (!controller.isClosed) {
          controller.add(_mapDialogRows(rows));
        }
      }

      subscriptions.add(_db.watchDialogs().listen(emitFromDb));
      subscriptions.add(
        _onlineTick.stream.listen((_) {
          if (!controller.isClosed) {
            controller.add(_mapDialogRows(lastRows));
          }
        }),
      );

      unawaited(_prefetchAvatarsFromDb());
      try {
        await bootstrap();
      } catch (_) {}

      controller.onCancel = () {
        for (final sub in subscriptions) {
          sub.cancel();
        }
      };
    });
  }

  @override
  Future<void> openChat(String topicId) async {
    if (!_sdk.isConnected) {
      return;
    }
    await _syncTopic(topicId);
    await _markChatRead(topicId);
  }

  @override
  Future<String> createGroupChat(String title) async {
    final name = title.trim();
    if (name.isEmpty) {
      throw ArgumentError('empty group title');
    }

    if (!_sdk.isConnected) {
      throw StateError('offline');
    }

    await _sdk.ensureE2eReady();
    final chat = _client.createGroupChat();
    final ctrl = await chat.open(
      sdk.GetQuery(),
      sdk.SetParams(desc: sdk.ChatInfo(public: <String, dynamic>{'fn': name})),
    );
    ensureCtrlSuccess(ctrl.code ?? 500);

    final topicId = chat.name ?? ctrl.topic;
    if (topicId == null || topicId.isEmpty) {
      throw StateError('group topic missing');
    }

    await _db.upsertDialog(
      topicId: topicId,
      title: name,
      touched: ctrl.ts ?? DateTime.now(),
      unread: 0,
    );
    return topicId;
  }

  @override
  Future<void> leaveChat(String topicId) async {
    final resolved = _client.getChat(topicId).name ?? topicId;
    if (_sdk.isConnected) {
      try {
        final topic = _client.getChat(resolved);
        if (topic.isOpen || resolved.startsWith('grp')) {
          await topic.close(true);
        }
      } catch (_) {}
    }
    await _db.deleteDialogAndMessages(resolved);
    if (topicId != resolved) {
      await _db.deleteDialogAndMessages(topicId);
    }
  }

  @override
  Future<void> deleteLocalDialog(String topicId) async {
    final resolved = _client.getChat(topicId).name ?? topicId;
    await _db.deleteDialogAndMessages(resolved);
    if (topicId != resolved) {
      await _db.deleteDialogAndMessages(topicId);
    }
  }

  Future<sdk.Chat> _ensureGroupOpen(String topicId) async {
    if (!_sdk.isConnected) {
      throw StateError('offline');
    }
    final topic = _client.getChat(topicId);
    if (!topic.isOpen) {
      final ctrl = await topic.open(topic.startMetaQuery().build(), null);
      ensureCtrlSuccess(ctrl.code);
    }
    return topic;
  }

  int? _ctrlCode(dynamic response) {
    if (response is sdk.CtrlMessage) {
      return response.code;
    }
    return null;
  }

  @override
  Future<List<GroupMember>> listGroupMembers(String topicId) async {
    final topic = await _ensureGroupOpen(topicId);
    final ctrl = await topic.getMeta(
      topic.startMetaQuery().withLaterSub(100).build(),
    );
    final code = _ctrlCode(ctrl);
    ensureCtrlSuccess(code);

    final members = <GroupMember>[];
    for (final entry in topic.subscribers.entries) {
      final userId = entry.key;
      final dialog = entry.value;
      if (userId.isEmpty) continue;
      final public = dialog.public;
      String? username;
      if (public is Map) {
        final un = public['un']?.toString().trim();
        if (un != null && un.isNotEmpty) username = un;
      }
      final mode = dialog.acs?.jsonHelper()['mode'] ?? '';
      members.add(
        GroupMember(
          userId: userId,
          title: titleFromPublic(public, fallback: userId),
          acsMode: mode,
          username: username,
          photoFileId: photoFromPublic(public),
        ),
      );
    }
    members.sort((a, b) {
      final roleCmp = (b.isOwner ? 1 : 0).compareTo(a.isOwner ? 1 : 0);
      if (roleCmp != 0) return roleCmp;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return members;
  }

  @override
  Future<String?> groupPhotoFileId(String topicId) async {
    final row = await _db.dialogById(topicId);
    final fromDb = row?.photoFileId.trim();
    if (fromDb != null && fromDb.isNotEmpty) {
      return fromDb;
    }
    final topic = _client.getChat(topicId);
    return photoFromPublic(topic.public);
  }

  @override
  Future<String?> setGroupPhoto(
    String topicId, {
    required Uint8List bytes,
    required String mime,
    String name = '',
  }) async {
    final m = mime.trim().toLowerCase();
    if (!m.startsWith('image/')) {
      throw StateError('Выберите изображение (JPEG, PNG или WebP)');
    }
    final topic = await _ensureGroupOpen(topicId);
    final uploaded = await _client.uploadFile(bytes, mime: m, name: name);
    final ctrl = await topic.setPhoto(uploaded.fileId);
    ensureCtrlSuccess(ctrl.code);
    final photoId = photoFromPublic(topic.public) ?? uploaded.fileId;
    final existing = await _db.dialogById(topic.name ?? topicId);
    await _db.upsertDialog(
      topicId: topic.name ?? topicId,
      title: existing?.title ?? '',
      photoFileId: photoId,
    );
    return photoId;
  }

  @override
  Future<void> clearGroupPhoto(String topicId) async {
    final topic = await _ensureGroupOpen(topicId);
    final ctrl = await topic.setPhoto(null);
    ensureCtrlSuccess(ctrl.code);
    final existing = await _db.dialogById(topic.name ?? topicId);
    await _db.upsertDialog(
      topicId: topic.name ?? topicId,
      title: existing?.title ?? '',
      clearPhotoFileId: true,
    );
  }

  @override
  Future<void> inviteToGroup(String topicId, String userId) async {
    final topic = await _ensureGroupOpen(topicId);
    final ctrl = await topic.invite(userId, 'JRWP');
    ensureCtrlSuccess(ctrl.code);
    try {
      await _client.prepareTopicE2e(topic.name ?? topicId);
    } catch (_) {}
  }

  @override
  Future<void> kickGroupMember(String topicId, String userId) async {
    await _ensureGroupOpen(topicId);
    final code = _ctrlCode(await _client.removeChatMember(topicId, userId));
    ensureCtrlSuccess(code);
    try {
      final resolved = _client.getChat(topicId).name ?? topicId;
      await _client.rekeyTopicE2e(resolved);
    } catch (_) {}
  }

  @override
  Future<void> deleteGroup(String topicId) async {
    await _ensureGroupOpen(topicId);
    final code = _ctrlCode(await _client.deleteChat(topicId, true));
    ensureCtrlSuccess(code);
    final resolved = _client.getChat(topicId).name ?? topicId;
    await _db.deleteDialogAndMessages(resolved);
    if (topicId != resolved) {
      await _db.deleteDialogAndMessages(topicId);
    }
  }

  Future<void> _markChatRead(String topicId) async {
    final resolved = _client.getChat(topicId).name ?? topicId;
    if (_sdk.isConnected) {
      try {
        final topic = _client.getChat(resolved);
        if (topic.isOpen) {
          topic.noteRead(null);
        }
      } catch (_) {}
    }
    await _db.markDialogRead(resolved);
    if (topicId != resolved) {
      await _db.markDialogRead(topicId);
    }
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String topicId) {
    return Stream<List<ChatMessage>>.multi((controller) async {
      var watchId = topicId;

      void emitRows(List<MessageRow> rows) {
        if (!controller.isClosed) {
          controller.add(_mapMessageRows(rows));
        }
      }

      StreamSubscription<List<MessageRow>>? dbSub;
      void bindDb(String id) {
        dbSub?.cancel();
        watchId = id;
        dbSub = _db.watchMessages(id).listen(emitRows);
      }

      bindDb(topicId);

      StreamSubscription<dynamic>? liveSub;
      StreamSubscription<dynamic>? delSub;

      Future<void> attachLive() async {
        await liveSub?.cancel();
        await delSub?.cancel();
        if (!_sdk.isConnected) return;
        await openChat(topicId);
        final resolved = await _resolveTopicId(topicId);
        if (resolved != watchId) {
          bindDb(resolved);
          emitRows(await _db.messagesForTopic(resolved));
        }
        final topic = _client.getChat(resolved);
        liveSub = topic.onNewMessage.listen((data) {
          if (data == null) return;
          unawaited(_persistSdkMessages(resolved, [data]));
        });
        delSub = topic.onUserStatus.listen((pres) {
          if (pres.what != 'del') return;
          final seqs = _expandDelSeq(pres.delseq);
          if (seqs.isEmpty) return;
          unawaited(_db.deleteMessagesBySeq(resolved, seqs));
        });
      }

      try {
        await attachLive();
      } catch (_) {}

      final statusSub = _sdk.status.listen((status) {
        if (status == ConnectionStatus.connected) {
          unawaited(attachLive().catchError((_) {}));
        }
      });

      controller.onCancel = () {
        liveSub?.cancel();
        delSub?.cancel();
        dbSub?.cancel();
        statusSub.cancel();
      };
    });
  }

  List<int> _expandDelSeq(List<sdk.DeleteTransactionRange>? ranges) {
    if (ranges == null || ranges.isEmpty) return const [];
    const maxSeqs = 500;
    final seqs = <int>[];
    for (final r in ranges) {
      if (seqs.length >= maxSeqs) break;
      final low = r.low;
      if (low == null || low <= 0) continue;
      final hi = r.hi;
      if (hi == null || hi == 0) {
        seqs.add(low);
        continue;
      }
      final end = hi > low + maxSeqs ? low + maxSeqs : hi;
      for (var i = low; i < end && seqs.length < maxSeqs; i++) {
        seqs.add(i);
      }
    }
    return seqs;
  }

  @override
  Stream<bool> watchPeerOnline(String topicId) {
    return Stream<bool>.multi((controller) {
      void emit() {
        if (!controller.isClosed) {
          controller.add(_onlineByTopic[topicId] == true);
        }
      }

      emit();
      final sub = _onlineTick.stream.listen((_) => emit());
      controller.onCancel = () => sub.cancel();
    });
  }

  @override
  Stream<void> watchTyping(String topicId) {
    return Stream<void>.multi((controller) async {
      StreamSubscription<dynamic>? actionSub;
      StreamSubscription<dynamic>? statusSub;

      Future<void> attach() async {
        await actionSub?.cancel();
        if (!_sdk.isConnected) return;
        try {
          await openChat(topicId);
        } catch (_) {
          return;
        }
        final resolved = _client.getChat(topicId).name ?? topicId;
        final topic = _client.getChat(resolved);
        actionSub = topic.onChatAction.listen((info) {
          if (info.what == 'kp' && !controller.isClosed) {
            controller.add(null);
          }
        });
      }

      try {
        await attach();
      } catch (_) {}

      statusSub = _sdk.status.listen((status) {
        if (status == ConnectionStatus.connected) {
          unawaited(attach());
        }
      });

      controller.onCancel = () {
        actionSub?.cancel();
        statusSub?.cancel();
      };
    });
  }

  @override
  Future<void> sendTyping(String topicId) async {
    if (!_sdk.isConnected) return;
    try {
      await openChat(topicId);
      final resolved = _client.getChat(topicId).name ?? topicId;
      _client.sendChatAction(resolved);
    } catch (_) {}
  }

  @override
  Future<void> deleteMessage(String topicId, int seq) async {
    if (seq <= 0) return;
    await openChat(topicId);
    final resolved = _client.getChat(topicId).name ?? topicId;
    final topic = _client.getChat(resolved);
    final ctrl = await topic.deleteMessagesList([seq], true);
    ensureCtrlSuccess(ctrl.code);
    await _db.deleteMessagesBySeq(resolved, [seq]);
    if (topicId != resolved) {
      await _db.deleteMessagesBySeq(topicId, [seq]);
    }
  }

  @override
  Future<void> sendMessage(
    String topicId,
    String text, {
    Map<String, dynamic>? head,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await _queueOutgoing(
      topicId: topicId,
      payload: {'text': trimmed},
      preview: trimmed,
      head: head,
    );
  }

  @override
  Future<void> forwardMessage(
    String fromTopicId,
    int seq,
    List<String> toTopicIds,
  ) async {
    if (seq <= 0 || seq >= kLocalSeqId) {
      throw StateError('Сообщение нельзя переслать');
    }
    final dests = <String>[];
    final seen = <String>{};
    for (final id in toTopicIds) {
      final topicId = id.trim();
      if (topicId.isEmpty || !seen.add(topicId)) continue;
      dests.add(topicId);
    }
    if (dests.isEmpty) return;

    var sourceTopic = fromTopicId;
    if (_sdk.isConnected) {
      try {
        sourceTopic = await _resolveTopicId(fromTopicId);
      } catch (_) {
        sourceTopic = fromTopicId;
      }
    }

    final row =
        await _db.messageByTopicSeq(sourceTopic, seq) ??
        (sourceTopic == fromTopicId
            ? null
            : await _db.messageByTopicSeq(fromTopicId, seq));
    if (row == null) {
      throw StateError('Сообщение не найдено');
    }

    final payload = _forwardPayload(row);
    final preview = _messageText(payload);
    final contentJson = MessageAttachment.fromContent(payload) != null
        ? jsonEncode(payload)
        : '';
    final head = await _forwardHead(row, sourceTopic);

    Object? lastError;
    var sent = 0;
    for (final dest in dests) {
      try {
        await _queueOutgoing(
          topicId: dest,
          payload: payload,
          preview: preview,
          head: head,
          contentJson: contentJson,
        );
        sent += 1;
      } catch (e) {
        lastError = e;
      }
    }
    if (sent == 0) {
      throw lastError ?? StateError('Не удалось переслать');
    }
    if (lastError != null && sent < dests.length) {
      throw StateError('Переслано не во все чаты');
    }
  }

  Future<void> _queueOutgoing({
    required String topicId,
    required Map<String, dynamic> payload,
    required String preview,
    Map<String, dynamic>? head,
    String contentJson = '',
  }) async {
    var canonical = topicId;
    if (_sdk.isConnected) {
      try {
        canonical = await _resolveTopicId(topicId);
      } catch (_) {
        canonical = topicId;
      }
    }

    final clientId = _uuid.v4();
    final localSeq = await _db.nextLocalSeq(canonical);
    final now = DateTime.now();
    final fromUserId = _sdk.userId ?? '';
    final payloadJson = jsonEncode(payload);

    await _db.insertQueuedMessage(
      clientId: clientId,
      topicId: canonical,
      seq: localSeq,
      text: preview,
      fromUserId: fromUserId,
      sentAt: now,
      payloadJson: payloadJson,
      headJson: _encodeHead(head),
      contentJson: contentJson,
    );

    await _db.updateDialogPreview(
      topicId: canonical,
      preview: preview,
      isMine: true,
      seq: localSeq,
      touched: now,
    );

    if (_sdk.isConnected) {
      await _outbox.flushTopic(canonical);
    }
  }

  Map<String, dynamic> _forwardPayload(MessageRow row) {
    if (row.contentJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(row.contentJson);
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }
    final text = row.body.trim();
    if (text.isEmpty) {
      throw StateError('Пустое сообщение нельзя переслать');
    }
    return {'text': text};
  }

  Future<Map<String, dynamic>> _forwardHead(
    MessageRow row,
    String sourceTopic,
  ) async {
    final existing = _decodeHead(row.headJson);
    final source = ChatMessage(
      seq: row.seq,
      text: row.body,
      fromUserId: row.fromUserId,
      isMine: row.isMine,
      head: existing,
    );
    var from = source.forwardFrom ?? row.fromUserId.trim();
    if (from.isEmpty) from = row.fromUserId;
    var name = source.forwardName ?? '';
    if (name.isEmpty) {
      name = await _displayNameForUser(from, sourceTopic);
    }
    if (name.length > 128) {
      name = name.substring(0, 128);
    }
    return {
      ChatMessage.headForwardKey: {
        'from': from,
        if (name.isNotEmpty && name != from) 'name': name,
      },
    };
  }

  Future<String> _displayNameForUser(String userId, String sourceTopic) async {
    if (userId.isEmpty) return '';
    if (userId == (_sdk.userId ?? '')) {
      final own = titleFromPublic(_me?.public);
      if (own.isNotEmpty) return own;
    }
    if (sourceTopic.startsWith('grp')) {
      if (_sdk.isConnected) {
        try {
          final members = await listGroupMembers(sourceTopic);
          for (final member in members) {
            if (member.userId == userId) {
              final title = member.title.trim();
              if (title.isNotEmpty) return title;
            }
          }
        } catch (_) {}
      }
    } else if (userId != (_sdk.userId ?? '')) {
      final dialog = await _db.dialogById(sourceTopic);
      final title = dialog?.title.trim() ?? '';
      if (title.isNotEmpty) return title;
    }
    return userId;
  }

  @override
  Future<void> sendAttachment(
    String topicId, {
    required Uint8List bytes,
    required String mime,
    String name = '',
    Map<String, dynamic>? head,
    void Function(double fraction)? onProgress,
  }) async {
    if (bytes.isEmpty) return;
    if (!_sdk.isConnected) {
      throw StateError('Нет соединения: вложение нельзя отправить офлайн');
    }
    return _sendAttachment(
      topicId,
      bytes: bytes,
      mime: mime,
      name: name,
      head: head,
      onProgress: onProgress,
    );
  }

  Future<void> _sendAttachment(
    String topicId, {
    required Uint8List bytes,
    required String mime,
    String name = '',
    Map<String, dynamic>? head,
    void Function(double fraction)? onProgress,
    PendingUpload? pending,
  }) async {
    if (pending != null && !_resumingUploads.add(pending.id)) return;
    String? inFlightId = pending?.id;
    try {
      final entry =
          pending ??
          await _pendingUploads.add(
            id: _uuid.v4(),
            topicId: topicId,
            fingerprint: 'app:${_uuid.v4()}',
            bytes: bytes,
            mime: mime.trim().toLowerCase(),
            name: name,
            head: head,
          );
      if (pending == null && entry != null) {
        inFlightId = entry.id;
        _resumingUploads.add(entry.id);
      }
      await _uploadAndPublish(
        topicId,
        bytes: bytes,
        mime: mime,
        name: name,
        head: head,
        onProgress: onProgress,
        fingerprint: entry?.fingerprint,
      );
      if (entry != null) await _pendingUploads.remove(entry.id);
    } finally {
      if (inFlightId != null) _resumingUploads.remove(inFlightId);
    }
  }

  Future<void> _uploadAndPublish(
    String topicId, {
    required Uint8List bytes,
    required String mime,
    required String name,
    Map<String, dynamic>? head,
    void Function(double fraction)? onProgress,
    String? fingerprint,
  }) async {
    final canonical = await _resolveTopicId(topicId);
    final topic = _client.getChat(canonical);
    final mimeType = mime.trim().toLowerCase();
    final uploaded = await _client.uploadFile(
      bytes,
      mime: mimeType,
      name: name,
      fingerprint: fingerprint,
      onProgress: (p) => onProgress?.call(p.fraction),
    );
    final wire =
        (mimeType.startsWith('image/')
                ? sdk.MessageContent.imageFrom(uploaded)
                : mimeType.startsWith('video/')
                ? sdk.MessageContent.videoFrom(uploaded)
                : sdk.MessageContent.fileFrom(uploaded))
            .toWire();

    final ctrl = await topic.sendMessage(
      wire,
      head: (head == null || head.isEmpty) ? null : head,
    );
    ensureCtrlSuccess(ctrl?.code);

    unawaited(_media.put(uploaded.fileId, bytes));

    final seqRaw = ctrl?.params is Map ? ctrl!.params['seq'] : null;
    final serverSeq = seqRaw is int
        ? seqRaw
        : int.tryParse(seqRaw?.toString() ?? '');
    if (serverSeq == null) return;

    final attachment = MessageAttachment.fromContent(wire);
    final label = attachment?.previewLabel ?? uploaded.name;
    await _db.applyServerMessage(
      topicId: canonical,
      serverSeq: serverSeq,
      text: label,
      fromUserId: _sdk.userId ?? '',
      isMine: true,
      sentAt: ctrl?.ts ?? DateTime.now(),
      headJson: _encodeHead(head),
      contentJson: jsonEncode(wire),
    );
    await _db.updateDialogPreview(
      topicId: canonical,
      preview: label,
      isMine: true,
      seq: serverSeq,
      touched: ctrl?.ts ?? DateTime.now(),
    );
  }

  @override
  Future<void> setDialogPrefs(
    String topicId, {
    bool? muted,
    bool? pinned,
    bool? archived,
  }) async {
    if (muted == null && pinned == null && archived == null) return;
    if (!_sdk.isConnected) {
      throw StateError('Нет соединения с сервером');
    }

    final resolved = _client.getChat(topicId).name ?? topicId;
    final before = await _db.dialogById(resolved);

    await _db.updateDialogPrefs(
      resolved,
      muted: muted,
      pinned: pinned,
      archived: archived,
    );
    try {
      final ctrl = await _client
          .getChat(resolved)
          .setPrefs(muted: muted, pinned: pinned, archived: archived);
      ensureCtrlSuccess(ctrl.code);
      _patchMeDialogPrefs(resolved, muted, pinned, archived);
    } catch (_) {
      if (before != null) {
        await _db.updateDialogPrefs(
          resolved,
          muted: muted != null ? before.muted : null,
          pinned: pinned != null ? before.pinned : null,
          archived: archived != null ? before.archived : null,
        );
      }
      rethrow;
    }
  }

  void _patchMeDialogPrefs(
    String topicId,
    bool? muted,
    bool? pinned,
    bool? archived,
  ) {
    try {
      final me = _me ?? _client.getMe();
      me.processMetaSub([
        sdk.Dialog(
          topic: topicId,
          private: sdk.DialogPrefs.toPrivatePatch(
            muted: muted,
            pinned: pinned,
            archived: archived,
          ),
        ),
      ]);
    } catch (_) {}
  }

  @override
  Stream<DateTime?> watchPeerLastSeen(String topicId) {
    return _db.watchDialog(topicId).map((row) => row?.lastSeenAt).distinct();
  }

  @override
  Stream<List<ChatMessage>> watchMediaMessages(String topicId) {
    return _db.watchMediaMessages(topicId).map(_mapMessageRows);
  }

  @override
  Future<bool> isTopicMuted(String topicId) async {
    final row = await _db.dialogById(topicId);
    return row?.muted ?? false;
  }

  String _encodeHead(Map<String, dynamic>? head) {
    if (head == null || head.isEmpty) return '';
    return jsonEncode(head);
  }

  Map<String, dynamic>? _decodeHead(String raw) {
    if (raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  @override
  Future<bool> loadEarlierMessages(String topicId, {int limit = 50}) async {
    if (!_sdk.isConnected) {
      return false;
    }

    final resolved = await _resolveTopicId(topicId);
    final topic = _client.getChat(resolved);
    if (!topic.isOpen) {
      await openChat(resolved);
    }

    if (topic.noEarlierMsgs) {
      return false;
    }

    await topic.loadHistory(limit, false);
    await _persistSdkMessages(resolved, topic.messages);
    return !topic.noEarlierMsgs;
  }

  Future<void> _persistDialogs(List<sdk.Dialog> contacts) async {
    final userId = _sdk.userId ?? '';
    final photoIds = <String>{};
    for (final c in contacts) {
      final topicId = c.topic;
      if (topicId == null || topicId.isEmpty) continue;

      final title = _topicTitle(topicId, c.public);
      String? username;
      final public = c.public;
      if (public is Map) {
        final un = public['un']?.toString().trim();
        if (un != null && un.isNotEmpty) username = un;
      }

      var photoFileId = photoFromPublic(public);
      if (photoFileId == null || photoFileId.isEmpty) {
        try {
          photoFileId = photoFromPublic(_client.getChat(topicId).public);
        } catch (_) {}
      }
      final clearPhoto =
          hasExplicitPhoto(public) &&
          public is Map &&
          public['photo']?.toString() == '\u2421';
      final existing = await _db.dialogById(topicId);
      final serverSeq = _serverSeqOf(c.seq);
      final priorServerSeq = _serverSeqOf(existing?.lastSeq);
      final mergedSeq = serverSeq > priorServerSeq ? serverSeq : priorServerSeq;
      final top = c.lastMessage;
      String? serverPreview = c.lastMessagePreview;
      var serverIsMine = false;
      var acceptTop = false;
      if (top != null) {
        final topSeq = top.seq ?? 0;
        acceptTop =
            topSeq > 0 && topSeq < kLocalSeqId && topSeq >= priorServerSeq;
        if (acceptTop) {
          final text = _messageText(top.content);
          final from = top.from ?? '';
          serverIsMine = from == userId;
          if (MessageAttachment.fromContent(top.content) != null) {
            serverPreview = text;
          }
          serverPreview ??= text.isEmpty ? null : text;
        }
      }

      final useServerPreview =
          acceptTop &&
          serverPreview != null &&
          serverPreview.isNotEmpty &&
          (existing == null ||
              existing.lastPreview.isEmpty ||
              serverSeq >= priorServerSeq);

      final unread = c.unread;
      final nextPhoto =
          photoFileId ??
          (clearPhoto
              ? null
              : (existing?.photoFileId.trim().isNotEmpty == true
                    ? existing!.photoFileId
                    : null));
      await _db.upsertDialog(
        topicId: topicId,
        title: title,
        username: username ?? existing?.username,
        photoFileId: photoFileId,
        clearPhotoFileId: clearPhoto,
        touched: c.touched ?? c.updated ?? existing?.touched,
        lastSeq: mergedSeq == 0 ? existing?.lastSeq : mergedSeq,
        lastPreview: useServerPreview ? serverPreview : existing?.lastPreview,
        lastFromMine: useServerPreview ? serverIsMine : existing?.lastFromMine,
        unread: unread,
        muted: c.private is Map ? c.isMuted : null,
        pinned: c.private is Map ? c.isPinned : null,
        archived: c.private is Map ? c.isArchived : null,
        lastSeenAt: topicId.startsWith('grp') ? null : c.lastSeen,
      );
      if (nextPhoto != null && nextPhoto.isNotEmpty) {
        photoIds.add(nextPhoto);
      }
    }
    if (photoIds.isNotEmpty) {
      unawaited(_avatars.prefetch(photoIds));
    }
  }

  Future<void> _persistSdkMessages(
    String topicId,
    List<sdk.DataMessage> messages,
  ) async {
    final userId = _sdk.userId ?? '';
    for (final m in messages) {
      if (m.content == null || m.seq == null || (m.hi != null && m.hi != 0)) {
        continue;
      }
      if (m.seq! >= kLocalSeqId) continue;

      final text = _messageText(m.content);
      final from = m.from ?? '';
      final isMine = from == userId || (from.isEmpty && userId.isNotEmpty);
      final hasAttachment = MessageAttachment.fromContent(m.content) != null;

      await _db.applyServerMessage(
        topicId: topicId,
        serverSeq: m.seq!,
        text: text,
        fromUserId: from.isEmpty ? userId : from,
        isMine: isMine,
        sentAt: m.ts,
        headJson: _encodeHead(m.head),
        contentJson: hasAttachment ? jsonEncode(m.content) : '',
      );
    }

    await _refreshPreview(topicId);
  }

  Future<void> _refreshPreview(String topicId) async {
    final last = await _db.latestMessage(topicId);
    if (last == null) return;
    final existing = await _db.dialogById(topicId);
    await _db.updateDialogPreview(
      topicId: topicId,
      preview: last.body,
      isMine: last.isMine,
      seq: last.seq,
      touched: last.sentAt ?? existing?.touched ?? DateTime.now(),
      title: existing?.title,
    );
  }

  List<Chat> _mapDialogRows(List<DialogRow> rows) {
    final chats = rows
        .map(
          (r) => Chat(
            id: r.topicId,
            title: r.title.isNotEmpty ? r.title : r.topicId,
            touched: r.touched,
            lastMessagePreview: r.lastPreview.isEmpty ? null : r.lastPreview,
            username: r.username.isEmpty ? null : r.username,
            photoFileId: r.photoFileId.isEmpty ? null : r.photoFileId,
            unread: r.unread < 0 ? 0 : r.unread,
            online:
                !r.topicId.startsWith('grp') &&
                (_onlineByTopic[r.topicId] == true),
            muted: r.muted,
            pinned: r.pinned,
            archived: r.archived,
            lastSeen: r.topicId.startsWith('grp') ? null : r.lastSeenAt,
          ),
        )
        .toList();
    chats.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      final at = a.touched ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bt = b.touched ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bt.compareTo(at);
    });
    return chats;
  }

  List<ChatMessage> _mapMessageRows(List<MessageRow> rows) {
    return rows
        .map(
          (m) => ChatMessage(
            seq: m.seq,
            text: m.body,
            fromUserId: m.fromUserId,
            isMine: m.isMine,
            sentAt: m.sentAt,
            clientId: m.clientId,
            status: MessageDeliveryStatusX.fromWire(m.status),
            head: _decodeHead(m.headJson),
            attachment: _decodeAttachment(m.contentJson),
          ),
        )
        .toList();
  }

  String _topicTitle(String topicId, dynamic public) {
    return titleFromPublic(public, fallback: topicId);
  }

  MessageAttachment? _decodeAttachment(String raw) {
    if (raw.isEmpty) return null;
    try {
      return MessageAttachment.fromContent(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  String _messageText(dynamic content) {
    final attachment = MessageAttachment.fromContent(content);
    if (attachment != null) {
      return attachment.previewLabel;
    }
    if (content is Map && content['text'] != null) {
      return content['text'].toString();
    }

    return content?.toString() ?? '';
  }
}
