import 'package:flutter/material.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/domain/entities/chat_message.dart';
import 'package:voosu/domain/entities/message_delivery_status.dart';
import 'package:voosu/data/local/local_message_database.dart';

Future<void> showMessageActionsSheet({
  required BuildContext context,
  required ChatMessage message,
  required Future<void> Function() onDelete,
}) async {
  final l10n = context.l10n;
  final canDelete =
      message.isMine &&
      message.seq > 0 &&
      message.seq < kLocalSeqId &&
      message.status != MessageDeliveryStatus.queued &&
      message.status != MessageDeliveryStatus.sending &&
      message.status != MessageDeliveryStatus.failed;

  if (!canDelete) return;

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
