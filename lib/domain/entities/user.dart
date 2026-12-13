class User {
  const User({
    required this.id,
    this.name,
    this.surname,
    this.username,
    this.photoFileId,
  });

  final String id;
  final String? name;
  final String? surname;
  final String? username;
  final String? photoFileId;

  String get displayName {
    final parts = <String>[
      if (name != null && name!.trim().isNotEmpty) name!.trim(),
      if (surname != null && surname!.trim().isNotEmpty) surname!.trim(),
    ];
    if (parts.isNotEmpty) return parts.join(' ');
    if (username != null && username!.trim().isNotEmpty) {
      return username!.trim();
    }
    return id;
  }

  User copyWith({
    String? id,
    String? name,
    String? surname,
    String? username,
    String? photoFileId,
    bool clearPhotoFileId = false,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      surname: surname ?? this.surname,
      username: username ?? this.username,
      photoFileId: clearPhotoFileId ? null : (photoFileId ?? this.photoFileId),
    );
  }
}
