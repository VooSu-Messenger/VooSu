import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/usecases/chat/load_earlier_messages.dart';
import 'package:voosu/domain/usecases/chat/observe_messages.dart';
import 'package:voosu/domain/usecases/chat/send_message.dart';

class ChatState {
  const ChatState({
    this.messages = const [],
    this.loading = true,
    this.loadingEarlier = false,
    this.hasEarlier = true,
    this.sending = false,
    this.error,
  });

  final List<ChatMessage> messages;
  final bool loading;
  final bool loadingEarlier;
  final bool hasEarlier;
  final bool sending;
  final String? error;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? loading,
    bool? loadingEarlier,
    bool? hasEarlier,
    bool? sending,
    String? error,
    bool clearError = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      loading: loading ?? this.loading,
      loadingEarlier: loadingEarlier ?? this.loadingEarlier,
      hasEarlier: hasEarlier ?? this.hasEarlier,
      sending: sending ?? this.sending,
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
  ) : super(const ChatState());

  final String _topicId;
  final ObserveMessages _observeMessages;
  final SendMessage _sendMessage;
  final LoadEarlierMessages _loadEarlierMessages;
  StreamSubscription<List<ChatMessage>>? _sub;
  bool _loadEarlierInFlight = false;

  void start() {
    emit(state.copyWith(loading: true, clearError: true, hasEarlier: true));
    _sub?.cancel();
    _sub = _observeMessages(_topicId).listen(
      (messages) => emit(
        state.copyWith(messages: messages, loading: false, clearError: true),
      ),
      onError: (Object e) =>
          emit(state.copyWith(loading: false, error: e.toString())),
    );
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
    emit(state.copyWith(sending: true, clearError: true));
    try {
      await _sendMessage(_topicId, trimmed);
      emit(state.copyWith(sending: false));
    } catch (e) {
      emit(state.copyWith(sending: false, error: e.toString()));
    }
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
