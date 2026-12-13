class MessageAttachment {
  const MessageAttachment({
    required this.kind,
    required this.fileId,
    this.name,
    this.mime,
    this.size,
  });

  final String kind;
  final String fileId;
  final String? name;
  final String? mime;
  final int? size;

  bool get isImage => kind == 'image' || (mime?.startsWith('image/') ?? false);

  String get displayName {
    final n = name?.trim();
    if (n != null && n.isNotEmpty) return n;
    return switch (kind) {
      'image' => 'Фото',
      'video' => 'Видео',
      'audio' => 'Аудио',
      _ => 'Файл',
    };
  }

  static MessageAttachment? fromContent(dynamic content) {
    if (content is! Map) return null;
    for (final kind in const ['image', 'video', 'audio', 'file']) {
      final body = content[kind];
      if (body is! Map) continue;

      final ref = body['ref']?.toString().trim() ?? '';
      if (ref.isEmpty) continue;

      final size = body['size'];
      return MessageAttachment(
        kind: kind,
        fileId: ref,
        name: body['name']?.toString(),
        mime: body['mime']?.toString(),
        size: size is num ? size.toInt() : null,
      );
    }
    return null;
  }

  String get previewLabel => switch (kind) {
    'image' => '🖼 Фото',
    'video' => '🎞 Видео',
    'audio' => '🎵 Аудио',
    _ => '📎 $displayName',
  };
}
