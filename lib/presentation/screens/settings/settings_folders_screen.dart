import 'dart:async';

import 'package:flutter/material.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/data/local/chat_folders_store.dart';
import 'package:voosu/presentation/screens/settings/settings_menu_tile.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';

class SettingsFoldersScreen extends StatefulWidget {
  const SettingsFoldersScreen({super.key});

  @override
  State<SettingsFoldersScreen> createState() => _SettingsFoldersScreenState();
}

class _SettingsFoldersScreenState extends State<SettingsFoldersScreen> {
  late final ChatFoldersStore _store;
  StreamSubscription<void>? _sub;

  @override
  void initState() {
    super.initState();
    _store = getIt<ChatFoldersStore>();
    _sub = _store.changes.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _createFolder() async {
    final l10n = context.l10n;
    final name = await _promptName(
      title: l10n.createFolder,
      confirmLabel: l10n.create,
    );
    if (name == null || !mounted) return;
    try {
      await _store.create(name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_message(e))),
      );
    }
  }

  Future<void> _renameFolder(ChatFolder folder) async {
    final l10n = context.l10n;
    final name = await _promptName(
      title: l10n.renameFolder,
      confirmLabel: l10n.saveName,
      initial: folder.name,
    );
    if (name == null || !mounted) return;
    try {
      await _store.rename(folder.id, name);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_message(e))),
      );
    }
  }

  Future<void> _deleteFolder(ChatFolder folder) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.deleteFolder),
          content: Text(l10n.deleteFolderConfirm(folder.name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.deleteFolder),
            ),
          ],
        );
      },
    );
    if (ok == true) {
      await _store.delete(folder.id);
    }
  }

  Future<String?> _promptName({
    required String title,
    required String confirmLabel,
    String initial = '',
  }) {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final l10n = context.l10n;
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 32,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.folderName,
              counterText: '',
            ),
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
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    ).whenComplete(controller.dispose);
  }

  String _message(Object e) {
    final text = e.toString();
    const prefixes = ['Bad state: ', 'Exception: '];
    for (final prefix in prefixes) {
      if (text.startsWith(prefix)) {
        return text.substring(prefix.length);
      }
    }
    return text;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final folders = _store.folders;

    return AppScaffold(
      title: l10n.editFolders,
      actions: [
        IconButton(
          tooltip: l10n.createFolder,
          onPressed: _createFolder,
          icon: const Icon(Icons.create_new_folder_outlined),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            l10n.foldersHint,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 16),
          SettingsSectionCard(
            children: [
              if (folders.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                  child: Text(
                    l10n.noFolders,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                )
              else
                for (var i = 0; i < folders.length; i++)
                  SettingsMenuTile(
                    icon: Icons.folder_outlined,
                    title: folders[i].name,
                    subtitle: l10n.folderChatsCount(folders[i].topicIds.length),
                    showDivider: i < folders.length - 1,
                    showChevron: false,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: l10n.renameFolder,
                          onPressed: () => _renameFolder(folders[i]),
                          icon: const Icon(Icons.edit_outlined, size: 20),
                        ),
                        IconButton(
                          tooltip: l10n.deleteFolder,
                          onPressed: () => _deleteFolder(folders[i]),
                          icon: Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: _createFolder,
            icon: const Icon(Icons.add),
            label: Text(l10n.createFolder),
          ),
        ],
      ),
    );
  }
}
