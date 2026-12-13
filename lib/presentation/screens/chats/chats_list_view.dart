import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/config/feature_flags.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/core/theme/breakpoints.dart';
import 'package:voosu/core/theme/surface_tokens.dart';
import 'package:voosu/core/util/chat_time_format.dart';
import 'package:voosu/data/local/chat_folders_store.dart';
import 'package:voosu/data/local/draft_store.dart';
import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/presentation/screens/chats/chat_folders_bar.dart';
import 'package:voosu/presentation/screens/chats/chats_cubit.dart';
import 'package:voosu/presentation/screens/search/search_cubit.dart';
import 'package:voosu/presentation/screens/search/search_results_panel.dart';
import 'package:voosu/presentation/widgets/avatar_placeholder.dart';
import 'package:voosu/presentation/widgets/pressable_scale.dart';
import 'package:voosu/presentation/widgets/skeleton.dart';

class ChatsListView extends StatefulWidget {
  const ChatsListView({
    super.key,
    this.selectedTopicId,
    this.embedded = false,
    this.headerTrailing,
  });

  final String? selectedTopicId;
  final bool embedded;
  final Widget? headerTrailing;

  @override
  State<ChatsListView> createState() => _ChatsListViewState();
}

class _ChatsListViewState extends State<ChatsListView> {
  late final ChatFoldersStore _folders;
  late final SearchCubit _searchCubit;
  late final TextEditingController _searchController;
  StreamSubscription<void>? _foldersSub;

  @override
  void initState() {
    super.initState();
    _folders = getIt<ChatFoldersStore>();
    _searchCubit = getIt<SearchCubit>();
    _searchController = TextEditingController();
    _foldersSub = _folders.changes.listen((_) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    });
  }

  @override
  void dispose() {
    _foldersSub?.cancel();
    _searchController.dispose();
    unawaited(_searchCubit.close());
    super.dispose();
  }

  void _openChat(BuildContext context, String id, String title) {
    final wide = AppBreakpoints.isWide(MediaQuery.sizeOf(context).width);
    final path =
        '/chat/${Uri.encodeComponent(id)}?title=${Uri.encodeComponent(title)}';
    if (wide || widget.embedded) {
      context.go(path);
    } else {
      context.push(path);
    }
  }

  void _clearSearch() {
    _searchController.clear();
    _searchCubit.setQuery('');
    FocusScope.of(context).unfocus();
  }

  List<Chat> _filtered(List<Chat> chats) {
    if (!FeatureFlags.foldersEnabled) return chats;
    final folderId = _folders.selectedId;
    if (folderId == ChatFoldersStore.allId) return chats;
    ChatFolder? folder;
    for (final item in _folders.folders) {
      if (item.id == folderId) {
        folder = item;
        break;
      }
    }
    final ids = folder?.topicIds ?? const <String>{};
    return chats.where((c) => ids.contains(c.id)).toList(growable: false);
  }

  Future<void> _pickFoldersForChat(BuildContext context, Chat chat) async {
    final l10n = context.l10n;
    final folders = _folders.folders;
    if (folders.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.noFolders)));
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.bgList,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SurfaceTokens.radiusLg),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return ListView(
                shrinkWrap: true,
                children: [
                  for (final folder in folders)
                    CheckboxListTile(
                      value: _folders.containsChat(folder.id, chat.id),
                      title: Text(folder.name),
                      secondary: const Icon(Icons.folder_outlined),
                      onChanged: (checked) async {
                        await _folders.setChatInFolder(
                          folderId: folder.id,
                          topicId: chat.id,
                          included: checked ?? false,
                        );
                        setSheetState(() {});
                        if (mounted) setState(() {});
                      },
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _showChatMenu(BuildContext context, Chat chat) async {
    if (_folders.folders.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.noFolders)));
      return;
    }
    await _pickFoldersForChat(context, chat);
  }

  Widget _buildChatList(BuildContext context, ChatsState state) {
    final l10n = context.l10n;
    final drafts = getIt<DraftStore>();
    final chats = _filtered(state.chats);

    if (state.chats.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.noChats,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      );
    }
    if (chats.isEmpty) {
      return Center(
        child: Text(
          l10n.nothingFound,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: AppColors.textSecondary),
        ),
      );
    }

    return StreamBuilder<void>(
      stream: drafts.changes,
      builder: (context, _) {
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 4),
          itemCount: chats.length,
          itemBuilder: (context, index) {
            final chat = chats[index];
            final draft = drafts.get(chat.id);
            final preview = draft ?? chat.lastMessagePreview?.trim();
            final unread = chat.unread;
            final isGroup = chat.id.startsWith('grp');
            final selected = widget.selectedTopicId == chat.id;
            final timeLabel = formatChatListTime(chat.touched);
            return _ChatRow(
              selected: selected,
              onTap: () => _openChat(context, chat.id, chat.title),
              onLongPress: FeatureFlags.foldersEnabled
                  ? () => _showChatMenu(context, chat)
                  : null,
              leading: AvatarPlaceholder(
                title: chat.title,
                isGroup: isGroup,
                online: !isGroup && chat.online,
                photoFileId: chat.photoFileId,
                size: 40,
              ),
              title: chat.title,
              timeLabel: timeLabel,
              preview: preview,
              draftPrefix: draft != null ? '${l10n.draft}: ' : null,
              unread: unread,
              onMenu: FeatureFlags.foldersEnabled
                  ? () => _showChatMenu(context, chat)
                  : null,
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocProvider.value(
      value: _searchCubit,
      child: Material(
        color: AppColors.bgList,
        child: BlocBuilder<ChatsCubit, ChatsState>(
          builder: (context, state) {
            if (state.loading && state.chats.isEmpty) {
              return const SkeletonList();
            }
            if (state.error != null && state.chats.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(state.error!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => context.read<ChatsCubit>().start(),
                        child: Text(l10n.retry),
                      ),
                    ],
                  ),
                ),
              );
            }

            final hasFolders =
                FeatureFlags.foldersEnabled && _folders.folders.isNotEmpty;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasFolders) ...[
                  const ChatFoldersBar(),
                  const ColoredBox(
                    color: AppColors.divider,
                    child: SizedBox(width: 1),
                  ),
                ],
                Expanded(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                textInputAction: TextInputAction.search,
                                decoration: InputDecoration(
                                  hintText: l10n.search,
                                  prefixIcon: const Icon(
                                    Icons.search,
                                    size: 20,
                                  ),
                                  suffixIcon:
                                      ValueListenableBuilder<TextEditingValue>(
                                        valueListenable: _searchController,
                                        builder: (context, value, _) {
                                          if (value.text.isEmpty) {
                                            return const SizedBox.shrink();
                                          }
                                          return IconButton(
                                            tooltip: l10n.cancel,
                                            onPressed: _clearSearch,
                                            icon: const Icon(
                                              Icons.close,
                                              size: 18,
                                            ),
                                          );
                                        },
                                      ),
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                ),
                                onChanged: _searchCubit.setQuery,
                              ),
                            ),
                            if (widget.headerTrailing != null) ...[
                              const SizedBox(width: 8),
                              widget.headerTrailing!,
                            ],
                          ],
                        ),
                      ),
                      const ColoredBox(
                        color: AppColors.divider,
                        child: SizedBox(height: 1, width: double.infinity),
                      ),
                      if (state.error != null)
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(child: Text(state.error!)),
                              TextButton(
                                onPressed: () =>
                                    context.read<ChatsCubit>().start(),
                                child: Text(l10n.ok),
                              ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: BlocBuilder<SearchCubit, SearchState>(
                          buildWhen: (prev, next) =>
                              prev.isEmptyQuery != next.isEmptyQuery,
                          builder: (context, searchState) {
                            if (!searchState.isEmptyQuery) {
                              return SearchResultsPanel(onOpenChat: _openChat);
                            }
                            return _buildChatList(context, state);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ChatRow extends StatefulWidget {
  const _ChatRow({
    required this.selected,
    required this.onTap,
    required this.leading,
    required this.title,
    required this.timeLabel,
    required this.preview,
    required this.draftPrefix,
    required this.unread,
    this.onLongPress,
    this.onMenu,
  });

  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget leading;
  final String title;
  final String timeLabel;
  final String? preview;
  final String? draftPrefix;
  final int unread;
  final VoidCallback? onMenu;

  @override
  State<_ChatRow> createState() => _ChatRowState();
}

class _ChatRowState extends State<_ChatRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.selected
        ? AppColors.accent.withValues(alpha: 0.16)
        : _hovered
        ? AppColors.bgElevated.withValues(alpha: 0.55)
        : Colors.transparent;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: PressableScale(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: SurfaceTokens.smRadius,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              widget.leading,
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        if (widget.timeLabel.isNotEmpty)
                          Text(
                            widget.timeLabel,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                      ],
                    ),
                    if (widget.preview != null &&
                        widget.preview!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text.rich(
                        TextSpan(
                          children: [
                            if (widget.draftPrefix != null)
                              TextSpan(
                                text: widget.draftPrefix,
                                style: TextStyle(
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w600,
                                  fontSize: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.fontSize,
                                ),
                              ),
                            TextSpan(
                              text: widget.preview,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.unread > 0)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: SurfaceTokens.pillRadius,
                  ),
                  child: Text(
                    widget.unread > 99 ? '99+' : '${widget.unread}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else if (_hovered && widget.onMenu != null)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: widget.onMenu,
                  icon: const Icon(
                    Icons.more_vert,
                    size: 18,
                    color: AppColors.hint,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
