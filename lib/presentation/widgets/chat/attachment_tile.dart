import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/core/theme/surface_tokens.dart';
import 'package:voosu/data/local/media_cache.dart';
import 'package:voosu/domain/entities/message_attachment.dart';

class AttachmentTile extends StatefulWidget {
  const AttachmentTile({super.key, required this.attachment});

  final MessageAttachment attachment;

  @override
  State<AttachmentTile> createState() => _AttachmentTileState();
}

class _AttachmentTileState extends State<AttachmentTile> {
  final MediaCache _cache = getIt<MediaCache>();
  Uint8List? _bytes;
  bool _cached = false;
  bool _loading = false;
  bool _failed = false;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _bytes = _cache.peek(widget.attachment.fileId);
    _cached = _bytes != null;
    if (!_cached) {
      _checkDisk();
    }
  }

  @override
  void didUpdateWidget(AttachmentTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.attachment.fileId != widget.attachment.fileId) {
      _bytes = _cache.peek(widget.attachment.fileId);
      _cached = _bytes != null;
      _failed = false;
      _loading = false;
      if (!_cached) _checkDisk();
    }
  }

  Future<void> _checkDisk() async {
    final id = widget.attachment.fileId;
    if (!await _cache.contains(id)) return;

    final bytes = widget.attachment.isImage ? await _cache.get(id) : null;
    if (!mounted || id != widget.attachment.fileId) return;

    setState(() {
      _cached = true;
      _bytes = bytes ?? _bytes;
    });
  }

  Future<void> _download() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
      _progress = 0;
    });
    final id = widget.attachment.fileId;
    final bytes = await _cache.get(
      id,
      onProgress: (fraction) {
        if (mounted) setState(() => _progress = fraction);
      },
    );
    if (!mounted || id != widget.attachment.fileId) return;
    setState(() {
      _loading = false;
      _failed = bytes == null;
      _cached = bytes != null;
      _bytes = bytes ?? _bytes;
    });
  }

  String _sizeLabel(int? size) {
    if (size == null || size <= 0) return '';
    if (size < 1024) return '$size Б';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} КБ';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} МБ';
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.attachment;
    final bytes = _bytes;
    if (a.isImage && bytes != null) {
      return ClipRRect(
        borderRadius: SurfaceTokens.smRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240, maxWidth: 280),
          child: Image.memory(bytes, fit: BoxFit.cover),
        ),
      );
    }

    final subtitle = _failed
        ? 'Не удалось загрузить - нажмите, чтобы повторить'
        : _cached
        ? 'Сохранено на устройстве ${_sizeLabel(a.size)}'.trim()
        : 'Нажмите, чтобы скачать ${_sizeLabel(a.size)}'.trim();

    return InkWell(
      borderRadius: SurfaceTokens.smRadius,
      onTap: _cached ? null : _download,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  a.isImage
                      ? Icons.image_outlined
                      : Icons.insert_drive_file_outlined,
                  size: 28,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: _failed
                              ? AppColors.error
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_loading) ...[
              const SizedBox(height: 6),
              LinearProgressIndicator(value: _progress > 0 ? _progress : null),
            ],
          ],
        ),
      ),
    );
  }
}
