import 'dart:typed_data';

import 'package:voosu/domain/repositories/chat_repository.dart';

class SendAttachment {
  SendAttachment(this._chats);

  final ChatRepository _chats;

  Future<void> call(
    String topicId, {
    required Uint8List bytes,
    required String mime,
    String name = '',
    Map<String, dynamic>? head,
    void Function(double fraction)? onProgress,
  }) => _chats.sendAttachment(
    topicId,
    bytes: bytes,
    mime: mime,
    name: name,
    head: head,
    onProgress: onProgress,
  );
}
