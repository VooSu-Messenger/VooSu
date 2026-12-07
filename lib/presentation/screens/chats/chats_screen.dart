import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/presentation/screens/chats/chats_cubit.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  Future<void> _showCreateGroup(BuildContext context) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.createGroup),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: l10n.groupName,
              border: const OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.done,
            onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(controller.text),
              child: Text(l10n.create),
            ),
          ],
        );
      },
    );
    if (title == null || title.trim().isEmpty || !context.mounted) {
      return;
    }
    await context.read<ChatsCubit>().createGroup(title);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocProvider(
      create: (_) => getIt<ChatsCubit>()..start(),
      child: MultiBlocListener(
        listeners: [
          BlocListener<ChatsCubit, ChatsState>(
            listenWhen: (prev, next) => !prev.loggedOut && next.loggedOut,
            listener: (context, state) {
              context.go('/login');
            },
          ),
          BlocListener<ChatsCubit, ChatsState>(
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
              context.push(
                '/chat/${Uri.encodeComponent(topicId)}'
                '?title=${Uri.encodeComponent(title ?? topicId)}',
              );
            },
          ),
        ],
        child: AppScaffold(
          title: l10n.chats,
          floatingActionButton: BlocBuilder<ChatsCubit, ChatsState>(
            buildWhen: (prev, next) => prev.creatingGroup != next.creatingGroup,
            builder: (context, state) {
              return FloatingActionButton(
                tooltip: l10n.createGroup,
                onPressed: state.creatingGroup
                    ? null
                    : () => _showCreateGroup(context),
                child: state.creatingGroup
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.group_add),
              );
            },
          ),
          actions: [
            IconButton(
              tooltip: l10n.search,
              onPressed: () => context.push('/search'),
              icon: const Icon(Icons.search),
            ),
            IconButton(
              tooltip: l10n.settings,
              onPressed: () => context.push('/settings'),
              icon: const Icon(Icons.settings_outlined),
            ),
            BlocBuilder<ChatsCubit, ChatsState>(
              buildWhen: (prev, next) => prev.loggingOut != next.loggingOut,
              builder: (context, state) {
                return IconButton(
                  tooltip: l10n.logout,
                  onPressed: state.loggingOut
                      ? null
                      : () => context.read<ChatsCubit>().logout(),
                  icon: state.loggingOut
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.logout),
                );
              },
            ),
          ],
          body: BlocBuilder<ChatsCubit, ChatsState>(
            builder: (context, state) {
              if (state.loading && state.chats.isEmpty) {
                return const Center(child: CircularProgressIndicator());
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
              return Column(
                children: [
                  if (state.error != null)
                    MaterialBanner(
                      content: Text(state.error!),
                      actions: [
                        TextButton(
                          onPressed: () => context.read<ChatsCubit>().start(),
                          child: Text(l10n.ok),
                        ),
                      ],
                    ),
                  Expanded(
                    child: state.chats.isEmpty
                        ? Center(
                            child: Text(
                              l10n.noChats,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          )
                        : ListView.separated(
                            itemCount: state.chats.length,
                            separatorBuilder: (context, index) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final chat = state.chats[index];
                              final preview = chat.lastMessagePreview?.trim();
                              final unread = chat.unread;
                              final isGroup = chat.id.startsWith('grp');
                              return ListTile(
                                leading: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Icon(
                                      isGroup ? Icons.group : Icons.person,
                                    ),
                                    if (!isGroup && chat.online)
                                      Positioned(
                                        right: -1,
                                        bottom: -1,
                                        child: Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: AppColors.online,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Theme.of(context)
                                                  .scaffoldBackgroundColor,
                                              width: 1.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                title: Text(chat.title),
                                subtitle: preview == null || preview.isEmpty
                                    ? null
                                    : Text(
                                        preview,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                trailing: unread > 0
                                    ? Badge(
                                        label: Text(
                                          unread > 99 ? '99+' : '$unread',
                                        ),
                                      )
                                    : null,
                                onTap: () => context.push(
                                  '/chat/${Uri.encodeComponent(chat.id)}?title=${Uri.encodeComponent(chat.title)}',
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
