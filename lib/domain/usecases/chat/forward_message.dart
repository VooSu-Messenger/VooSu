import 'package:voosu/domain/repositories/chat_repository.dart';

class ForwardMessage {
  ForwardMessage(this._chats);

  final ChatRepository _chats;

  Future<void> call(String fromTopicId, int seq, List<String> toTopicIds) =>
      _chats.forwardMessage(fromTopicId, seq, toTopicIds);
}
