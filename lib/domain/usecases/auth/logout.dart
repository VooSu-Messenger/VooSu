import 'package:voosu/domain/repositories/auth_repository.dart';
import 'package:voosu/domain/repositories/chat_repository.dart';
import 'package:voosu/domain/repositories/search_repository.dart';

class Logout {
  Logout(this._auth, this._chats, this._search);

  final AuthRepository _auth;
  final ChatRepository _chats;
  final SearchRepository _search;

  Future<void> call() async {
    await _auth.clearSession();
    await _auth.logout();
    await _chats.clearLocal();
    _search.clearLocal();
  }
}
