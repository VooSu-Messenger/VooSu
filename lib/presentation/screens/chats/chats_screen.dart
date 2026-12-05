import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/domain/usecases/auth/logout.dart';
import 'package:voosu/presentation/screens/chats/chats_cubit.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    await getIt<Logout>()();
    if (context.mounted) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ChatsCubit>()..start(),
      child: AppScaffold(
        title: 'Чаты',
        actions: [
          IconButton(
            tooltip: 'Поиск',
            onPressed: () => context.push('/search'),
            icon: const Icon(Icons.search),
          ),
          IconButton(
            tooltip: 'Выйти',
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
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
                        'Нет чатов.\nСоздайте группу кнопкой +',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    )
                    : ListView.separated(
                      itemCount: state.chats.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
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
        floatingActionButton: BlocBuilder<ChatsCubit, ChatsState>(
          builder: (context, state) {
            return FloatingActionButton(
              onPressed: state.creating
                ? null
                : () async {
                  final chat = await context.read<ChatsCubit>().createGroup();
                  if (chat != null && context.mounted) {
                    context.push(
                      '/chat/${Uri.encodeComponent(chat.id)}?title=${Uri.encodeComponent(chat.title)}',
                    );
                  }
                },
              child: state.creating
                ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                : const Icon(Icons.add),
            );
          },
        ),
      ),
    );
  }
}
