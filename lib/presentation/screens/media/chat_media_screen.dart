import 'package:flutter/material.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/core/util/chat_time_format.dart';
import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/usecases/chat/observe_media_messages.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';
import 'package:voosu/presentation/widgets/chat/attachment_tile.dart';

Future<void> showChatMediaScreen(
  BuildContext context, {
  required String topicId,
  String title = 'Медиа',
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChatMediaScreen(topicId: topicId, title: title),
    ),
  );
}

class ChatMediaScreen extends StatelessWidget {
  const ChatMediaScreen({
    super.key,
    required this.topicId,
    this.title = 'Медиа',
  });

  final String topicId;
  final String title;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Медиа',
      subtitle: title,
      body: StreamBuilder<List<ChatMessage>>(
        stream: getIt<ObserveMediaMessages>()(topicId),
        builder: (context, snapshot) {
          final items = snapshot.data;
          if (items == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return Center(
              child: Text(
                'Нет медиа и файлов',
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 16),
            itemBuilder: (context, index) {
              final msg = items[index];
              final attachment = msg.attachment;
              if (attachment == null) return const SizedBox.shrink();
              final sent = msg.sentAt;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AttachmentTile(
                    key: ValueKey('${msg.seq}:${attachment.fileId}'),
                    attachment: attachment,
                  ),
                  if (sent != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        formatChatListTime(sent),
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: AppColors.hint),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
