import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/domain/entities/chat_message.dart';

abstract class ChatRepository {
  Future<void> bootstrap();

  Stream<List<Chat>> watchChatList();

  Future<void> openChat(String topicId);

  Future<String> createGroupChat(String title);

  Future<void> leaveChat(String topicId);

  Stream<List<ChatMessage>> watchMessages(String topicId);

  Future<void> sendMessage(String topicId, String text);

  Future<bool> loadEarlierMessages(String topicId, {int limit = 50});

  Future<void> clearLocal();
}
