import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:voosu/domain/entities/search_hit.dart';

class PeopleSearchCache {
  PeopleSearchCache(this._prefs);

  static const _key = 'search_people_cache_v1';
  static const _max = 40;

  final SharedPreferences _prefs;

  List<SearchHit> read() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) {
            final m = Map<String, dynamic>.from(e as Map);
            return SearchHit(
              topicId: m['topicId']?.toString() ?? '',
              title: m['title']?.toString() ?? '',
              username: m['username']?.toString(),
              photoFileId: m['photoFileId']?.toString(),
              kind: m['kind'] == 'group'
                  ? SearchHitKind.group
                  : SearchHitKind.person,
            );
          })
          .where((h) => h.topicId.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<void> write(List<SearchHit> hits) async {
    final trimmed = hits.take(_max).map((h) {
      return {
        'topicId': h.topicId,
        'title': h.title,
        if (h.username != null) 'username': h.username,
        if (h.photoFileId != null) 'photoFileId': h.photoFileId,
        'kind': h.kind == SearchHitKind.group ? 'group' : 'person',
      };
    }).toList();
    await _prefs.setString(_key, jsonEncode(trimmed));
  }

  Future<void> clear() => _prefs.remove(_key);

  List<SearchHit> filter(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final bare = q.startsWith('@') ? q.substring(1) : q;
    return read()
        .where((h) {
          if (h.title.toLowerCase().contains(q) ||
              h.title.toLowerCase().contains(bare)) {
            return true;
          }
          final un = h.username?.toLowerCase() ?? '';
          return un.contains(bare) || un.contains(q);
        })
        .toList(growable: false);
  }
}
