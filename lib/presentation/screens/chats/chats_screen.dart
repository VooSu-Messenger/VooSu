import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/presentation/screens/chats/chats_cubit.dart';
import 'package:voosu/presentation/screens/chats/chats_header_menu.dart';
import 'package:voosu/presentation/screens/chats/chats_list_view.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ChatsCubit>()..start(),
      child: BlocListener<ChatsCubit, ChatsState>(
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
        child: const Scaffold(
          backgroundColor: AppColors.bgList,
          body: SafeArea(
            child: ChatsListView(
              headerTrailing: ChatsHeaderMenu(pushRoutes: true),
            ),
          ),
        ),
      ),
    );
  }
}
