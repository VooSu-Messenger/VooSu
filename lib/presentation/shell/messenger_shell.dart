import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/config/feature_flags.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/core/theme/breakpoints.dart';
import 'package:voosu/core/theme/surface_tokens.dart';
import 'package:voosu/core/util/document_title.dart';
import 'package:voosu/data/local/chat_folders_store.dart';
import 'package:voosu/presentation/screens/chats/chats_cubit.dart';
import 'package:voosu/presentation/screens/chats/chats_header_menu.dart';
import 'package:voosu/presentation/screens/chats/chats_list_view.dart';

class MessengerShell extends StatelessWidget {
  const MessengerShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final wide = AppBreakpoints.isWide(width);

        final state = GoRouterState.of(context);
        final path = state.uri.path;
        final titleParam = state.uri.queryParameters['title'];
        final chatTitle = titleParam != null
            ? Uri.decodeComponent(titleParam)
            : null;
        _syncDocumentTitle(context, path, chatTitle);

        if (!wide) {
          return child;
        }

        final selected = path.startsWith('/chat/')
            ? Uri.decodeComponent(state.pathParameters['id'] ?? '')
            : null;

        final showListColumn = path == '/home' ||
            path.startsWith('/chat/') ||
            path.startsWith('/settings');

        return BlocProvider(
          create: (_) => getIt<ChatsCubit>()..start(),
          child: ColoredBox(
            color: AppColors.bgRail,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showListColumn)
                  StreamBuilder<void>(
                    stream: getIt<ChatFoldersStore>().changes,
                    builder: (context, _) {
                      final hasFolders = FeatureFlags.foldersEnabled &&
                          getIt<ChatFoldersStore>().folders.isNotEmpty;
                      return SizedBox(
                        width: hasFolders
                            ? SurfaceTokens.listWithFoldersWidth
                            : SurfaceTokens.listColumnWidth,
                        child: ColoredBox(
                          color: AppColors.bgList,
                          child: _WideChatsColumn(
                            selectedTopicId: selected,
                            path: path,
                          ),
                        ),
                      );
                    },
                  ),
                const ColoredBox(
                  color: AppColors.divider,
                  child: SizedBox(width: 1),
                ),
                Expanded(
                  child: ColoredBox(
                    color: AppColors.bgChat,
                    child: path == '/home'
                        ? const _EmptyChatPane()
                        : child,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static void _syncDocumentTitle(
    BuildContext context,
    String path,
    String? chatTitle,
  ) {
    final l10n = context.l10n;
    final String title;
    if (path.startsWith('/settings')) {
      title = '${l10n.settings} · ${l10n.appTitle}';
    } else if (path.contains('/chat/')) {
      title = '${chatTitle ?? l10n.chats} · ${l10n.appTitle}';
    } else {
      title = '${l10n.chats} · ${l10n.appTitle}';
    }
    setDocumentTitle(title);
  }
}

class _WideChatsColumn extends StatelessWidget {
  const _WideChatsColumn({
    this.selectedTopicId,
    required this.path,
  });

  final String? selectedTopicId;
  final String path;

  @override
  Widget build(BuildContext context) {
    return BlocListener<ChatsCubit, ChatsState>(
      listenWhen: (prev, next) =>
          next.createdTopicId != null &&
          next.createdTopicId != prev.createdTopicId,
      listener: (context, state) {
        final topicId = state.createdTopicId;
        if (topicId == null) return;
        String? title;
        for (final c in state.chats) {
          if (c.id == topicId) {
            title = c.title;
            break;
          }
        }
        context.read<ChatsCubit>().consumeCreatedTopic();
        context.go(
          '/chat/${Uri.encodeComponent(topicId)}'
          '?title=${Uri.encodeComponent(title ?? topicId)}',
        );
      },
      child: ColoredBox(
        color: AppColors.bgList,
        child: ChatsListView(
          embedded: true,
          selectedTopicId: selectedTopicId,
          headerTrailing: ChatsHeaderMenu(path: path),
        ),
      ),
    );
  }
}

class _EmptyChatPane extends StatelessWidget {
  const _EmptyChatPane();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.forum_outlined,
            size: 48,
            color: AppColors.textSecondary.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.selectChat,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Выберите чат слева',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
