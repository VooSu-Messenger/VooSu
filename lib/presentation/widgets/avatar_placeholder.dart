import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/data/local/avatar_cache.dart';
import 'package:voosu/domain/entities/connection_status.dart';
import 'package:voosu/domain/repositories/auth_repository.dart';
import 'package:voosu/presentation/widgets/skeleton.dart';

class AvatarPlaceholder extends StatefulWidget {
  const AvatarPlaceholder({
    super.key,
    required this.title,
    this.size = 48,
    this.isGroup = false,
    this.online = false,
    this.loading = false,
    this.photoFileId,
    this.image,
  });

  final String title;
  final double size;
  final bool isGroup;
  final bool online;
  final bool loading;
  final String? photoFileId;
  final ImageProvider? image;

  @override
  State<AvatarPlaceholder> createState() => _AvatarPlaceholderState();
}

class _AvatarPlaceholderState extends State<AvatarPlaceholder> {
  Uint8List? _bytes;
  int _requestId = 0;
  StreamSubscription<ConnectionStatus>? _connSub;
  StreamSubscription<String>? _cacheSub;

  @override
  void initState() {
    super.initState();
    _syncPhoto();
    _connSub = getIt<AuthRepository>().connectionStatus.listen((status) {
      if (!mounted) return;
      if (status == ConnectionStatus.connected &&
          _bytes == null &&
          widget.image == null &&
          (widget.photoFileId?.trim().isNotEmpty ?? false)) {
        _loadPhoto();
      }
    });
    _cacheSub = getIt<AvatarCache>().updates.listen((id) {
      if (!mounted || widget.image != null || _bytes != null) return;
      if (id == widget.photoFileId?.trim()) {
        final peeked = getIt<AvatarCache>().peek(id);
        if (peeked != null && peeked.isNotEmpty) {
          setState(() => _bytes = peeked);
        }
      }
    });
  }

  @override
  void dispose() {
    _connSub?.cancel();
    _cacheSub?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(AvatarPlaceholder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.image != null) {
      _bytes = null;
      return;
    }
    if (oldWidget.photoFileId != widget.photoFileId ||
        (oldWidget.image != null && widget.image == null)) {
      _bytes = null;
      _loadPhoto();
    }
  }

  void _syncPhoto() {
    if (widget.image != null) return;
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    final id = widget.photoFileId?.trim();
    final request = ++_requestId;
    if (id == null || id.isEmpty) return;

    final peeked = getIt<AvatarCache>().peek(id);
    if (peeked != null && peeked.isNotEmpty) {
      if (!mounted || request != _requestId) return;
      setState(() => _bytes = peeked);
      return;
    }

    for (var attempt = 0; attempt < 5; attempt++) {
      if (!mounted || request != _requestId) return;
      if (attempt > 0) {
        await Future<void>.delayed(Duration(milliseconds: 250 * attempt));
        if (!mounted || request != _requestId) return;
      }

      final bytes = await getIt<AvatarCache>().get(id);
      if (!mounted || request != _requestId) return;
      if (bytes != null && bytes.isNotEmpty) {
        setState(() => _bytes = bytes);
        return;
      }
      if (!getIt<AuthRepository>().isConnected) {
        return;
      }
    }
  }

  ImageProvider? get _provider {
    if (widget.image != null) return widget.image;
    final bytes = _bytes;
    return bytes == null ? null : MemoryImage(bytes);
  }

  String get _initials {
    final isGroup = widget.isGroup;
    final t = widget.title.trim();
    if (t.isEmpty) return isGroup ? 'G' : '?';
    final parts = t.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return isGroup ? 'G' : '?';
    if (parts.length == 1) {
      final s = parts.first;
      return s.substring(0, s.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final image = _provider;
    if (widget.loading) {
      return SkeletonBox(
        width: size,
        height: size,
        borderRadius: BorderRadius.circular(size / 2),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceAlt,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.accent.withValues(alpha: 0.35),
                AppColors.surfaceAlt,
              ],
            ),
          ),
          child: image != null
              ? ClipOval(
                  child: Image(
                    image: image,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) => _initialsText(size),
                  ),
                )
              : _initialsText(size),
        ),
        if (widget.online)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.28,
              height: size * 0.28,
              decoration: BoxDecoration(
                color: AppColors.online,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.bg, width: 2),
              ),
            ),
          ),
      ],
    );
  }

  Widget _initialsText(double size) {
    return Text(
      _initials,
      style: TextStyle(
        color: AppColors.text,
        fontWeight: FontWeight.w700,
        fontSize: size * 0.32,
      ),
    );
  }
}
