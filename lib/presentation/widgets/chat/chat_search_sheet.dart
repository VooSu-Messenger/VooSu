import 'dart:async';

import 'package:flutter/material.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/core/theme/surface_tokens.dart';
import 'package:voosu/domain/entities/search_hit.dart';

Future<MessageSearchHit?> showChatSearchSheet(
  BuildContext context, {
  required Future<List<MessageSearchHit>> Function(String query) search,
}) {
  return showModalBottomSheet<MessageSearchHit>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.bgList,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(SurfaceTokens.radiusLg),
      ),
    ),
    builder: (sheetContext) => _ChatSearchSheet(search: search),
  );
}

class _ChatSearchSheet extends StatefulWidget {
  const _ChatSearchSheet({required this.search});

  final Future<List<MessageSearchHit>> Function(String query) search;

  @override
  State<_ChatSearchSheet> createState() => _ChatSearchSheetState();
}

class _ChatSearchSheetState extends State<_ChatSearchSheet> {
  final _controller = TextEditingController();
  Timer? _debounce;
  int _gen = 0;
  bool _loading = false;
  String _query = '';
  String? _error;
  List<MessageSearchHit> _hits = const [];

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) {
      _gen++;
      setState(() {
        _query = '';
        _loading = false;
        _error = null;
        _hits = const [];
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () => _run(query));
  }

  Future<void> _run(String query) async {
    final gen = ++_gen;
    setState(() {
      _query = query;
      _loading = true;
      _error = null;
    });
    try {
      final hits = await widget.search(query);
      if (!mounted || gen != _gen) return;
      setState(() {
        _hits = hits;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _hits = const [];
        _loading = false;
        _error = 'Не удалось выполнить поиск';
      });
    }
  }

  String _formatDate(DateTime? sentAt) {
    if (sentAt == null) return '';
    final l = sentAt.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(l.day)}.${two(l.month)}.${l.year} ${two(l.hour)}:${two(l.minute)}';
  }

  Widget _buildBody(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: AppColors.textSecondary,
    );
    if (_error != null) {
      return Center(child: Text(_error!, style: muted));
    }
    if (_loading && _hits.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_query.isEmpty) {
      return Center(child: Text('Введите текст для поиска', style: muted));
    }
    if (_hits.isEmpty) {
      return Center(child: Text('Ничего не найдено', style: muted));
    }
    return ListView.separated(
      itemCount: _hits.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final hit = _hits[index];
        final date = _formatDate(hit.sentAt);
        return ListTile(
          title: Text(hit.text, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: date.isEmpty ? null : Text(date),
          onTap: () => Navigator.of(context).pop(hit),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: media.size.height * 0.6,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
                onSubmitted: (value) {
                  _debounce?.cancel();
                  final query = value.trim();
                  if (query.isNotEmpty) _run(query);
                },
                decoration: const InputDecoration(
                  hintText: 'Поиск по сообщениям',
                  prefixIcon: Icon(Icons.search, size: 20),
                ),
              ),
            ),
            Expanded(child: _buildBody(context)),
          ],
        ),
      ),
    );
  }
}
