import 'package:flutter/material.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/presentation/screens/settings/settings_menu_tile.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';
import 'package:voosu/presentation/widgets/avatar_placeholder.dart';

class PeerProfileScreen extends StatelessWidget {
  const PeerProfileScreen({
    super.key,
    required this.topicId,
    required this.title,
    this.online = false,
    this.embedded = false,
  });

  final String topicId;
  final String title;
  final bool online;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final body = ListView(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
      children: [
        SettingsSectionCard(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
              child: Column(
                children: [
                  AvatarPlaceholder(
                    title: title,
                    size: 88,
                    online: online,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    online ? l10n.online : l10n.lastSeenPlaceholder,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    topicId,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.hint,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );

    if (embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              l10n.peerProfile,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Expanded(child: body),
        ],
      );
    }

    return AppScaffold(
      title: l10n.peerProfile,
      body: body,
    );
  }
}
