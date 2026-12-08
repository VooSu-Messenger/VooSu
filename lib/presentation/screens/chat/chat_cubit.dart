import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/usecases/chat/delete_message.dart';
import 'package:voosu/domain/usecases/chat/leave_chat.dart';
import 'package:voosu/domain/usecases/chat/load_earlier_messages.dart';
import 'package:voosu/domain/usecases/chat/observe_messages.dart';
import 'package:voosu/domain/usecases/chat/observe_typing.dart';
import 'package:voosu/domain/usecases/chat/send_message.dart';
import 'package:voosu/domain/usecases/chat/send_typing.dart';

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
  ) : super(const ChatState());

  final String _topicId;
  final ObserveMessages _observeMessages;
  final SendMessage _sendMessage;
  final LoadEarlierMessages _loadEarlierMessages;
  final LeaveChat _leaveChat;
  final SendTyping _sendTyping;
  final ObserveTyping _observeTyping;
  final DeleteMessage _deleteMessage;
  StreamSubscription<List<ChatMessage>>? _sub;
  StreamSubscription<void>? _typingSub;
  Timer? _typingClearTimer;
  Timer? _typingSendTimer;
  DateTime? _lastTypingSent;
  bool _loadEarlierInFlight = false;

  static const _typingDisplayTtl = Duration(seconds: 4);
  static const _typingSendMinInterval = Duration(seconds: 2);

  bool get isGroup => _topicId.startsWith('grp');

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
  }

  void onComposerChanged(String text) {
    if (text.trim().isEmpty) return;
    final now = DateTime.now();
    final last = _lastTypingSent;
    if (last != null && now.difference(last) < _typingSendMinInterval) {
      _typingSendTimer?.cancel();
      _typingSendTimer = Timer(_typingSendMinInterval - now.difference(last), () {
        _emitTyping();
      });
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
    if (trimmed.isEmpty || state.sending) return;
    emit(state.copyWith(sending: true, clearError: true, peerTyping: false));
    try {
      await _sendMessage(_topicId, trimmed);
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
    await _sub?.cancel();
    return super.close();
  }
}
