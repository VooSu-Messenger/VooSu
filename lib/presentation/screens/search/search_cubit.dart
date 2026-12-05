import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/entities/search_hit.dart';
import 'package:voosu/domain/usecases/search/search_contacts.dart';

class SearchState {
  const SearchState({
    this.query = '',
    this.results = const [],
    this.loading = false,
    this.error,
  });

  final String query;
  final List<SearchHit> results;
  final bool loading;
  final String? error;

  SearchState copyWith({
    String? query,
    List<SearchHit>? results,
    bool? loading,
    String? error,
    bool clearError = false,
  }) {
    return SearchState(
      query: query ?? this.query,
      results: results ?? this.results,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SearchCubit extends Cubit<SearchState> {
  SearchCubit(this._searchContacts) : super(const SearchState());

  final SearchContacts _searchContacts;
  Timer? _debounce;

  void setQuery(String query) {
    emit(state.copyWith(query: query, clearError: true));
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      emit(state.copyWith(results: const [], loading: false));
      return;
    }

    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _runSearch(query),
    );
  }

  Future<void> _runSearch(String query) async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final results = await _searchContacts(query);
      if (state.query.trim() == query.trim()) {
        emit(state.copyWith(results: results, loading: false));
      }
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
