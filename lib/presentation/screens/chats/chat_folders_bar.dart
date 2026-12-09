import 'dart:async';

import 'package:flutter/material.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/core/theme/surface_tokens.dart';
import 'package:voosu/data/local/chat_folders_store.dart';

class ChatFoldersBar extends StatefulWidget {
  const ChatFoldersBar({super.key});

  @override
  State<ChatFoldersBar> createState() => _ChatFoldersBarState();
}

class _ChatFoldersBarState extends State<ChatFoldersBar> {
  late final ChatFoldersStore _store;
  StreamSubscription<void>? _sub;

  @override
  void initState() {
    super.initState();
    _store = getIt<ChatFoldersStore>();
    _sub = _store.changes.listen((_) {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final folders = _store.folders;
    final selectedId = _store.selectedId;

    return ColoredBox(
      color: AppColors.bgList,
      child: SizedBox(
        width: SurfaceTokens.foldersRailWidth,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
          children: [
            _FolderItem(
              label: l10n.foldersAll,
              icon: Icons.chat_bubble_outline,
              selected: selectedId == ChatFoldersStore.allId,
              onTap: () => _store.select(ChatFoldersStore.allId),
            ),
            for (final folder in folders)
              _FolderItem(
                label: folder.name,
                icon: Icons.folder_outlined,
                selected: selectedId == folder.id,
                onTap: () => _store.select(folder.id),
              ),
          ],
        ),
      ),
    );
  }
}

class _FolderItem extends StatelessWidget {
  const _FolderItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.text : AppColors.hint;
    return Tooltip(
      message: label,
      waitDuration: const Duration(milliseconds: 400),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          mouseCursor: SystemMouseCursors.click,
          borderRadius: SurfaceTokens.smRadius,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w400,
                        fontSize: 10,
                        height: 1.1,
                      ),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  height: 2,
                  width: selected ? 16 : 0,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.accent : Colors.transparent,
                    borderRadius: SurfaceTokens.pillRadius,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
