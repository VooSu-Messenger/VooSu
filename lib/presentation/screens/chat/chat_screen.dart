import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/core/theme/breakpoints.dart';
import 'package:voosu/core/theme/surface_tokens.dart';
import 'package:voosu/core/util/chat_time_format.dart';
import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/entities/message_delivery_status.dart';
import 'package:voosu/presentation/screens/chat/chat_cubit.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';
import 'package:voosu/presentation/widgets/avatar_placeholder.dart';
import 'package:voosu/presentation/widgets/chat/attachment_tile.dart';
import 'package:voosu/presentation/widgets/chat/connection_banner.dart';
import 'package:voosu/presentation/widgets/chat/date_separator.dart';
import 'package:voosu/presentation/widgets/chat/chat_info_modal.dart';
import 'package:voosu/presentation/widgets/chat/chat_search_sheet.dart';
import 'package:voosu/presentation/widgets/chat/forward_chat_picker_sheet.dart';
import 'package:voosu/presentation/widgets/chat/message_actions_sheet.dart';
import 'package:voosu/presentation/widgets/message_composer.dart';
import 'package:voosu/presentation/widgets/skeleton.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.topicId, required this.title});

  final String topicId;
  final String title;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final TextEditingController _controller;
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();
  late ChatCubit _cubit;
  bool _draftLoaded = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _cubit = getIt<ChatCubit>(param1: widget.topicId)..start();
    _requestComposerFocus();
  }

  @override
  void didUpdateWidget(ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.topicId != widget.topicId) {
      final previous = _cubit;
      _cubit = getIt<ChatCubit>(param1: widget.topicId)..start();
      unawaited(previous.close());
      _draftLoaded = false;
      _controller.clear();
      _ensureDraft(_cubit);
      _requestComposerFocus();
    }
  }

  void _requestComposerFocus() {
    if (kIsWeb ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _ensureDraft(ChatCubit cubit) {
    if (_draftLoaded) return;
    _draftLoaded = true;
    final draft = cubit.initialDraft();
    if (draft != null && draft.isNotEmpty) {
      _controller.text = draft;
      _controller.selection = TextSelection.collapsed(offset: draft.length);
    }
  }

  Future<void> _send(BuildContext context) async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    final cubit = context.read<ChatCubit>();
    final wasEditing = cubit.state.editTarget != null;
    await cubit.send(text);
    if (cubit.state.error != null) return;
    _controller.clear();
    if (wasEditing) _restoreDraft(cubit);
  }

  void _restoreDraft(ChatCubit cubit) {
    final draft = cubit.initialDraft() ?? '';
    _controller.text = draft;
    _controller.selection = TextSelection.collapsed(offset: draft.length);
  }

  void _startEdit(ChatMessage msg) {
    final cubit = _cubit;
    cubit.setEdit(msg);
    if (cubit.state.editTarget?.seq != msg.seq) return;
    _controller.text = msg.text;
    _controller.selection = TextSelection.collapsed(offset: msg.text.length);
    _focusNode.requestFocus();
  }

  void _cancelEdit() {
    _cubit.clearEdit();
    _controller.clear();
    _restoreDraft(_cubit);
  }

  List<ChatMessage> _visibleMessages(List<ChatMessage> all) {
    final hidden = <int>{};
    for (final m in all) {
      final target = m.editsSeq;
      if (target == null) continue;
      for (final o in all) {
        if (o.seq == target && o.fromUserId == m.fromUserId) {
          hidden.add(o.seq);
          break;
        }
      }
    }
    if (hidden.isEmpty) return all;
    return all.where((m) => !hidden.contains(m.seq)).toList();
  }

  Widget? _statusIcon(ChatMessage msg) {
    if (!msg.isMine) return null;
    return switch (msg.status) {
      MessageDeliveryStatus.queued || MessageDeliveryStatus.sending => Icon(
        Icons.schedule,
        size: 14,
        color: AppColors.text.withValues(alpha: 0.65),
      ),
      MessageDeliveryStatus.failed => const Icon(
        Icons.error_outline,
        size: 14,
        color: AppColors.error,
      ),
      MessageDeliveryStatus.sent => Icon(
        Icons.done,
        size: 14,
        color: AppColors.text.withValues(alpha: 0.65),
      ),
      MessageDeliveryStatus.delivered => Icon(
        Icons.done_all,
        size: 14,
        color: AppColors.text.withValues(alpha: 0.65),
      ),
      MessageDeliveryStatus.read => const Icon(
        Icons.done_all,
        size: 14,
        color: AppColors.accent,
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

  void _goBack(BuildContext context) {
    final wide = AppBreakpoints.isWide(MediaQuery.sizeOf(context).width);
    if (wide) {
      context.go('/home');
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  void _openPeerOrGroup(
    BuildContext context, {
    required bool online,
    String? photoFileId,
  }) {
    showChatInfoModal(
      context,
      topicId: widget.topicId,
      title: widget.title,
      online: online,
      photoFileId: photoFileId,
    );
  }

  Future<void> _openSearch(BuildContext context) async {
    final cubit = _cubit;
    final hit = await showChatSearchSheet(context, search: cubit.searchInChat);
    if (hit == null || !mounted) return;
    _jumpToMessage(hit.seq, hit.text);
  }

  void _jumpToMessage(int seq, String preview) {
    final messages = _cubit.state.messages;
    final index = messages.indexWhere((m) => m.seq == seq);
    if (index < 0 || !_scrollController.hasClients) {
      final text = preview.length > 80
          ? '${preview.substring(0, 80)}...'
          : preview;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Сообщение #$seq вне загруженной истории: $text'),
        ),
      );
      return;
    }
    final position = _scrollController.position;
    final ratio = messages.length <= 1 ? 0.0 : index / (messages.length - 1);
    final target = (position.maxScrollExtent * ratio).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    unawaited(
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      ),
    );
  }

  String _snippet(String text, {int max = 70}) {
    final oneLine = text.replaceAll('\n', ' ').trim();
    return oneLine.length <= max ? oneLine : '${oneLine.substring(0, max)}...';
  }

  Future<void> _forwardMessage(BuildContext context, ChatMessage msg) async {
    final cubit = context.read<ChatCubit>();
    final dests = await showForwardChatPickerSheet(
      context: context,
      chats: cubit.watchChats(),
    );
    if (dests == null || dests.isEmpty || !context.mounted) {
      return;
    }
    await cubit.forwardMessage(msg.seq, dests);
    if (!context.mounted) {
      return;
    }
    if (cubit.state.error == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.forwarded)));
    }
  }

  Widget _messageBody(ChatMessage msg, List<ChatMessage> all) {
    final l10n = context.l10n;
    final replySeq = msg.replyToSeq;
    ChatMessage? replied;
    if (replySeq != null) {
      for (final m in all) {
        if (m.seq == replySeq) {
          replied = m;
          break;
        }
      }
    }
    final attachment = msg.attachment;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (msg.isForward)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              l10n.forwardedFrom(msg.forwardName ?? msg.forwardFrom ?? ''),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.accent.withValues(alpha: 0.9),
              ),
            ),
          ),
        if (replySeq != null)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.only(left: 8),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: AppColors.accent, width: 2),
              ),
            ),
            child: Text(
              replied != null
                  ? 'ответ на: ${_snippet(replied.text)}'
                  : 'ответ на сообщение #$replySeq',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.text.withValues(alpha: 0.7),
              ),
            ),
          ),
        if (attachment != null)
          AttachmentTile(attachment: attachment)
        else
          Text(msg.text, style: const TextStyle(height: 1.35)),
        if (msg.isEdit)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              'изменено',
              style: TextStyle(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: AppColors.text.withValues(alpha: 0.55),
              ),
            ),
          ),
      ],
    );
  }

  String? _subtitle(ChatState state, dynamic l10n) {
    if (state.peerTyping) return l10n.typing as String;
    if (!widget.topicId.startsWith('grp')) {
      if (state.peerOnline) return l10n.online as String;
      final seen = state.peerLastSeen;
      if (seen != null) return formatLastSeenRu(seen);
      return l10n.lastSeenPlaceholder as String;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isGroup = widget.topicId.startsWith('grp');
    return BlocProvider<ChatCubit>.value(
      value: _cubit,
      child: Builder(
        builder: (context) {
          _ensureDraft(context.read<ChatCubit>());
          return BlocListener<ChatCubit, ChatState>(
            listenWhen: (prev, next) => !prev.left && next.left,
            listener: (context, state) => _goBack(context),
            child: BlocBuilder<ChatCubit, ChatState>(
              buildWhen: (prev, next) =>
                  prev.peerTyping != next.peerTyping ||
                  prev.peerOnline != next.peerOnline ||
                  prev.peerLastSeen != next.peerLastSeen ||
                  prev.replyTo != next.replyTo ||
                  prev.editTarget != next.editTarget ||
                  prev.attachProgress != next.attachProgress ||
                  prev.photoFileId != next.photoFileId ||
                  prev.composerLocked != next.composerLocked ||
                  prev.connectionStatus != next.connectionStatus ||
                  prev.sending != next.sending,
              builder: (context, headerState) {
                final wide = AppBreakpoints.isWide(
                  MediaQuery.sizeOf(context).width,
                );
                return AppScaffold(
                  title: widget.title,
                  subtitle: _subtitle(headerState, l10n),
                  onTitleTap: () => _openPeerOrGroup(
                    context,
                    online: headerState.peerOnline,
                    photoFileId: headerState.photoFileId,
                  ),
                  backgroundColor: AppColors.bgChat,
                  appBarColor: AppColors.bgChat,
                  actions: [
                    IconButton(
                      tooltip: 'Поиск по чату',
                      onPressed: () => _openSearch(context),
                      icon: const Icon(Icons.search),
                    ),
                  ],
                  automaticallyImplyLeading: !wide,
                  leading: wide
                      ? null
                      : IconButton(
                          onPressed: () => _goBack(context),
                          icon: const Icon(Icons.arrow_back),
                        ),
                  titleLeading: AvatarPlaceholder(
                    title: widget.title,
                    size: 32,
                    isGroup: isGroup,
                    online: !isGroup && headerState.peerOnline,
                    photoFileId: headerState.photoFileId,
                  ),
                  body: Column(
                    children: [
                      ConnectionBanner(
                        status: headerState.connectionStatus,
                        onRetry: () => context.read<ChatCubit>().retryConnect(),
                      ),
                      Expanded(
                        child: BlocBuilder<ChatCubit, ChatState>(
                          builder: (context, state) {
                            if (state.loading && state.messages.isEmpty) {
                              return const SkeletonList(count: 6);
                            }
                            if (state.error != null && state.messages.isEmpty) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        state.error!,
                                        textAlign: TextAlign.center,
                                      ),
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
                              return Center(
                                child: Text(
                                  l10n.noMessages,
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                              );
                            }
                            final messages = _visibleMessages(state.messages);
                            return NotificationListener<ScrollNotification>(
                              onNotification: (notification) {
                                if (notification is! ScrollUpdateNotification &&
                                    notification is! OverscrollNotification) {
                                  return false;
                                }
                                final metrics = notification.metrics;
                                if (metrics.pixels <=
                                    metrics.minScrollExtent + 80) {
                                  context.read<ChatCubit>().loadEarlier();
                                }
                                return false;
                              },
                              child: ListView.builder(
                                controller: _scrollController,
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  8,
                                  12,
                                  12,
                                ),
                                itemCount:
                                    messages.length +
                                    (state.loadingEarlier ? 1 : 0),
                                itemBuilder: (context, index) {
                                  if (state.loadingEarlier && index == 0) {
                                    return const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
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
                                  final msg = messages[msgIndex];
                                  final prev = msgIndex > 0
                                      ? messages[msgIndex - 1]
                                      : null;
                                  final showDate = !isSameChatDay(
                                    prev?.sentAt,
                                    msg.sentAt,
                                  );
                                  final statusIcon = _statusIcon(msg);
                                  final timeLabel = _formatTime(msg.sentAt);
                                  final msgKey =
                                      msg.clientId ??
                                      '${widget.topicId}:${msg.seq}';
                                  return Column(
                                    key: ValueKey(msgKey),
                                    children: [
                                      if (showDate && msg.sentAt != null)
                                        DateSeparator(
                                          label: formatChatDateLabel(
                                            msg.sentAt!,
                                          ),
                                        ),
                                      Align(
                                        alignment: msg.isMine
                                            ? Alignment.centerRight
                                            : Alignment.centerLeft,
                                        child: _HoverMessageBubble(
                                          onActions: () =>
                                              showMessageActionsSheet(
                                                context: context,
                                                message: msg,
                                                onDelete: () => context
                                                    .read<ChatCubit>()
                                                    .deleteMessage(msg.seq),
                                                onEdit: () => _startEdit(msg),
                                                onReply: () {
                                                  context
                                                      .read<ChatCubit>()
                                                      .setReply(msg);
                                                  _focusNode.requestFocus();
                                                },
                                                onForward: () =>
                                                    _forwardMessage(
                                                      context,
                                                      msg,
                                                    ),
                                              ),
                                          child: Container(
                                            constraints: BoxConstraints(
                                              maxWidth:
                                                  MediaQuery.sizeOf(context)
                                                      .width *
                                                  0.78,
                                            ),
                                            margin: const EdgeInsets.symmetric(
                                              vertical: 3,
                                            ),
                                            padding: const EdgeInsets.fromLTRB(
                                              12,
                                              8,
                                              10,
                                              6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: msg.isMine
                                                  ? AppColors.bubbleMine
                                                  : AppColors.bubblePeer,
                                              borderRadius: BorderRadius.only(
                                                topLeft: const Radius.circular(
                                                  SurfaceTokens.radiusBubble,
                                                ),
                                                topRight: const Radius.circular(
                                                  SurfaceTokens.radiusBubble,
                                                ),
                                                bottomLeft: Radius.circular(
                                                  msg.isMine
                                                      ? SurfaceTokens
                                                            .radiusBubble
                                                      : 4,
                                                ),
                                                bottomRight: Radius.circular(
                                                  msg.isMine
                                                      ? 4
                                                      : SurfaceTokens
                                                            .radiusBubble,
                                                ),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [
                                                Flexible(
                                                  child: _messageBody(
                                                    msg,
                                                    state.messages,
                                                  ),
                                                ),
                                                if (timeLabel != null) ...[
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    timeLabel,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .labelSmall
                                                        ?.copyWith(
                                                          color: AppColors.text
                                                              .withValues(
                                                                alpha: 0.55,
                                                              ),
                                                        ),
                                                  ),
                                                ],
                                                if (statusIcon != null) ...[
                                                  const SizedBox(width: 4),
                                                  statusIcon,
                                                ] else if (msg.isMine) ...[
                                                  const SizedBox(width: 4),
                                                  const SkeletonBox(
                                                    width: 14,
                                                    height: 10,
                                                    borderRadius:
                                                        BorderRadius.all(
                                                          Radius.circular(4),
                                                        ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      ),
                      MessageComposer(
                        controller: _controller,
                        focusNode: _focusNode,
                        hintText: headerState.composerLocked
                            ? l10n.composerLocked
                            : l10n.messageHint,
                        enabled: !headerState.composerLocked,
                        sending: headerState.sending,
                        onChanged: (value) =>
                            context.read<ChatCubit>().onComposerChanged(value),
                        onSend:
                            headerState.sending || headerState.composerLocked
                            ? null
                            : () => _send(context),
                        onAttach: () => context.read<ChatCubit>().attachImage(),
                        uploadProgress: headerState.attachProgress,
                        header: headerState.editTarget != null
                            ? _ReplyBanner(
                                message: headerState.editTarget!,
                                title: 'Редактирование',
                                icon: Icons.edit_outlined,
                                closeTooltip: 'Отменить правку',
                                onClose: _cancelEdit,
                              )
                            : headerState.replyTo == null
                            ? null
                            : _ReplyBanner(
                                message: headerState.replyTo!,
                                onClose: () =>
                                    context.read<ChatCubit>().clearReply(),
                              ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _HoverMessageBubble extends StatefulWidget {
  const _HoverMessageBubble({required this.child, required this.onActions});

  final Widget child;
  final VoidCallback onActions;

  @override
  State<_HoverMessageBubble> createState() => _HoverMessageBubbleState();
}

class _HoverMessageBubbleState extends State<_HoverMessageBubble> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onLongPress: widget.onActions,
        onSecondaryTap: widget.onActions,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            widget.child,
            if (_hovered)
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  visualDensity: VisualDensity.compact,
                  iconSize: 16,
                  onPressed: widget.onActions,
                  icon: const Icon(Icons.more_horiz),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReplyBanner extends StatelessWidget {
  const _ReplyBanner({
    required this.message,
    required this.onClose,
    this.title = 'Ответ на сообщение',
    this.icon = Icons.reply_rounded,
    this.closeTooltip = 'Отменить ответ',
  });

  final ChatMessage message;
  final String title;
  final IconData icon;
  final String closeTooltip;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final text = message.text.replaceAll('\n', ' ').trim();
    final snippet = text.length <= 90 ? text : '${text.substring(0, 90)}...';
    return Container(
      color: AppColors.bgElevated,
      padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  snippet,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: closeTooltip,
            visualDensity: VisualDensity.compact,
            onPressed: onClose,
            icon: const Icon(Icons.close, size: 18),
          ),
        ],
      ),
    );
  }
}
