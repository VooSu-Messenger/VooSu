import 'package:flutter/material.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/entities/message_delivery_status.dart';
import 'package:voosu/data/local/local_message_database.dart';

Future<void> showMessageActionsSheet({
  required BuildContext context,
  required ChatMessage message,
  required Future<void> Function() onDelete,
  VoidCallback? onReply,
  VoidCallback? onEdit,
  VoidCallback? onForward,
}) async {
  final l10n = context.l10n;
  final isServerMessage = message.seq > 0 && message.seq < kLocalSeqId;
  final canReply = onReply != null && isServerMessage;
  final canForward =
      onForward != null &&
      isServerMessage &&
      message.status != MessageDeliveryStatus.queued &&
      message.status != MessageDeliveryStatus.sending &&
      message.status != MessageDeliveryStatus.failed;
  final canEdit =
      onEdit != null &&
      message.isMine &&
      isServerMessage &&
      message.attachment == null &&
      message.status != MessageDeliveryStatus.queued &&
      message.status != MessageDeliveryStatus.sending &&
      message.status != MessageDeliveryStatus.failed;
  final canDelete =
      message.isMine &&
      isServerMessage &&
      message.status != MessageDeliveryStatus.queued &&
      message.status != MessageDeliveryStatus.sending &&
      message.status != MessageDeliveryStatus.failed;

  if (!canDelete && !canReply && !canEdit && !canForward) return;

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canReply)
              ListTile(
                leading: const Icon(Icons.reply_rounded),
                title: const Text('Ответить'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onReply();
                },
              ),
            if (canForward)
              ListTile(
                leading: const Icon(Icons.forward_rounded),
                title: Text(l10n.forwardMessage),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onForward();
                },
              ),
            if (canEdit)
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Изменить'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onEdit();
                },
              ),
            if (canDelete)
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  l10n.deleteMessage,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(l10n.deleteMessage),
                      content: Text(l10n.deleteMessageConfirm),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: Text(l10n.cancel),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: Text(l10n.deleteMessage),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) await onDelete();
                },
              ),
          ],
        ),
      );
    },
  );
}
