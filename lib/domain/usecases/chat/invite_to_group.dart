import 'package:voosu/domain/repositories/chat_repository.dart';

class InviteToGroup {
  InviteToGroup(this._chats);

  final ChatRepository _chats;

  Future<void> call(String topicId, String userId) =>
      _chats.inviteToGroup(topicId, userId);
}
