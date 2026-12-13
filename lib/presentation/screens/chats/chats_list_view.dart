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

enum _ChatMenuAction { folders, mute, pin, archive, leave, deleteLocal }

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
  bool _showArchived = false;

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
    final byArchive = chats
        .where((c) => c.archived == _showArchived)
        .toList(growable: false);
    if (!FeatureFlags.foldersEnabled) return byArchive;
    final folderId = _folders.selectedId;
    if (folderId == ChatFoldersStore.allId) return byArchive;
    ChatFolder? folder;
    for (final item in _folders.folders) {
      if (item.id == folderId) {
        folder = item;
        break;
      }
    }
    final ids = folder?.topicIds ?? const <String>{};
    return byArchive.where((c) => ids.contains(c.id)).toList(growable: false);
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
    final isGroup = chat.id.startsWith('grp');
    final action = await showModalBottomSheet<_ChatMenuAction>(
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (FeatureFlags.foldersEnabled)
                ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: const Text('Папки'),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(_ChatMenuAction.folders),
                ),
              ListTile(
                leading: Icon(
                  chat.muted
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                ),
                title: Text(
                  chat.muted ? 'Включить уведомления' : 'Отключить уведомления',
                ),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_ChatMenuAction.mute),
              ),
              ListTile(
                leading: Icon(
                  chat.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                ),
                title: Text(chat.pinned ? 'Открепить' : 'Закрепить'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_ChatMenuAction.pin),
              ),
              ListTile(
                leading: Icon(
                  chat.archived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                ),
                title: Text(chat.archived ? 'Из архива' : 'В архив'),
                onTap: () =>
                    Navigator.of(sheetContext).pop(_ChatMenuAction.archive),
              ),
              if (isGroup)
                ListTile(
                  leading: const Icon(Icons.logout, color: AppColors.error),
                  title: const Text('Выйти из группы'),
                  onTap: () =>
                      Navigator.of(sheetContext).pop(_ChatMenuAction.leave),
                )
              else
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                  ),
                  title: const Text('Удалить чат на устройстве'),
                  onTap: () =>
                      Navigator.of(sheetContext)
                          .pop(_ChatMenuAction.deleteLocal),
                ),
            ],
          ),
        );
      },
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _ChatMenuAction.folders:
        if (_folders.folders.isEmpty) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(context.l10n.noFolders)));
          return;
        }
        await _pickFoldersForChat(context, chat);
      case _ChatMenuAction.mute:
        await _applyPrefs(context, chat.id, muted: !chat.muted);
      case _ChatMenuAction.pin:
        await _applyPrefs(context, chat.id, pinned: !chat.pinned);
      case _ChatMenuAction.archive:
        await _applyPrefs(context, chat.id, archived: !chat.archived);
      case _ChatMenuAction.leave:
        await _confirmAndRun(
          context,
          chat,
          title: 'Выйти из группы?',
          message:
              'Вы покинете «${chat.title}», локальная история будет удалена.',
          confirmLabel: 'Выйти',
          run: (cubit) => cubit.leaveChat(chat.id),
        );
      case _ChatMenuAction.deleteLocal:
        await _confirmAndRun(
          context,
          chat,
          title: 'Удалить чат?',
          message:
              'Переписка с «${chat.title}» будет удалена только на этом устройстве.',
          confirmLabel: 'Удалить',
          run: (cubit) => cubit.deleteLocal(chat.id),
        );
    }
  }

  Future<void> _applyPrefs(
    BuildContext context,
    String topicId, {
    bool? muted,
    bool? pinned,
    bool? archived,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<ChatsCubit>().setPrefs(
      topicId,
      muted: muted,
      pinned: pinned,
      archived: archived,
    );
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _confirmAndRun(
    BuildContext context,
    Chat chat, {
    required String title,
    required String message,
    required String confirmLabel,
    required Future<String?> Function(ChatsCubit cubit) run,
  }) async {
    final cubit = context.read<ChatsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final error = await run(cubit);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    if (widget.selectedTopicId == chat.id) {
      router.go('/home');
    }
  }

  Widget _buildChatList(BuildContext context, ChatsState state) {
    final l10n = context.l10n;
    final drafts = getIt<DraftStore>();
    final chats = _filtered(state.chats);
    final archivedCount = state.chats.where((c) => c.archived).length;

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
    if (chats.isEmpty && !_showArchived && archivedCount == 0) {
      return Center(
        child: Text(
          l10n.nothingFound,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: AppColors.textSecondary),
        ),
      );
    }

    final showArchiveRow = _showArchived || archivedCount > 0;

    return StreamBuilder<void>(
      stream: drafts.changes,
      builder: (context, _) {
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 4),
          itemCount: chats.length + (showArchiveRow ? 1 : 0),
          itemBuilder: (context, rawIndex) {
            if (showArchiveRow && rawIndex == 0) {
              return ListTile(
                dense: true,
                leading: Icon(
                  _showArchived ? Icons.arrow_back : Icons.archive_outlined,
                  color: AppColors.textSecondary,
                ),
                title: Text(
                  _showArchived ? 'Назад к чатам' : 'Архив ($archivedCount)',
                ),
                onTap: () => setState(() => _showArchived = !_showArchived),
              );
            }
            final index = showArchiveRow ? rawIndex - 1 : rawIndex;
            final chat = chats[index];
            final draft = drafts.get(chat.id);
            final preview = draft ?? chat.lastMessagePreview?.trim();
            final unread = chat.unread;
            final isGroup = chat.id.startsWith('grp');
            final selected = widget.selectedTopicId == chat.id;
            final timeLabel = formatChatListTime(chat.touched);
            return _ChatRow(
              key: ValueKey(chat.id),
              selected: selected,
              onTap: () => _openChat(context, chat.id, chat.title),
              onLongPress: () => _showChatMenu(context, chat),
              leading: AvatarPlaceholder(
                key: ValueKey('avatar-${chat.id}-${chat.photoFileId ?? ''}'),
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
              muted: chat.muted,
              pinned: chat.pinned,
              onMenu: () => _showChatMenu(context, chat),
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
    super.key,
    required this.selected,
    required this.onTap,
    required this.leading,
    required this.title,
    required this.timeLabel,
    required this.preview,
    required this.draftPrefix,
    required this.unread,
    this.muted = false,
    this.pinned = false,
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
  final bool muted;
  final bool pinned;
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
                        if (widget.muted)
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.notifications_off_outlined,
                              size: 14,
                              color: AppColors.hint,
                            ),
                          ),
                        if (widget.pinned)
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.push_pin,
                              size: 13,
                              color: AppColors.hint,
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
                    color: widget.muted ? AppColors.hint : AppColors.accent,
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
