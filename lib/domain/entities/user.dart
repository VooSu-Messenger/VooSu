class User {
  const User({required this.id, this.name, this.surname, this.username});

  final String id;
  final String? name;
  final String? surname;
  final String? username;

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
}
