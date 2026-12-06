import 'package:voosu/domain/repositories/chat_repository.dart';

class DeleteGroup {
  DeleteGroup(this._chats);

  final ChatRepository _chats;

  Future<void> call(String topicId) => _chats.deleteGroup(topicId);
}
