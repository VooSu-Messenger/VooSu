import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/repositories/chat_repository.dart';

class ObserveMessages {
  ObserveMessages(this._chats);

  final ChatRepository _chats;

  Stream<List<ChatMessage>> call(String topicId) =>
      _chats.watchMessages(topicId);
}
