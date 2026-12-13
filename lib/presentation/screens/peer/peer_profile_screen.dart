import 'package:flutter/material.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/data/local/local_message_database.dart';
import 'package:voosu/presentation/screens/settings/settings_menu_tile.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';
import 'package:voosu/presentation/widgets/avatar_placeholder.dart';

class PeerProfileScreen extends StatefulWidget {
  const PeerProfileScreen({
    super.key,
    required this.topicId,
    required this.title,
    this.online = false,
    this.photoFileId,
    this.embedded = false,
  });

  final String topicId;
  final String title;
  final bool online;
  final String? photoFileId;
  final bool embedded;

  @override
  State<PeerProfileScreen> createState() => _PeerProfileScreenState();
}

class _PeerProfileScreenState extends State<PeerProfileScreen> {
  String? _photoFileId;

  @override
  void initState() {
    super.initState();
    _photoFileId = widget.photoFileId;
    if (_photoFileId == null || _photoFileId!.isEmpty) {
      _loadPhoto();
    }
  }

  @override
  void didUpdateWidget(PeerProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photoFileId != widget.photoFileId &&
        widget.photoFileId != null) {
      _photoFileId = widget.photoFileId;
    }
  }

  Future<void> _loadPhoto() async {
    final row = await getIt<LocalMessageDatabase>().dialogById(widget.topicId);
    final id = row?.photoFileId.trim();
    if (!mounted) return;
    if (id != null && id.isNotEmpty) {
      setState(() => _photoFileId = id);
    }
  }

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
                    title: widget.title,
                    size: 88,
                    online: widget.online,
                    photoFileId: _photoFileId,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.online ? l10n.online : l10n.lastSeenPlaceholder,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.topicId,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.hint),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );

    if (widget.embedded) {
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

    return AppScaffold(title: l10n.peerProfile, body: body);
  }
}
