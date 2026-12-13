import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/presentation/screens/chats/chats_cubit.dart';
import 'package:voosu/presentation/widgets/own_avatar.dart';

class ChatsHeaderMenu extends StatelessWidget {
  const ChatsHeaderMenu({super.key, this.path = '', this.pushRoutes = false});

  final String path;
  final bool pushRoutes;

  void _open(BuildContext context, String location) {
    if (pushRoutes) {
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
                color: path.startsWith('/settings') ? AppColors.accent : null,
              ),
              title: Text(l10n.settings),
            ),
          ),
        ],
        child: const Padding(
          padding: EdgeInsets.all(4),
          child: OwnAvatar(size: 32),
        ),
      ),
    );
  }
}

enum _MenuAction { createGroup, settings }
