class SearchHit {
  const SearchHit({
    required this.topicId,
    required this.title,
    required this.isUser,
  });

  final String topicId;
  final String title;
  final bool isUser;
}
