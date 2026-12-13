import 'package:voosu/data/local/avatar_cache.dart';
import 'package:voosu/data/local/draft_store.dart';
import 'package:voosu/domain/repositories/auth_repository.dart';
import 'package:voosu/domain/repositories/chat_repository.dart';
import 'package:voosu/domain/repositories/search_repository.dart';

class Logout {
  Logout(this._auth, this._chats, this._search, this._drafts, this._avatars);

  final AuthRepository _auth;
  final ChatRepository _chats;
  final SearchRepository _search;
  final DraftStore _drafts;
  final AvatarCache _avatars;

  Future<void> call() async {
    await _auth.clearSession();
    await _auth.logout();
    await _chats.clearLocal();
    _search.clearLocal();
    _drafts.clearAll();
    await _avatars.clearAll();
  }
}
