import 'package:voosu/domain/repositories/chat_repository.dart';

class DeleteMessage {
  DeleteMessage(this._chats);

  final ChatRepository _chats;

  Future<void> call(String topicId, int seq) =>
      _chats.deleteMessage(topicId, seq);
}
