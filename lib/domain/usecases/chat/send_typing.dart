import 'package:voosu/domain/repositories/chat_repository.dart';

class SendTyping {
  SendTyping(this._chats);

  final ChatRepository _chats;

  Future<void> call(String topicId) => _chats.sendTyping(topicId);
}
