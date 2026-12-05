import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/domain/usecases/chats/create_group_chat.dart';
import 'package:voosu/domain/usecases/chats/observe_chat_list.dart';

class ChatsState {
  const ChatsState({
    this.chats = const [],
    this.loading = true,
    this.creating = false,
    this.error,
  });

  final List<Chat> chats;
  final bool loading;
  final bool creating;
  final String? error;

  ChatsState copyWith({
    List<Chat>? chats,
    bool? loading,
    bool? creating,
    String? error,
    bool clearError = false,
  }) {
    return ChatsState(
      chats: chats ?? this.chats,
      loading: loading ?? this.loading,
      creating: creating ?? this.creating,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ChatsCubit extends Cubit<ChatsState> {
  ChatsCubit(this._observeChatList, this._createGroupChat) : super(const ChatsState());

  final ObserveChatList _observeChatList;
  final CreateGroupChat _createGroupChat;
  StreamSubscription<List<Chat>>? _sub;

  void start() {
    emit(state.copyWith(loading: true, clearError: true));
    _sub?.cancel();
    _sub = _observeChatList().listen(
      (chats) => emit(state.copyWith(chats: chats, loading: false, clearError: true)),
      onError: (Object e) => emit(state.copyWith(loading: false, error: e.toString())),
    );
  }

  Future<Chat?> createGroup() async {
    if (state.creating) return null;
    emit(state.copyWith(creating: true, clearError: true));
    try {
      final chat = await _createGroupChat();
      emit(state.copyWith(creating: false));
      return chat;
    } catch (e) {
      emit(state.copyWith(creating: false, error: e.toString()));
      return null;
    }
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
