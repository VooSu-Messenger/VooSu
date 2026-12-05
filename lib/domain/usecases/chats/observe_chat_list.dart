import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/domain/repositories/chat_repository.dart';

class ObserveChatList {
  ObserveChatList(this._chats);

  final ChatRepository _chats;

  Stream<List<Chat>> call() => _chats.watchChatList();
}
