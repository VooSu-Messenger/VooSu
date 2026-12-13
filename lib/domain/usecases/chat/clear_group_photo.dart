import 'package:voosu/domain/repositories/chat_repository.dart';

class ClearGroupPhoto {
  ClearGroupPhoto(this._chats);

  final ChatRepository _chats;

  Future<void> call(String topicId) => _chats.clearGroupPhoto(topicId);
}
