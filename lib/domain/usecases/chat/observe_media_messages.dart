import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/repositories/chat_repository.dart';

class ObserveMediaMessages {
  ObserveMediaMessages(this._repository);

  final ChatRepository _repository;

  Stream<List<ChatMessage>> call(String topicId) =>
      _repository.watchMediaMessages(topicId);
}
