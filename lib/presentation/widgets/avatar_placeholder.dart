import 'package:flutter/material.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/presentation/widgets/skeleton.dart';

class AvatarPlaceholder extends StatelessWidget {
  const AvatarPlaceholder({
    super.key,
    required this.title,
    this.size = 48,
    this.isGroup = false,
    this.online = false,
    this.loading = false,
  });

  final String title;
  final double size;
  final bool isGroup;
  final bool online;
  final bool loading;

  String get _initials {
    final t = title.trim();
    if (t.isEmpty) return isGroup ? 'G' : '?';
    final parts = t.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return isGroup ? 'G' : '?';
    if (parts.length == 1) {
      final s = parts.first;
      return s.substring(0, s.length >= 2 ? 2 : 1).toUpperCase();
    }
    final a = parts.first[0];
    final b = parts.last[0];
    return ('$a$b').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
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
          child: Text(
            _initials,
            style: TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w700,
              fontSize: size * 0.32,
            ),
          ),
        ),
        if (online)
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
}
