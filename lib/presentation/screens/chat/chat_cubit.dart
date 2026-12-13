import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/data/local/draft_store.dart';
import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/entities/connection_status.dart';
import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/domain/usecases/chat/delete_message.dart';
import 'package:voosu/domain/usecases/chat/leave_chat.dart';
import 'package:voosu/domain/usecases/chat/load_earlier_messages.dart';
import 'package:voosu/domain/usecases/chat/observe_messages.dart';
import 'package:voosu/domain/usecases/chat/observe_peer_online.dart';
import 'package:voosu/domain/usecases/chat/observe_typing.dart';
import 'package:voosu/domain/usecases/chat/send_message.dart';
import 'package:voosu/domain/usecases/chat/send_typing.dart';
import 'package:voosu/domain/usecases/chats/observe_chat_list.dart';
import 'package:voosu/domain/usecases/connection/connect.dart';
import 'package:voosu/domain/usecases/connection/watch_connection.dart';

class ChatState {
  const ChatState({
    this.messages = const [],
    this.loading = true,
    this.loadingEarlier = false,
    this.hasEarlier = true,
    this.sending = false,
    this.leaving = false,
    this.left = false,
    this.peerTyping = false,
    this.peerOnline = false,
    this.photoFileId,
    this.connectionStatus = ConnectionStatus.connected,
    this.composerLocked = false,
    this.error,
  });

  final List<ChatMessage> messages;
  final bool loading;
  final bool loadingEarlier;
  final bool hasEarlier;
  final bool sending;
  final bool leaving;
  final bool left;
  final bool peerTyping;
  final bool peerOnline;
  final String? photoFileId;
  final ConnectionStatus connectionStatus;
  final bool composerLocked;
  final String? error;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? loading,
    bool? loadingEarlier,
    bool? hasEarlier,
    bool? sending,
    bool? leaving,
    bool? left,
    bool? peerTyping,
    bool? peerOnline,
    String? photoFileId,
    bool clearPhotoFileId = false,
    ConnectionStatus? connectionStatus,
    bool? composerLocked,
    String? error,
    bool clearError = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      loading: loading ?? this.loading,
      loadingEarlier: loadingEarlier ?? this.loadingEarlier,
      hasEarlier: hasEarlier ?? this.hasEarlier,
      sending: sending ?? this.sending,
      leaving: leaving ?? this.leaving,
      left: left ?? this.left,
      peerTyping: peerTyping ?? this.peerTyping,
      peerOnline: peerOnline ?? this.peerOnline,
      photoFileId: clearPhotoFileId ? null : (photoFileId ?? this.photoFileId),
      connectionStatus: connectionStatus ?? this.connectionStatus,
      composerLocked: composerLocked ?? this.composerLocked,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ChatCubit extends Cubit<ChatState> {
  ChatCubit(
    this._topicId,
    this._observeMessages,
    this._sendMessage,
    this._loadEarlierMessages,
    this._leaveChat,
    this._sendTyping,
    this._observeTyping,
    this._deleteMessage,
    this._observePeerOnline,
    this._observeChatList,
    this._watchConnection,
    this._connect,
    this._drafts,
  ) : super(const ChatState());

  final String _topicId;
  final ObserveMessages _observeMessages;
  final SendMessage _sendMessage;
  final LoadEarlierMessages _loadEarlierMessages;
  final LeaveChat _leaveChat;
  final SendTyping _sendTyping;
  final ObserveTyping _observeTyping;
  final DeleteMessage _deleteMessage;
  final ObservePeerOnline _observePeerOnline;
  final ObserveChatList _observeChatList;
  final WatchConnection _watchConnection;
  final Connect _connect;
  final DraftStore _drafts;

  StreamSubscription<List<ChatMessage>>? _sub;
  StreamSubscription<void>? _typingSub;
  StreamSubscription<bool>? _onlineSub;
  StreamSubscription<List<Chat>>? _chatsSub;
  StreamSubscription<ConnectionStatus>? _connectionSub;
  Timer? _typingClearTimer;
  Timer? _typingSendTimer;
  DateTime? _lastTypingSent;
  bool _loadEarlierInFlight = false;

  static const _typingDisplayTtl = Duration(seconds: 4);
  static const _typingSendMinInterval = Duration(seconds: 2);

  String get topicId => _topicId;
  bool get isGroup => _topicId.startsWith('grp');
  DraftStore get drafts => _drafts;

  String? initialDraft() => _drafts.get(_topicId);

  void start() {
    emit(
      state.copyWith(
        loading: true,
        clearError: true,
        hasEarlier: true,
        peerTyping: false,
      ),
    );
    _sub?.cancel();
    _typingSub?.cancel();
    _onlineSub?.cancel();
    _chatsSub?.cancel();
    _connectionSub?.cancel();
    _typingClearTimer?.cancel();

    _sub = _observeMessages(_topicId).listen(
      (messages) => emit(
        state.copyWith(messages: messages, loading: false, clearError: true),
      ),
      onError: (Object e) =>
          emit(state.copyWith(loading: false, error: e.toString())),
    );
    _typingSub = _observeTyping(_topicId).listen((_) {
      emit(state.copyWith(peerTyping: true));
      _typingClearTimer?.cancel();
      _typingClearTimer = Timer(_typingDisplayTtl, () {
        if (!isClosed) {
          emit(state.copyWith(peerTyping: false));
        }
      });
    });
    if (!isGroup) {
      _onlineSub = _observePeerOnline(_topicId).listen((online) {
        if (state.peerOnline != online) {
          emit(state.copyWith(peerOnline: online));
        }
      });
    }
    _chatsSub = _observeChatList().listen((chats) {
      Chat? match;
      for (final c in chats) {
        if (c.id == _topicId) {
          match = c;
          break;
        }
      }
      final photo = match?.photoFileId;
      if (state.photoFileId != photo) {
        emit(
          state.copyWith(photoFileId: photo, clearPhotoFileId: photo == null),
        );
      }
    });
    _connectionSub = _watchConnection().listen((status) {
      if (!isClosed) {
        emit(state.copyWith(connectionStatus: status));
      }
    });
  }

  Future<void> retryConnect() => _connect();

  void onComposerChanged(String text) {
    _drafts.set(_topicId, text);
    if (text.trim().isEmpty) return;
    final now = DateTime.now();
    final last = _lastTypingSent;
    if (last != null && now.difference(last) < _typingSendMinInterval) {
      _typingSendTimer?.cancel();
      _typingSendTimer = Timer(
        _typingSendMinInterval - now.difference(last),
        () {
          _emitTyping();
        },
      );
      return;
    }
    _emitTyping();
  }

  void _emitTyping() {
    _lastTypingSent = DateTime.now();
    _typingSendTimer?.cancel();
    unawaited(_sendTyping(_topicId));
  }

  Future<void> loadEarlier() async {
    if (_loadEarlierInFlight ||
        state.loadingEarlier ||
        !state.hasEarlier ||
        state.loading) {
      return;
    }
    _loadEarlierInFlight = true;
    emit(state.copyWith(loadingEarlier: true, clearError: true));
    try {
      final hasMore = await _loadEarlierMessages(_topicId);
      emit(state.copyWith(loadingEarlier: false, hasEarlier: hasMore));
    } catch (e) {
      emit(state.copyWith(loadingEarlier: false, error: e.toString()));
    } finally {
      _loadEarlierInFlight = false;
    }
  }

  Future<void> send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || state.sending || state.composerLocked) return;
    emit(state.copyWith(sending: true, clearError: true, peerTyping: false));
    try {
      await _sendMessage(_topicId, trimmed);
      _drafts.clear(_topicId);
      emit(state.copyWith(sending: false));
    } catch (e) {
      emit(state.copyWith(sending: false, error: e.toString()));
    }
  }

  Future<void> deleteMessage(int seq) async {
    if (seq <= 0) return;
    emit(state.copyWith(clearError: true));
    try {
      await _deleteMessage(_topicId, seq);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> leave() async {
    if (state.leaving) return;
    emit(state.copyWith(leaving: true, clearError: true));
    try {
      await _leaveChat(_topicId);
      emit(state.copyWith(leaving: false, left: true));
    } catch (e) {
      emit(state.copyWith(leaving: false, error: e.toString()));
    }
  }

  @override
  Future<void> close() async {
    _typingClearTimer?.cancel();
    _typingSendTimer?.cancel();
    await _typingSub?.cancel();
    await _onlineSub?.cancel();
    await _chatsSub?.cancel();
    await _connectionSub?.cancel();
    await _sub?.cancel();
    return super.close();
  }
}
