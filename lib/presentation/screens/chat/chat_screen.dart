import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/data/local/local_message_database.dart';
import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/entities/message_delivery_status.dart';
import 'package:voosu/presentation/screens/chat/chat_cubit.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.topicId, required this.title});

  final String topicId;
  final String title;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send(BuildContext context) async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    await context.read<ChatCubit>().send(text);
    _controller.clear();
  }

  Future<void> _confirmDelete(BuildContext context, int seq) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteMessage),
        content: Text(l10n.deleteMessageConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.deleteMessage),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<ChatCubit>().deleteMessage(seq);
    }
  }

  Widget? _statusIcon(ChatMessage msg, ColorScheme colors) {
    if (!msg.isMine) return null;
    return switch (msg.status) {
      MessageDeliveryStatus.queued || MessageDeliveryStatus.sending => Icon(
        Icons.schedule,
        size: 14,
        color: colors.onPrimaryContainer.withValues(alpha: 0.7),
      ),
      MessageDeliveryStatus.failed => Icon(
        Icons.error_outline,
        size: 14,
        color: colors.error,
      ),
      MessageDeliveryStatus.sent => Icon(
        Icons.done,
        size: 14,
        color: colors.onPrimaryContainer.withValues(alpha: 0.7),
      ),
    };
  }

  String? _formatTime(DateTime? sentAt) {
    if (sentAt == null) return null;
    final local = sentAt.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isGroup = widget.topicId.startsWith('grp');
    return BlocProvider(
      create: (_) => getIt<ChatCubit>(param1: widget.topicId)..start(),
      child: BlocListener<ChatCubit, ChatState>(
        listenWhen: (prev, next) => !prev.left && next.left,
        listener: (context, state) {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/');
          }
        },
        child: BlocBuilder<ChatCubit, ChatState>(
          buildWhen: (prev, next) => prev.peerTyping != next.peerTyping,
          builder: (context, typingState) {
            return AppScaffold(
              title: widget.title,
              subtitle: typingState.peerTyping ? l10n.typing : null,
              actions: isGroup
                  ? [
                      IconButton(
                        tooltip: l10n.groupInfo,
                        onPressed: () => context.push(
                          '/chat/${Uri.encodeComponent(widget.topicId)}/info'
                          '?title=${Uri.encodeComponent(widget.title)}',
                        ),
                        icon: const Icon(Icons.group),
                      ),
                    ]
                  : null,
              body: Column(
                children: [
                  Expanded(
                    child: BlocBuilder<ChatCubit, ChatState>(
                      builder: (context, state) {
                    if (state.loading && state.messages.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (state.error != null && state.messages.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(state.error!, textAlign: TextAlign.center),
                              const SizedBox(height: 16),
                              FilledButton(
                                onPressed: () =>
                                    context.read<ChatCubit>().start(),
                                child: Text(l10n.retry),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    if (state.messages.isEmpty) {
                      return Center(child: Text(l10n.noMessages));
                    }
                    return NotificationListener<ScrollNotification>(
                      onNotification: (notification) {
                        if (notification is! ScrollUpdateNotification &&
                            notification is! OverscrollNotification) {
                          return false;
                        }
                        final metrics = notification.metrics;
                        if (metrics.pixels <= metrics.minScrollExtent + 80) {
                          context.read<ChatCubit>().loadEarlier();
                        }
                        return false;
                      },
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(12),
                        itemCount:
                            state.messages.length +
                            (state.loadingEarlier ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (state.loadingEarlier && index == 0) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            );
                          }
                          final msgIndex = state.loadingEarlier
                              ? index - 1
                              : index;
                          final msg = state.messages[msgIndex];
                          final colors = Theme.of(context).colorScheme;
                          final statusIcon = _statusIcon(msg, colors);
                          final timeLabel = _formatTime(msg.sentAt);
                          return Align(
                            alignment: msg.isMine
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: GestureDetector(
                              onLongPress:
                                  msg.isMine &&
                                      msg.seq > 0 &&
                                      msg.seq < kLocalSeqId &&
                                      msg.status == MessageDeliveryStatus.sent
                                  ? () => _confirmDelete(context, msg.seq)
                                  : null,
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: msg.isMine
                                      ? colors.primaryContainer
                                      : colors.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Flexible(child: Text(msg.text)),
                                    if (timeLabel != null) ...[
                                      const SizedBox(width: 8),
                                      Text(
                                        timeLabel,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: colors.onSurface
                                                  .withValues(alpha: 0.55),
                                            ),
                                      ),
                                    ],
                                    if (statusIcon != null) ...[
                                      const SizedBox(width: 4),
                                      statusIcon,
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
              BlocBuilder<ChatCubit, ChatState>(
                builder: (context, state) {
                  return SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              minLines: 1,
                              maxLines: 4,
                              textInputAction: TextInputAction.send,
                              onChanged: (value) => context
                                  .read<ChatCubit>()
                                  .onComposerChanged(value),
                              onSubmitted: state.sending
                                  ? null
                                  : (_) => _send(context),
                              decoration: InputDecoration(
                                hintText: l10n.messageHint,
                                border: const OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed: state.sending
                                ? null
                                : () => _send(context),
                            icon: state.sending
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.send),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
