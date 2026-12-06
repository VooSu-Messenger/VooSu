class Chat {
  const Chat({
    required this.id,
    required this.title,
    this.touched,
    this.lastMessagePreview,
    this.unread = 0,
  });

  final String id;
  final String title;
  final DateTime? touched;
  final String? lastMessagePreview;
  final int unread;
}
