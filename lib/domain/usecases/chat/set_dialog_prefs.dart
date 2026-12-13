import 'package:voosu/domain/repositories/chat_repository.dart';

class SetDialogPrefs {
  SetDialogPrefs(this._chats);

  final ChatRepository _chats;

  Future<void> call(
    String topicId, {
    bool? muted,
    bool? pinned,
    bool? archived,
  }) => _chats.setDialogPrefs(
    topicId,
    muted: muted,
    pinned: pinned,
    archived: archived,
  );
}
