import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/domain/entities/chat_message.dart';

abstract class ChatRepository {
  Future<void> bootstrap();

  Stream<List<Chat>> watchChatList();

  Future<Chat> createGroupChat();

  Future<void> openChat(String topicId);

  Stream<List<ChatMessage>> watchMessages(String topicId);

  Future<void> sendMessage(String topicId, String text);

  // Загрузить более ранние сообщения.
  // Возвращает false, если раньше больше нет
  Future<bool> loadEarlierMessages(String topicId, {int limit = 50});
}
