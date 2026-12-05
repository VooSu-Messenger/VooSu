import 'dart:async';

import 'package:voosu/core/errors/ctrl_messages.dart';
import 'package:voosu/data/data_sources/sdk/voosu_sdk_gateway.dart';
import 'package:voosu/domain/entities/search_hit.dart';
import 'package:voosu/domain/repositories/search_repository.dart';
import 'package:voosu_sdk/voosu_sdk.dart' as sdk;

class SearchRepositoryImpl implements SearchRepository {
  SearchRepositoryImpl(this._sdk);

  final VooSuSdkGateway _sdk;

  sdk.VooSuSdk get _client => _sdk.client;

  @override
  void clearLocal() {
    // Состояние fnd живёт в SDK и сбрасывается через clearLocalState/logout.
  }

  @override
  Future<List<SearchHit>> search(String query) async {
    if (!_sdk.isConnected) {
      throw StateError('нет соединения с сервером');
    }

    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const [];
    }

    final fnd = _client.getSearch();
    if (!fnd.isOpen) {
      final ctrl = await fnd.open(fnd.startMetaQuery().build(), null);
      if (!CtrlMessages.isSuccess(ctrl.code)) {
        throw StateError(CtrlMessages.messageFor(ctrl.code));
      }
    }

    final completer = Completer<List<SearchHit>>();
    late StreamSubscription<List<sdk.Dialog>> sub;
    var skipClear = true;
    sub = fnd.onSubsUpdated.listen((contacts) {
      if (skipClear && contacts.isEmpty) {
        return;
      }

      skipClear = false;
      if (!completer.isCompleted) {
        completer.complete(_mapHits(contacts));
      }
    });

    try {
      final ctrl = await fnd.searchPublicChats(trimmed);
      if (!CtrlMessages.isSuccess(ctrl.code)) {
        throw StateError(CtrlMessages.messageFor(ctrl.code));
      }
      return await completer.future.timeout(const Duration(seconds: 5));
    } on TimeoutException {
      return _mapHits(fnd.results);
    } finally {
      await sub.cancel();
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

      hits.add(
        SearchHit(
          topicId: topicId,
          title: _title(topicId, c.public),
          isUser: topicId.startsWith('usr'),
        ),
      );
    }

    return hits;
  }

  String _title(String topicId, dynamic public) {
    if (public is Map) {
      final fn = public['fn'];
      if (fn != null) {
        final value = fn.toString().trim();
        if (value.isNotEmpty) {
          return value;
        }
      }
    }
    return topicId;
  }
}
