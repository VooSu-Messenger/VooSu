import 'package:voosu/domain/entities/group_member.dart';
import 'package:voosu/domain/repositories/chat_repository.dart';

class ListGroupMembers {
  ListGroupMembers(this._chats);

  final ChatRepository _chats;

  Future<List<GroupMember>> call(String topicId) =>
      _chats.listGroupMembers(topicId);
}
