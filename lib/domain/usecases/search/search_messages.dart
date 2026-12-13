import 'package:voosu/domain/entities/search_hit.dart';
import 'package:voosu/domain/repositories/search_repository.dart';

class SearchMessages {
  SearchMessages(this._repository);

  final SearchRepository _repository;

  Future<List<MessageSearchHit>> call(
    String query, {
    int limit = 20,
    String? topicId,
  }) => _repository.searchMessages(query, limit: limit, topicId: topicId);
}
