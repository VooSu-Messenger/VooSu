import 'package:voosu/domain/repositories/chat_repository.dart';

class GetGroupPhoto {
  GetGroupPhoto(this._chats);

  final ChatRepository _chats;

  Future<String?> call(String topicId) => _chats.groupPhotoFileId(topicId);
}
