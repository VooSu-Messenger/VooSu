import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/domain/entities/search_hit.dart';
import 'package:voosu/domain/usecases/chats/observe_chat_list.dart';
import 'package:voosu/domain/usecases/search/search_contacts.dart';
import 'package:voosu/domain/usecases/search/search_messages.dart';

class SearchState {
  const SearchState({
    this.query = '',
    this.chats = const [],
    this.people = const [],
    this.groups = const [],
    this.messages = const [],
    this.loadingRemote = false,
    this.offline = false,
    this.error,
  });

  final String query;
  final List<Chat> chats;
  final List<SearchHit> people;
  final List<SearchHit> groups;
  final List<MessageSearchHit> messages;
  final bool loadingRemote;
  final bool offline;
  final String? error;

  bool get isEmptyQuery => query.trim().isEmpty;

  bool get hasAnyResults =>
      chats.isNotEmpty ||
      people.isNotEmpty ||
      groups.isNotEmpty ||
      messages.isNotEmpty;

  SearchState copyWith({
    String? query,
    List<Chat>? chats,
    List<SearchHit>? people,
    List<SearchHit>? groups,
    List<MessageSearchHit>? messages,
    bool? loadingRemote,
    bool? offline,
    String? error,
    bool clearError = false,
  }) {
    return SearchState(
      query: query ?? this.query,
      chats: chats ?? this.chats,
      people: people ?? this.people,
      groups: groups ?? this.groups,
      messages: messages ?? this.messages,
      loadingRemote: loadingRemote ?? this.loadingRemote,
      offline: offline ?? this.offline,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SearchCubit extends Cubit<SearchState> {
  SearchCubit(
    this._searchContacts,
    this._searchMessages,
    this._observeChatList, {
    String initialQuery = '',
  }) : super(SearchState(query: initialQuery)) {
    _chatsSub = _observeChatList().listen((chats) {
      _allChats = chats;
      _emitChatMatches(state.query);
    });
    if (initialQuery.trim().isNotEmpty) {
      setQuery(initialQuery);
    }
  }

  final SearchContacts _searchContacts;
  final SearchMessages _searchMessages;
  final ObserveChatList _observeChatList;

  StreamSubscription<List<Chat>>? _chatsSub;
  Timer? _debounce;
  List<Chat> _allChats = const [];
  int _requestGen = 0;

  void setQuery(String query) {
    emit(state.copyWith(query: query, clearError: true));
    _emitChatMatches(query);

    _debounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _requestGen++;
      emit(
        state.copyWith(
          people: const [],
          groups: const [],
          messages: const [],
          loadingRemote: false,
          offline: false,
          clearError: true,
        ),
      );
      return;
    }

    emit(state.copyWith(loadingRemote: true, clearError: true));
    final gen = ++_requestGen;
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _runRemote(trimmed, gen),
    );
  }

  void _emitChatMatches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      if (state.chats.isNotEmpty) {
        emit(state.copyWith(chats: const []));
      }
      return;
    }
    final bare = q.startsWith('@') ? q.substring(1) : q;
    final matches = _allChats
        .where((c) {
          if (c.title.toLowerCase().contains(q) ||
              c.title.toLowerCase().contains(bare)) {
            return true;
          }
          final preview = c.lastMessagePreview?.toLowerCase() ?? '';
          if (preview.contains(q) || preview.contains(bare)) return true;
          final un = c.username?.toLowerCase() ?? '';
          return un.contains(bare) || un.contains(q);
        })
        .toList(growable: false);
    emit(state.copyWith(chats: matches));
  }

  Future<void> _runRemote(String query, int gen) async {
    try {
      final peopleFuture = _searchContacts(query);
      final messagesFuture = _searchMessages(query);

      final peopleAll = await peopleFuture;
      if (gen != _requestGen) return;

      final openIds = _allChats.map((c) => c.id).toSet();
      final people = <SearchHit>[];
      final groups = <SearchHit>[];
      for (final hit in peopleAll) {
        if (hit.kind == SearchHitKind.group) {
          if (!openIds.contains(hit.topicId)) {
            groups.add(hit);
          }
          continue;
        }

        if (openIds.contains(hit.topicId)) continue;
        people.add(hit);
      }

      final messages = await messagesFuture;
      if (gen != _requestGen) return;

      emit(
        state.copyWith(
          people: people,
          groups: groups,
          messages: messages,
          loadingRemote: false,
          offline: false,
          clearError: true,
        ),
      );
    } catch (e) {
      if (gen != _requestGen) return;
      final msg = e.toString();
      final offline =
          msg.contains('нет соединения') ||
          msg.contains('Socket') ||
          msg.contains('offline');
      emit(
        state.copyWith(
          loadingRemote: false,
          offline: offline,
          error: msg
              .replaceFirst('Bad state: ', '')
              .replaceFirst('Exception: ', ''),
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    _debounce?.cancel();
    _requestGen++;
    await _chatsSub?.cancel();
    return super.close();
  }
}
