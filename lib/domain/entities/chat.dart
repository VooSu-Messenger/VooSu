class Chat {
  const Chat({
    required this.id,
    required this.title,
    this.touched,
    this.lastMessagePreview,
    this.username,
    this.unread = 0,
    this.online = false,
  });

  final String id;
  final String title;
  final DateTime? touched;
  final String? lastMessagePreview;
  final String? username;
  final int unread;
  final bool online;
}
