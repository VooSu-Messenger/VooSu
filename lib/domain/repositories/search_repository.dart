import 'package:voosu/domain/entities/search_hit.dart';

abstract class SearchRepository {
  Future<List<SearchHit>> search(String query);

  void clearLocal();
}
