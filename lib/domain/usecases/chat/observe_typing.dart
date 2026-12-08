import 'package:voosu/domain/repositories/chat_repository.dart';

class ObserveTyping {
  ObserveTyping(this._chats);

  final ChatRepository _chats;

  Stream<void> call(String topicId) => _chats.watchTyping(topicId);
}
