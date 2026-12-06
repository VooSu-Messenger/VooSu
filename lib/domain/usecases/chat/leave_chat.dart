import 'package:voosu/domain/repositories/chat_repository.dart';

class LeaveChat {
  LeaveChat(this._repo);

  final ChatRepository _repo;

  Future<void> call(String topicId) => _repo.leaveChat(topicId);
}
