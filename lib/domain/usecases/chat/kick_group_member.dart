import 'package:voosu/domain/repositories/chat_repository.dart';

class KickGroupMember {
  KickGroupMember(this._chats);

  final ChatRepository _chats;

  Future<void> call(String topicId, String userId) =>
      _chats.kickGroupMember(topicId, userId);
}
