import 'dart:async';
import 'dart:convert';

import 'package:voosu/core/errors/ctrl_guard.dart';
import 'package:voosu/core/errors/ctrl_messages.dart';
import 'package:voosu/data/data_sources/sdk/voosu_sdk_gateway.dart';
import 'package:voosu/data/local/local_message_database.dart';
import 'package:voosu/domain/entities/connection_status.dart';
import 'package:voosu/domain/entities/message_attachment.dart';
import 'package:voosu_sdk/voosu_sdk.dart' as sdk;

class OutboxWorker {
  OutboxWorker(this._db, this._sdk);

  final LocalMessageDatabase _db;
  final VooSuSdkGateway _sdk;

  StreamSubscription<ConnectionStatus>? _sub;
  bool _flushing = false;
  bool _queuedFlush = false;
  bool _started = false;

  void start() {
    if (_started) return;
    _started = true;
    _sub = _sdk.status.listen((status) {
      if (status == ConnectionStatus.connected) {
        unawaited(flush());
      }
    });

    if (_sdk.isConnected) {
      unawaited(flush());
    }
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    _started = false;
  }

  Future<void> flush() => flushTopic(null);

  Future<void> flushTopic(String? topicId) async {
    if (!_sdk.isConnected || !_sdk.isAuthorized) {
      return;
    }
    if (_flushing) {
      _queuedFlush = true;
      return;
    }

    _flushing = true;
    try {
      var filter = topicId;
      while (true) {
        _queuedFlush = false;
        final pending = await _db.pendingOutbox(topicId: filter);
        for (final item in pending) {
          if (!_sdk.isConnected) break;
          await _sendOne(item);
        }

        if (!_queuedFlush) break;

        filter = null;
      }
    } finally {
      _flushing = false;
    }
  }

  Future<void> _sendOne(OutboxRow item) async {
    await _db.markMessageStatus(item.clientId, 'sending');

    try {
      final topic = await _ensureOpen(item.topicId);
      final resolved = topic.name ?? item.topicId;
      if (resolved != item.topicId) {
        await _db.remapTopicId(item.topicId, resolved);
      }

      final payload = jsonDecode(item.payloadJson);
      Map<String, dynamic>? head;
      if (item.headJson.isNotEmpty) {
        final decoded = jsonDecode(item.headJson);
        if (decoded is Map) head = Map<String, dynamic>.from(decoded);
      }
      final ctrl = await topic.sendMessage(payload, head: head);
      if (ctrl == null || !CtrlMessages.isSuccess(ctrl.code)) {
        await _db.markMessageStatus(item.clientId, 'queued');
        return;
      }

      final seqRaw = ctrl.params is Map ? ctrl.params['seq'] : null;
      final serverSeq = seqRaw is int
          ? seqRaw
          : int.tryParse(seqRaw?.toString() ?? '');
      if (serverSeq == null) {
        await _db.markMessageStatus(item.clientId, 'queued');
        return;
      }

      await _db.promoteQueuedToSent(
        clientId: item.clientId,
        topicId: resolved,
        serverSeq: serverSeq,
        sentAt: ctrl.ts,
      );

      final text = _textFromPayload(payload);
      await _db.updateDialogPreview(
        topicId: resolved,
        preview: text,
        isMine: true,
        seq: serverSeq,
        touched: ctrl.ts ?? DateTime.now(),
      );
    } catch (_) {
      await _db.markMessageStatus(item.clientId, 'queued');
      final attempts = await _db.outboxAttempts(item.clientId) ?? 0;
      if (!_sdk.isConnected) {
        return;
      }

      await _db.bumpOutboxAttempt(item.clientId);
      if (attempts + 1 >= 8) {
        await _db.markMessageStatus(item.clientId, 'failed');
      }
    }
  }

  Future<sdk.Chat> _ensureOpen(String topicId) async {
    await _sdk.ensureE2eReady();
    final topic = _sdk.client.getChat(topicId);
    if (!topic.isOpen) {
      final ctrl = await topic.open(topic.startMetaQuery().build(), null);
      ensureCtrlSuccess(ctrl.code);
    }
    final resolved = topic.name ?? topicId;
    try {
      await _sdk.client.prepareTopicE2e(resolved);
    } catch (_) {}

    return topic;
  }

  String _textFromPayload(dynamic payload) {
    final attachment = MessageAttachment.fromContent(payload);
    if (attachment != null) {
      return attachment.previewLabel;
    }
    if (payload is Map && payload['text'] != null) {
      return payload['text'].toString();
    }

    return payload?.toString() ?? '';
  }
}
