import 'package:voosu/domain/entities/search_hit.dart';

abstract class SearchRepository {
  Future<List<SearchHit>> search(
    String query, {
    int limit = 20,
    int offset = 0,
  });

  Future<List<MessageSearchHit>> searchMessages(
    String query, {
    int limit = 20,
    String? topicId,
  });

  List<SearchHit> cachedPeople();

  void clearLocal();
}
