import 'package:voosu/domain/repositories/chat_repository.dart';

class DeleteLocalDialog {
  DeleteLocalDialog(this._repo);

  final ChatRepository _repo;

  Future<void> call(String topicId) => _repo.deleteLocalDialog(topicId);
}
