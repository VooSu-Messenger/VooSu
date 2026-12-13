import 'package:flutter/material.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/data/local/own_profile_store.dart';
import 'package:voosu/presentation/widgets/avatar_placeholder.dart';

class OwnAvatar extends StatelessWidget {
  const OwnAvatar({super.key, this.size = 32, this.showLoading = true});

  final double size;
  final bool showLoading;

  @override
  Widget build(BuildContext context) {
    final store = getIt<OwnProfileStore>();
    final fallback = context.l10n.appTitle;
    return StreamBuilder<OwnProfileSnapshot>(
      stream: store.changes,
      initialData: store.current,
      builder: (context, snap) {
        final s = snap.data ?? store.current;
        final image = s.bytes == null ? null : MemoryImage(s.bytes!);
        return AvatarPlaceholder(
          title: s.title.isNotEmpty ? s.title : fallback,
          size: size,
          loading: showLoading && s.loading && image == null,
          image: image,
        );
      },
    );
  }
}
