import 'dart:typed_data';

import 'package:voosu/domain/repositories/chat_repository.dart';

class SetGroupPhoto {
  SetGroupPhoto(this._chats);

  final ChatRepository _chats;

  Future<String?> call(
    String topicId, {
    required Uint8List bytes,
    required String mime,
    String name = '',
  }) => _chats.setGroupPhoto(topicId, bytes: bytes, mime: mime, name: name);
}
