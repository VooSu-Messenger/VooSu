import 'package:voosu/domain/entities/search_hit.dart';
import 'package:voosu/domain/repositories/search_repository.dart';

class SearchContacts {
  SearchContacts(this._repository);

  final SearchRepository _repository;

  Future<List<SearchHit>> call(
    String query, {
    int limit = 20,
    int offset = 0,
  }) =>
      _repository.search(query, limit: limit, offset: offset);
}
