import 'package:voosu/domain/repositories/chat_repository.dart';

class LoadEarlierMessages {
  LoadEarlierMessages(this._repository);

  final ChatRepository _repository;

  Future<bool> call(String topicId, {int limit = 50}) {
    return _repository.loadEarlierMessages(topicId, limit: limit);
  }
}
