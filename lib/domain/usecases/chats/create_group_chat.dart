import 'package:voosu/domain/repositories/chat_repository.dart';

class CreateGroupChat {
  CreateGroupChat(this._repo);

  final ChatRepository _repo;

  Future<String> call(String title) => _repo.createGroupChat(title);
}
