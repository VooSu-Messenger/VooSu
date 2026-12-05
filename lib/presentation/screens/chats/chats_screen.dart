import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/presentation/screens/chats/chats_cubit.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ChatsCubit>()..start(),
      child: BlocListener<ChatsCubit, ChatsState>(
        listenWhen: (prev, next) => !prev.loggedOut && next.loggedOut,
        listener: (context, state) {
          context.go('/login');
        },
        child: AppScaffold(
          title: 'Чаты',
          actions: [
            IconButton(
              tooltip: 'Поиск',
              onPressed: () => context.push('/search'),
              icon: const Icon(Icons.search),
            ),
            IconButton(
              tooltip: 'Настройки',
              onPressed: () => context.push('/settings'),
              icon: const Icon(Icons.settings_outlined),
            ),
            BlocBuilder<ChatsCubit, ChatsState>(
              buildWhen: (prev, next) => prev.loggingOut != next.loggingOut,
              builder: (context, state) {
                return IconButton(
                  tooltip: 'Выйти',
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
                          child: const Text('Повторить'),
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
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  Expanded(
                    child: state.chats.isEmpty
                        ? Center(
                            child: Text(
                              'Нет чатов.\nНайдите пользователя через поиск',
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
                              return ListTile(
                                title: Text(chat.title),
                                subtitle: Text(chat.id),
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
