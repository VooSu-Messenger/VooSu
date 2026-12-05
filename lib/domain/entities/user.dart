class User {
  const User({
    required this.id,
    this.firstName,
    this.lastName,
    this.username,
    this.email,
  });

  final String id;
  final String? firstName;
  final String? lastName;
  final String? username;
  final String? email;

  String? get displayName {
    final parts = <String>[
      if (firstName != null && firstName!.trim().isNotEmpty) firstName!.trim(),
      if (lastName != null && lastName!.trim().isNotEmpty) lastName!.trim(),
    ];
    if (parts.isEmpty) {
      return null;
    }

    return parts.join(' ');
  }
}
