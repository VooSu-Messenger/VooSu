import 'package:flutter/material.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/domain/entities/chat.dart';
import 'package:voosu/presentation/widgets/avatar_placeholder.dart';

Future<List<String>?> showForwardChatPickerSheet({
  required BuildContext context,
  required Stream<List<Chat>> chats,
}) {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return _ForwardChatPicker(chats: chats);
    },
  );
}

class _ForwardChatPicker extends StatefulWidget {
  const _ForwardChatPicker({required this.chats});

  final Stream<List<Chat>> chats;

  @override
  State<_ForwardChatPicker> createState() => _ForwardChatPickerState();
}

class _ForwardChatPickerState extends State<_ForwardChatPicker> {
  final _search = TextEditingController();
  final _selected = <String>{};
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Chat> _filtered(List<Chat> chats) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) {
      return chats;
    }
    return chats.where((chat) {
      final title = chat.title.toLowerCase();
      final username = chat.username?.toLowerCase() ?? '';
      return title.contains(q) || username.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final height = MediaQuery.sizeOf(context).height * 0.72;
    return SafeArea(
      child: SizedBox(
        height: height,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                l10n.forwardMessage,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: l10n.searchHint,
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                ),
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Chat>>(
                stream: widget.chats,
                builder: (context, snapshot) {
                  final chats = _filtered(snapshot.data ?? const []);
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      chats.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (chats.isEmpty) {
                    return Center(child: Text(l10n.noChatsToForward));
                  }
                  return ListView.builder(
                    itemCount: chats.length,
                    itemBuilder: (context, index) {
                      final chat = chats[index];
                      final selected = _selected.contains(chat.id);
                      return ListTile(
                        leading: AvatarPlaceholder(
                          title: chat.title,
                          size: 40,
                          isGroup: chat.id.startsWith('grp'),
                          photoFileId: chat.photoFileId,
                        ),
                        title: Text(chat.title),
                        subtitle: chat.lastMessagePreview == null
                            ? null
                            : Text(
                                chat.lastMessagePreview!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        trailing: Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          color: selected
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        onTap: () {
                          setState(() {
                            if (selected) {
                              _selected.remove(chat.id);
                            } else {
                              _selected.add(chat.id);
                            }
                          });
                        },
                      );
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton(
                onPressed: _selected.isEmpty
                    ? null
                    : () => Navigator.of(context).pop(_selected.toList()),
                child: Text(l10n.forwardSend),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
