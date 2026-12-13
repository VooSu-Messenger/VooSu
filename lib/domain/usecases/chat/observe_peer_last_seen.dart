import 'package:voosu/domain/repositories/chat_repository.dart';

class ObservePeerLastSeen {
  ObservePeerLastSeen(this._repository);

  final ChatRepository _repository;

  Stream<DateTime?> call(String topicId) =>
      _repository.watchPeerLastSeen(topicId);
}
