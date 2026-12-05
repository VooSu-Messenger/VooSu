import 'package:voosu/domain/entities/search_hit.dart';
import 'package:voosu/domain/repositories/search_repository.dart';

class SearchContacts {
  SearchContacts(this._repository);

  final SearchRepository _repository;

  Future<List<SearchHit>> call(String query) => _repository.search(query);
}
