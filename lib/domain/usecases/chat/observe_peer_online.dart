import 'package:voosu/domain/repositories/chat_repository.dart';

class ObservePeerOnline {
  ObservePeerOnline(this._repository);

  final ChatRepository _repository;

  Stream<bool> call(String topicId) => _repository.watchPeerOnline(topicId);
}
