class GroupMember {
  const GroupMember({
    required this.userId,
    required this.title,
    required this.acsMode,
    this.username,
    this.photoFileId,
  });

  final String userId;
  final String title;
  final String acsMode;
  final String? username;
  final String? photoFileId;

  bool get isOwner => acsMode.contains('O');

  bool get canManage => acsMode.contains('O') || acsMode.contains('S');
}
