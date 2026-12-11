import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/data/local/avatar_cache.dart';
import 'package:voosu/domain/usecases/profile/get_profile.dart';
import 'package:voosu/presentation/screens/chats/chats_cubit.dart';
import 'package:voosu/presentation/widgets/avatar_placeholder.dart';

class ChatsHeaderMenu extends StatefulWidget {
  const ChatsHeaderMenu({super.key, this.path = '', this.pushRoutes = false});

  final String path;
  final bool pushRoutes;

  @override
  State<ChatsHeaderMenu> createState() => _ChatsHeaderMenuState();
}

class _ChatsHeaderMenuState extends State<ChatsHeaderMenu> {
  String _avatarTitle = '';
  String? _photoFileId;
  bool _loadingProfile = true;
  StreamSubscription<String?>? _photoSub;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _photoSub = getIt<AvatarCache>().ownPhotoChanges.listen((id) {
      if (mounted) {
        setState(() => _photoFileId = id);
      }
    });
  }

  @override
  void dispose() {
    _photoSub?.cancel();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final user = await getIt<GetProfile>()();
      final name = '${user.name ?? ''} ${user.surname ?? ''}'.trim();
      final title = name.isNotEmpty
          ? name
          : (user.username?.trim().isNotEmpty == true
                ? user.username!.trim()
                : '');
      if (!mounted) return;
      setState(() {
        _avatarTitle = title;
        _photoFileId = user.photoFileId;
        _loadingProfile = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingProfile = false);
    }
  }

  void _open(BuildContext context, String location) {
    if (widget.pushRoutes) {
      context.push(location);
    } else {
      context.go(location);
    }
  }

  Future<void> _createGroup(BuildContext context) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    try {
      final title = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(l10n.createGroup),
            content: TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.groupName),
              textInputAction: TextInputAction.done,
              onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.of(dialogContext).pop(controller.text),
                child: Text(l10n.create),
              ),
            ],
          );
        },
      );
      if (title == null || title.trim().isEmpty || !context.mounted) return;
      await context.read<ChatsCubit>().createGroup(title);
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final creating = context.select((ChatsCubit c) => c.state.creatingGroup);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: PopupMenuButton<_MenuAction>(
        tooltip: l10n.appTitle,
        offset: const Offset(0, 40),
        color: AppColors.bgElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onSelected: (action) {
          switch (action) {
            case _MenuAction.createGroup:
              _createGroup(context);
            case _MenuAction.settings:
              _open(context, '/settings');
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _MenuAction.createGroup,
            enabled: !creating,
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: creating
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.group_add_outlined, size: 22),
              title: Text(l10n.createGroup),
            ),
          ),
          PopupMenuItem(
            value: _MenuAction.settings,
            child: ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.settings_outlined,
                size: 22,
                color: widget.path.startsWith('/settings')
                    ? AppColors.accent
                    : null,
              ),
              title: Text(l10n.settings),
            ),
          ),
        ],
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: AvatarPlaceholder(
            title: _avatarTitle.isEmpty ? l10n.appTitle : _avatarTitle,
            size: 32,
            loading: _loadingProfile,
            photoFileId: _photoFileId,
          ),
        ),
      ),
    );
  }
}

enum _MenuAction { createGroup, settings }
