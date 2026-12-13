import 'dart:async';

import 'package:voosu/core/errors/ctrl_guard.dart';
import 'package:voosu/core/errors/ctrl_messages.dart';
import 'package:voosu/core/utils/public_name.dart';
import 'package:voosu/data/data_sources/sdk/voosu_sdk_gateway.dart';
import 'package:voosu/data/local/local_message_database.dart';
import 'package:voosu/data/local/people_search_cache.dart';
import 'package:voosu/domain/entities/search_hit.dart';
import 'package:voosu/domain/repositories/search_repository.dart';
import 'package:voosu_sdk/voosu_sdk.dart' as sdk;

class SearchRepositoryImpl implements SearchRepository {
  SearchRepositoryImpl(this._sdk, this._db, this._peopleCache);

  final VooSuSdkGateway _sdk;
  final LocalMessageDatabase _db;
  final PeopleSearchCache _peopleCache;

  sdk.VooSuSdk get _client => _sdk.client;

  @override
  void clearLocal() {
    _peopleCache.clear();
  }

  @override
  List<SearchHit> cachedPeople() => _peopleCache.read();

  @override
  Future<List<SearchHit>> search(
    String query, {
    int limit = 20,
    int offset = 0,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const [];
    }

    if (!_sdk.isConnected) {
      return _peopleCache.filter(trimmed);
    }

    final fnd = _client.getSearch();
    if (!fnd.isOpen) {
      final ctrl = await fnd.open(fnd.startMetaQuery().build(), null);
      ensureCtrlSuccess(ctrl.code);
    }

    final completer = Completer<List<SearchHit>>();
    late StreamSubscription<List<sdk.Dialog>> sub;
    var skipClear = true;
    sub = fnd.onSubsUpdated.listen((contacts) {
      if (skipClear && contacts.isEmpty) {
        skipClear = false;
        return;
      }
      skipClear = false;
      if (!completer.isCompleted) {
        completer.complete(_mapHits(contacts));
      }
    });

    try {
      final ctrl = await fnd.searchUsers(trimmed, limit: limit, offset: offset);
      ensureCtrlSuccess(ctrl.code);

      if (!completer.isCompleted) {
        completer.complete(_mapHits(fnd.results));
      }

      final hits = await completer.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () => _mapHits(fnd.results),
      );
      if (offset == 0 && hits.isNotEmpty) {
        await _peopleCache.write(hits);
      }
      return hits;
    } catch (e) {
      final cached = _peopleCache.filter(trimmed);
      if (cached.isNotEmpty) {
        return cached;
      }
      rethrow;
    } finally {
      await sub.cancel();
    }
  }

  @override
  Future<List<MessageSearchHit>> searchMessages(
    String query, {
    int limit = 20,
    String? topicId,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const [];
    }

    final local = await _db.searchMessages(
      trimmed,
      limit: limit,
      topicId: topicId,
    );
    final dialogs = await _db.allDialogs();
    final titles = {for (final d in dialogs) d.topicId: d.title};
    final localHits = local
        .map(
          (m) => MessageSearchHit(
            topicId: m.topicId,
            seq: m.seq,
            text: m.body,
            chatTitle: titles[m.topicId],
            sentAt: m.sentAt,
          ),
        )
        .toList();

    if (!_sdk.isConnected) {
      return localHits;
    }

    try {
      final me = _client.getMe();
      if (!me.isOpen) {
        final ctrl = await me.open(me.startMetaQuery().build(), null);

        if (!CtrlMessages.isSuccess(ctrl.code)) {
          return localHits;
        }
      }
      final ctrl = await me.searchMessages(trimmed, limit: limit);

      if (!CtrlMessages.isSuccess(ctrl.code)) {
        return localHits;
      }

      final params = ctrl.params;
      if (params is! Map) {
        return localHits;
      }

      final rawHits = params['hits'];
      if (rawHits is! List) {
        return localHits;
      }

      final byKey = <String, MessageSearchHit>{
        for (final h in localHits) '${h.topicId}:${h.seq}': h,
      };
      for (final raw in rawHits) {
        if (raw is! Map) continue;
        final hitTopicId = raw['topic']?.toString() ?? '';
        final seq = raw['seq'];
        if (hitTopicId.isEmpty || seq is! int) continue;
        if (topicId != null && hitTopicId != topicId) continue;
        final content = raw['content'];
        var text = '';
        if (content is Map && content['text'] != null) {
          text = content['text'].toString();
        } else if (content != null) {
          text = content.toString();
        }
        if (text.isEmpty) continue;
        DateTime? sentAt;
        final ts = raw['ts']?.toString();
        if (ts != null) {
          sentAt = DateTime.tryParse(ts);
        }
        byKey['$hitTopicId:$seq'] = MessageSearchHit(
          topicId: hitTopicId,
          seq: seq,
          text: text,
          chatTitle: titles[hitTopicId],
          sentAt: sentAt,
        );
      }
      final merged = byKey.values.toList()
        ..sort((a, b) {
          final at = a.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bt = b.sentAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bt.compareTo(at);
        });
      return merged.take(limit).toList(growable: false);
    } catch (_) {
      return localHits;
    }
  }

  List<SearchHit> _mapHits(List<sdk.Dialog> contacts) {
    final selfId = _sdk.userId;
    final hits = <SearchHit>[];
    for (final c in contacts) {
      final topicId = c.topic;
      if (topicId == null || topicId.isEmpty) {
        continue;
      }

      if (selfId != null && topicId == selfId) {
        continue;
      }

      final public = c.public;
      String? username;
      if (public is Map) {
        final un = public['un']?.toString().trim();
        if (un != null && un.isNotEmpty) username = un;
      }

      final isGroup = topicId.startsWith('grp');
      hits.add(
        SearchHit(
          topicId: topicId,
          title: titleFromPublic(public, fallback: topicId),
          username: username,
          photoFileId: photoFromPublic(public),
          kind: isGroup ? SearchHitKind.group : SearchHitKind.person,
        ),
      );
    }

    return hits;
  }
}
