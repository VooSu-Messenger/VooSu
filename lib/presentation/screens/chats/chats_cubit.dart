import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/domain/usecases/auth/logout.dart';
import 'package:voosu/domain/usecases/chats/observe_chat_list.dart';

class ChatsState {
  const ChatsState({
    this.chats = const [],
    this.loading = true,
    this.loggingOut = false,
    this.loggedOut = false,
    this.error,
  });

  final List<Chat> chats;
  final bool loading;
  final bool loggingOut;
  final bool loggedOut;
  final String? error;

  ChatsState copyWith({
    List<Chat>? chats,
    bool? loading,
    bool? loggingOut,
    bool? loggedOut,
    String? error,
    bool clearError = false,
  }) {
    return ChatsState(
      chats: chats ?? this.chats,
      loading: loading ?? this.loading,
      loggingOut: loggingOut ?? this.loggingOut,
      loggedOut: loggedOut ?? this.loggedOut,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ChatsCubit extends Cubit<ChatsState> {
  ChatsCubit(this._observeChatList, this._logout) : super(const ChatsState());

  final ObserveChatList _observeChatList;
  final Logout _logout;
  StreamSubscription<List<Chat>>? _sub;

  void start() {
    emit(state.copyWith(loading: true, clearError: true));
    _sub?.cancel();
    _sub = _observeChatList().listen(
      (chats) =>
          emit(state.copyWith(chats: chats, loading: false, clearError: true)),
      onError: (Object e) =>
          emit(state.copyWith(loading: false, error: e.toString())),
    );
  }

  Future<void> logout() async {
    if (state.loggingOut) return;
    emit(state.copyWith(loggingOut: true, clearError: true));
    try {
      await _logout();
      emit(state.copyWith(loggingOut: false, loggedOut: true));
    } catch (e) {
      emit(state.copyWith(loggingOut: false, error: e.toString()));
    }
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
