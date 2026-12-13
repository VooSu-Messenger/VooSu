import 'package:voosu/domain/entities/message_attachment.dart';
import 'package:voosu/domain/entities/message_delivery_status.dart';

class ChatMessage {
  const ChatMessage({
    required this.seq,
    required this.text,
    required this.fromUserId,
    required this.isMine,
    this.sentAt,
    this.clientId,
    this.status = MessageDeliveryStatus.sent,
    this.head,
    this.attachment,
  });

  final int seq;
  final String text;
  final String fromUserId;
  final bool isMine;
  final DateTime? sentAt;
  final String? clientId;
  final MessageDeliveryStatus status;
  final Map<String, dynamic>? head;
  final MessageAttachment? attachment;

  static const headReplyKey = 'reply';

  static const headEditKey = 'edit';

  static int? _seqFromHead(Map<String, dynamic>? head, String key) {
    final raw = head?[key];
    if (raw is int) return raw > 0 ? raw : null;

    if (raw is num) return raw > 0 ? raw.toInt() : null;

    final parsed = int.tryParse(raw?.toString() ?? '');
    return parsed != null && parsed > 0 ? parsed : null;
  }

  int? get replyToSeq => _seqFromHead(head, headReplyKey);

  int? get editsSeq => _seqFromHead(head, headEditKey);

  bool get isEdit => editsSeq != null;
}
