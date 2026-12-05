import 'dart:async';

import 'package:voosu/core/errors/ctrl_messages.dart';
import 'package:voosu/data/data_sources/sdk/voosu_sdk_gateway.dart';
import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/repositories/chat_repository.dart';
import 'package:voosu_sdk/voosu_sdk.dart' as sdk;

class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl(this._sdk);

  final VooSuSdkGateway _sdk;
  sdk.Me? _me;

  sdk.VooSuSdk get _client => _sdk.client;

  @override
  void clearLocal() {
    _me = null;
  }

  @override
  Future<void> bootstrap() async {
    if (!_sdk.isConnected) {
      throw StateError('нет соединения с сервером');
    }

    final me = _client.getMe();
    if (!me.isOpen) {
      await me.open(me.startMetaQuery().build(), null);
    }

    _me = me;
  }

  @override
  Stream<List<Chat>> watchChatList() {
    return Stream<List<Chat>>.multi((controller) async {
      try {
        await bootstrap();
      } catch (e, st) {
        controller.addError(e, st);
        return;
      }

      final me = _me!;
      void emit() => controller.add(_mapContacts(me.dialogs));
      emit();

      final subscriptions = <StreamSubscription<dynamic>>[
        me.onSubsUpdated.listen((_) => emit()),
        me.onContactUpdate.listen((_) => emit()),
      ];
      controller.onCancel = () {
        for (final sub in subscriptions) {
          sub.cancel();
        }
      };
    });
  }

  @override
  Future<Chat> createGroupChat() async {
    await bootstrap();
    final grp = _client.createGroupChat();
    final ctrl = await grp.open(grp.startMetaQuery().build(), null);
    if (!CtrlMessages.isSuccess(ctrl.code)) {
      throw StateError(CtrlMessages.messageFor(ctrl.code));
    }

    final id = grp.name ?? ctrl.topic ?? '';
    return Chat(id: id, title: _topicTitle(id, null), updated: ctrl.ts);
  }

  @override
  Future<void> openChat(String topicId) async {
    final topic = _client.getChat(topicId);
    if (!topic.isOpen) {
      final ctrl = await topic.open(topic.startMetaQuery().build(), null);
      if (!CtrlMessages.isSuccess(ctrl.code)) {
        throw StateError(CtrlMessages.messageFor(ctrl.code));
      }
    }

    if (topic.messages.isEmpty) {
      await topic.loadHistory(50, false);
    }
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String topicId) {
    return Stream<List<ChatMessage>>.multi((controller) async {
      try {
        await openChat(topicId);
      } catch (e, st) {
        controller.addError(e, st);
        return;
      }

      final topic = _client.getChat(topicId);
      final userId = _sdk.userId ?? '';

      void emit() {
        controller.add(_mapMessages(topic.messages, userId));
      }

      emit();
      final sub = topic.onNewMessage.listen((_) => emit());
      controller.onCancel = () => sub.cancel();
    });
  }

  @override
  Future<void> sendMessage(String topicId, String text) async {
    var topic = _client.getChat(topicId);
    if (!topic.isOpen) {
      await openChat(topicId);
      topic = _client.getChat(topicId);
    }

    final ctrl = await topic.sendMessage({'text': text.trim()});
    if (ctrl != null && !CtrlMessages.isSuccess(ctrl.code)) {
      throw StateError(CtrlMessages.messageFor(ctrl.code));
    }
  }

  @override
  Future<bool> loadEarlierMessages(String topicId, {int limit = 50}) async {
    var topic = _client.getChat(topicId);
    if (!topic.isOpen) {
      await openChat(topicId);
      topic = _client.getChat(topicId);
    }

    if (topic.noEarlierMsgs) {
      return false;
    }

    await topic.loadHistory(limit, false);
    return !topic.noEarlierMsgs;
  }

  List<Chat> _mapContacts(List<sdk.Dialog> contacts) {
    final chats = <Chat>[];
    for (final c in contacts) {
      final topicId = c.topic;
      if (topicId == null || topicId.isEmpty) continue;
      chats.add(
        Chat(
          id: topicId,
          title: _topicTitle(topicId, c.public),
          updated: c.touched ?? c.updated,
          lastSeq: c.seq,
        ),
      );
    }
    chats.sort((a, b) {
      final at = a.updated ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bt = b.updated ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bt.compareTo(at);
    });

    return chats;
  }

  List<ChatMessage> _mapMessages(
    List<sdk.DataMessage> messages,
    String userId,
  ) {
    return messages
        .where(
          (m) =>
              m.content != null && m.seq != null && (m.hi == null || m.hi == 0),
        )
        .map((m) {
          final text = _messageText(m.content);
          final from = m.from ?? '';
          return ChatMessage(
            seq: m.seq!,
            text: text,
            fromUserId: from,
            isMine: from == userId,
            sentAt: m.ts,
          );
        })
        .toList()
      ..sort((a, b) => a.seq.compareTo(b.seq));
  }

  String _topicTitle(String topicId, dynamic public) {
    if (public is Map && public['fn'] != null) {
      return public['fn'].toString();
    }

    return topicId;
  }

  String _messageText(dynamic content) {
    if (content is Map && content['text'] != null) {
      return content['text'].toString();
    }

    return content?.toString() ?? '';
  }
}
