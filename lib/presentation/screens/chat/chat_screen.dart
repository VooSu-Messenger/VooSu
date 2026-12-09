import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/core/theme/breakpoints.dart';
import 'package:voosu/core/theme/surface_tokens.dart';
import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/entities/message_delivery_status.dart';
import 'package:voosu/presentation/screens/chat/chat_cubit.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';
import 'package:voosu/presentation/widgets/avatar_placeholder.dart';
import 'package:voosu/presentation/widgets/chat/connection_banner.dart';
import 'package:voosu/presentation/widgets/chat/date_separator.dart';
import 'package:voosu/presentation/widgets/chat/chat_info_modal.dart';
import 'package:voosu/presentation/widgets/chat/message_actions_sheet.dart';
import 'package:voosu/presentation/widgets/message_composer.dart';
import 'package:voosu/presentation/widgets/skeleton.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.topicId,
    required this.title,
  });

  final String topicId;
  final String title;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final TextEditingController _controller;
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();
  bool _draftLoaded = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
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
    await context.read<ChatCubit>().send(text);
    _controller.clear();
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

  void _openPeerOrGroup(BuildContext context, {required bool online}) {
    showChatInfoModal(
      context,
      topicId: widget.topicId,
      title: widget.title,
      online: online,
    );
  }

  String? _subtitle(ChatState state, dynamic l10n) {
    if (state.peerTyping) return l10n.typing as String;
    if (!widget.topicId.startsWith('grp')) {
      if (state.peerOnline) return l10n.online as String;
      return l10n.lastSeenPlaceholder as String;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isGroup = widget.topicId.startsWith('grp');
    return BlocProvider(
      create: (_) => getIt<ChatCubit>(param1: widget.topicId)..start(),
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
                  ),
                  backgroundColor: AppColors.bgChat,
                  appBarColor: AppColors.bgChat,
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
                  ),
                  body: Column(
                    children: [
                      ConnectionBanner(
                        status: headerState.connectionStatus,
                        onRetry: () =>
                            context.read<ChatCubit>().retryConnect(),
                      ),
                      Expanded(
                        child: BlocBuilder<ChatCubit, ChatState>(
                          builder: (context, state) {
                            if (state.loading && state.messages.isEmpty) {
                              return const SkeletonList(count: 6);
                            }
                            if (state.error != null &&
                                state.messages.isEmpty) {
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
                                        onPressed: () => context
                                            .read<ChatCubit>()
                                            .start(),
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
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                ),
                              );
                            }
                            return NotificationListener<ScrollNotification>(
                              onNotification: (notification) {
                                if (notification
                                        is! ScrollUpdateNotification &&
                                    notification
                                        is! OverscrollNotification) {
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
                                itemCount: state.messages.length +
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
                                  final msg = state.messages[msgIndex];
                                  final prev = msgIndex > 0
                                      ? state.messages[msgIndex - 1]
                                      : null;
                                  final showDate = !isSameChatDay(
                                    prev?.sentAt,
                                    msg.sentAt,
                                  );
                                  final statusIcon = _statusIcon(msg);
                                  final timeLabel = _formatTime(msg.sentAt);
                                  return Column(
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
                                          ),
                                          child: Container(
                                            constraints: BoxConstraints(
                                              maxWidth: MediaQuery.sizeOf(
                                                    context,
                                                  ).width *
                                                  0.78,
                                            ),
                                            margin:
                                                const EdgeInsets.symmetric(
                                              vertical: 3,
                                            ),
                                            padding:
                                                const EdgeInsets.fromLTRB(
                                              12,
                                              8,
                                              10,
                                              6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: msg.isMine
                                                  ? AppColors.bubbleMine
                                                  : AppColors.bubblePeer,
                                              borderRadius:
                                                  BorderRadius.only(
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
                                                  child: Text(
                                                    msg.text,
                                                    style: const TextStyle(
                                                      height: 1.35,
                                                    ),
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
                                                          color: AppColors
                                                              .text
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
                        onChanged: (value) => context
                            .read<ChatCubit>()
                            .onComposerChanged(value),
                        onSend: headerState.sending ||
                                headerState.composerLocked
                            ? null
                            : () => _send(context),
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
  const _HoverMessageBubble({
    required this.child,
    required this.onActions,
  });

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
