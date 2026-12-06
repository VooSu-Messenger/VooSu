import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/domain/usecases/auth/logout.dart';
import 'package:voosu/domain/usecases/chats/create_group_chat.dart';
import 'package:voosu/domain/usecases/chats/observe_chat_list.dart';

class ChatsState {
  const ChatsState({
    this.chats = const [],
    this.loading = true,
    this.loggingOut = false,
    this.loggedOut = false,
    this.creatingGroup = false,
    this.createdTopicId,
    this.error,
  });

  final List<Chat> chats;
  final bool loading;
  final bool loggingOut;
  final bool loggedOut;
  final bool creatingGroup;
  final String? createdTopicId;
  final String? error;

  ChatsState copyWith({
    List<Chat>? chats,
    bool? loading,
    bool? loggingOut,
    bool? loggedOut,
    bool? creatingGroup,
    String? createdTopicId,
    String? error,
    bool clearError = false,
    bool clearCreated = false,
  }) {
    return ChatsState(
      chats: chats ?? this.chats,
      loading: loading ?? this.loading,
      loggingOut: loggingOut ?? this.loggingOut,
      loggedOut: loggedOut ?? this.loggedOut,
      creatingGroup: creatingGroup ?? this.creatingGroup,
      createdTopicId: clearCreated
          ? null
          : (createdTopicId ?? this.createdTopicId),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ChatsCubit extends Cubit<ChatsState> {
  ChatsCubit(this._observeChatList, this._logout, this._createGroupChat)
    : super(const ChatsState());

  final ObserveChatList _observeChatList;
  final Logout _logout;
  final CreateGroupChat _createGroupChat;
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

  Future<void> createGroup(String title) async {
    if (state.creatingGroup) return;
    emit(
      state.copyWith(creatingGroup: true, clearError: true, clearCreated: true),
    );
    try {
      final topicId = await _createGroupChat(title);
      emit(state.copyWith(creatingGroup: false, createdTopicId: topicId));
    } catch (e) {
      emit(state.copyWith(creatingGroup: false, error: e.toString()));
    }
  }

  void consumeCreatedTopic() {
    emit(state.copyWith(clearCreated: true));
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
