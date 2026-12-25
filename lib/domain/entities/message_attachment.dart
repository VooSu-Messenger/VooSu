class MessageAttachment {
  const MessageAttachment({
    required this.kind,
    required this.fileId,
    this.name,
    this.mime,
    this.size,
    this.thumb,
  });

  final String kind;
  final String fileId;
  final String? name;
  final String? mime;
  final int? size;
  final String? thumb;

  bool get isImage => kind == 'image' || (mime?.startsWith('image/') ?? false);

  bool get isVideo => kind == 'video' || (mime?.startsWith('video/') ?? false);

  String? get previewFileId {
    final t = thumb?.trim();
    if (t != null && t.isNotEmpty) {
      return t;
    }
    return null;
  }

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
      final thumb = body['thumb']?.toString().trim();
      return MessageAttachment(
        kind: kind,
        fileId: ref,
        name: body['name']?.toString(),
        mime: body['mime']?.toString(),
        size: size is num ? size.toInt() : null,
        thumb: (thumb == null || thumb.isEmpty) ? null : thumb,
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
