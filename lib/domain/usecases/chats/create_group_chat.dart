import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/domain/repositories/chat_repository.dart';

class CreateGroupChat {
  CreateGroupChat(this._chats);

  final ChatRepository _chats;

  Future<Chat> call() => _chats.createGroupChat();
}
