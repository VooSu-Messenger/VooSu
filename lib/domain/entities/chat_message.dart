class ChatMessage {
  const ChatMessage({
    required this.seq,
    required this.text,
    required this.fromUserId,
    required this.isMine,
    this.sentAt,
  });

  final int seq;
  final String text;
  final String fromUserId;
  final bool isMine;
  final DateTime? sentAt;
}
