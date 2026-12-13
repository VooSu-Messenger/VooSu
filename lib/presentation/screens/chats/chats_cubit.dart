import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/data/local/own_profile_store.dart';
import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/domain/usecases/chat/delete_local_dialog.dart';
import 'package:voosu/domain/usecases/chat/leave_chat.dart';
import 'package:voosu/domain/usecases/chat/set_dialog_prefs.dart';
import 'package:voosu/domain/usecases/chats/create_group_chat.dart';
import 'package:voosu/domain/usecases/chats/observe_chat_list.dart';

class ChatsState {
  const ChatsState({
    this.chats = const [],
    this.loading = true,
    this.creatingGroup = false,
    this.createdTopicId,
    this.error,
  });

  final List<Chat> chats;
  final bool loading;
  final bool creatingGroup;
  final String? createdTopicId;
  final String? error;

  ChatsState copyWith({
    List<Chat>? chats,
    bool? loading,
    bool? creatingGroup,
    String? createdTopicId,
    String? error,
    bool clearError = false,
    bool clearCreated = false,
  }) {
    return ChatsState(
      chats: chats ?? this.chats,
      loading: loading ?? this.loading,
      creatingGroup: creatingGroup ?? this.creatingGroup,
      createdTopicId: clearCreated
          ? null
          : (createdTopicId ?? this.createdTopicId),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ChatsCubit extends Cubit<ChatsState> {
  ChatsCubit(
    this._observeChatList,
    this._createGroupChat,
    this._leaveChat,
    this._deleteLocalDialog,
    this._setDialogPrefs,
  ) : super(const ChatsState());

  final ObserveChatList _observeChatList;
  final CreateGroupChat _createGroupChat;
  final LeaveChat _leaveChat;
  final DeleteLocalDialog _deleteLocalDialog;
  final SetDialogPrefs _setDialogPrefs;
  StreamSubscription<List<Chat>>? _sub;

  void start() {
    emit(state.copyWith(loading: true, clearError: true));
    unawaited(getIt<OwnProfileStore>().refresh());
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

  Future<String?> leaveChat(String topicId) async {
    try {
      await _leaveChat(topicId);
      return null;
    } catch (_) {
      return 'Не удалось выйти из группы. Проверьте соединение';
    }
  }

  Future<String?> deleteLocal(String topicId) async {
    try {
      await _deleteLocalDialog(topicId);
      return null;
    } catch (_) {
      return 'Не удалось удалить чат';
    }
  }

  Future<String?> setPrefs(
    String topicId, {
    bool? muted,
    bool? pinned,
    bool? archived,
  }) async {
    try {
      await _setDialogPrefs(
        topicId,
        muted: muted,
        pinned: pinned,
        archived: archived,
      );
      return null;
    } catch (_) {
      return 'Не удалось сохранить настройку чата. Проверьте соединение';
    }
  }

  void consumeCreatedTopic() {
    emit(state.copyWith(clearCreated: true));
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
