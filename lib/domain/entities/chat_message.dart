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
  });

  final int seq;
  final String text;
  final String fromUserId;
  final bool isMine;
  final DateTime? sentAt;
  final String? clientId;
  final MessageDeliveryStatus status;
}
