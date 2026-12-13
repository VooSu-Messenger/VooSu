enum SearchHitKind { person, group }

class SearchHit {
  const SearchHit({
    required this.topicId,
    required this.title,
    this.username,
    this.photoFileId,
    this.kind = SearchHitKind.person,
  });

  final String topicId;
  final String title;
  final String? username;
  final String? photoFileId;
  final SearchHitKind kind;

  String get subtitle {
    final un = username?.trim();
    if (un != null && un.isNotEmpty) {
      return un.startsWith('@') ? un : '@$un';
    }
    return topicId;
  }
}

class MessageSearchHit {
  const MessageSearchHit({
    required this.topicId,
    required this.seq,
    required this.text,
    this.chatTitle,
    this.sentAt,
  });

  final String topicId;
  final int seq;
  final String text;
  final String? chatTitle;
  final DateTime? sentAt;
}
