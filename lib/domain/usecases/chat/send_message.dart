import 'package:voosu/domain/repositories/chat_repository.dart';

class SendMessage {
  SendMessage(this._chats);

  final ChatRepository _chats;

  Future<void> call(
    String topicId,
    String text, {
    Map<String, dynamic>? head,
  }) => _chats.sendMessage(topicId, text, head: head);
}
