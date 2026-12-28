import 'dart:typed_data';

import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/entities/group_member.dart';

abstract class ChatRepository {
  Future<void> bootstrap();

  Stream<List<Chat>> watchChatList();

  Future<void> openChat(String topicId);

  Future<String> createGroupChat(String title);

  Future<void> leaveChat(String topicId);

  Future<void> deleteLocalDialog(String topicId);

  Future<List<GroupMember>> listGroupMembers(String topicId);

  Future<String?> groupPhotoFileId(String topicId);

  Future<String?> setGroupPhoto(
    String topicId, {
    required Uint8List bytes,
    required String mime,
    String name = '',
  });

  Future<void> clearGroupPhoto(String topicId);

  Future<void> inviteToGroup(String topicId, String userId);

  Future<void> kickGroupMember(String topicId, String userId);

  Future<void> deleteGroup(String topicId);

  Stream<List<ChatMessage>> watchMessages(String topicId);

  Stream<bool> watchPeerOnline(String topicId);

  Stream<DateTime?> watchPeerLastSeen(String topicId);

  Stream<void> watchTyping(String topicId);

  Future<void> sendTyping(String topicId);

  Future<void> sendMessage(
    String topicId,
    String text, {
    Map<String, dynamic>? head,
  });

  Future<void> forwardMessage(
    String fromTopicId,
    int seq,
    List<String> toTopicIds,
  );

  Future<void> sendAttachment(
    String topicId, {
    required Uint8List bytes,
    required String mime,
    String name = '',
    Map<String, dynamic>? head,
    void Function(double fraction)? onProgress,
  });

  Future<void> setDialogPrefs(
    String topicId, {
    bool? muted,
    bool? pinned,
    bool? archived,
  });

  Stream<List<ChatMessage>> watchMediaMessages(String topicId);

  Future<bool> isTopicMuted(String topicId);

  Future<void> deleteMessage(String topicId, int seq);

  Future<bool> loadEarlierMessages(String topicId, {int limit = 50});

  Future<void> clearLocal();
}
