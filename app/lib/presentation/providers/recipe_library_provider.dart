import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/repositories/recipe_repository.dart';
import 'app_providers.dart';

class RecipeLibraryState {
  final List<RecipeSummary> items;
  final int total;
  final bool loadingMore;
  final bool hasMore;
  final String query;
  final bool favoritesOnly;
  final RecipeSortMode sort;

  const RecipeLibraryState({
    this.items = const [],
    this.total = 0,
    this.loadingMore = false,
    this.hasMore = false,
    this.query = '',
    this.favoritesOnly = false,
    this.sort = RecipeSortMode.newest,
  });

  RecipeLibraryState copyWith({
    List<RecipeSummary>? items,
    int? total,
    bool? loadingMore,
    bool? hasMore,
    String? query,
    bool? favoritesOnly,
    RecipeSortMode? sort,
  }) {
    return RecipeLibraryState(
      items: items ?? this.items,
      total: total ?? this.total,
      loadingMore: loadingMore ?? this.loadingMore,
      hasMore: hasMore ?? this.hasMore,
      query: query ?? this.query,
      favoritesOnly: favoritesOnly ?? this.favoritesOnly,
      sort: sort ?? this.sort,
    );
  }
}

final recipeLibraryProvider =
    NotifierProvider<RecipeLibraryNotifier, RecipeLibraryState>(
      RecipeLibraryNotifier.new,
    );

class RecipeLibraryNotifier extends Notifier<RecipeLibraryState> {
  static const int pageSize = 60;

  String _query = '';
  bool _favoritesOnly = false;
  RecipeSortMode _sort = RecipeSortMode.newest;

  @override
  RecipeLibraryState build() {
    ref.watch(recipeRevisionProvider);
    final repository = ref.watch(recipeRepositoryProvider);
    return _load(repository, offset: 0);
  }

  RecipeLibraryState _load(RecipeRepository repository, {required int offset}) {
    final items = repository.getSummaries(
      offset: offset,
      limit: pageSize,
      query: _query,
      favoritesOnly: _favoritesOnly,
      sort: _sort,
    );
    final total = repository.count(
      query: _query,
      favoritesOnly: _favoritesOnly,
    );
    return RecipeLibraryState(
      items: items,
      total: total,
      hasMore: items.length < total,
      query: _query,
      favoritesOnly: _favoritesOnly,
      sort: _sort,
    );
  }

  void setQuery(String value) {
    final next = value.trim();
    if (next == _query) return;
    _query = next;
    _reload();
  }

  void setFavoritesOnly(bool value) {
    if (value == _favoritesOnly) return;
    _favoritesOnly = value;
    _reload();
  }

  void setSort(RecipeSortMode value) {
    if (value == _sort) return;
    _sort = value;
    _reload();
  }

  void clearFilters() {
    if (_query.isEmpty && !_favoritesOnly) return;
    _query = '';
    _favoritesOnly = false;
    _reload();
  }

  void _reload() {
    state = _load(ref.read(recipeRepositoryProvider), offset: 0);
  }

  void loadMore() {
    if (state.loadingMore || !state.hasMore) return;
    state = state.copyWith(loadingMore: true);
    final repository = ref.read(recipeRepositoryProvider);
    final next = repository.getSummaries(
      offset: state.items.length,
      limit: pageSize,
      query: _query,
      favoritesOnly: _favoritesOnly,
      sort: _sort,
    );
    final items = [...state.items, ...next];
    state = state.copyWith(
      items: items,
      loadingMore: false,
      hasMore: items.length < state.total,
    );
  }
}
