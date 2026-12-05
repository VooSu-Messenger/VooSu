class Chat {
  const Chat({
    required this.id,
    required this.title,
    this.updated,
    this.lastSeq,
  });

  final String id;
  final String title;
  final DateTime? updated;
  final int? lastSeq;
}
