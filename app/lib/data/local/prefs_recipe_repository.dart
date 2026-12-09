import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/recipe_repository.dart';

class PrefsRecipeRepository implements RecipeRepository {
  static const String storageKey = 'recipes_v1';

  final SharedPreferences prefs;

  PrefsRecipeRepository(this.prefs);

  @override
  List<Recipe> getAll() {
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final recipes = decoded
          .whereType<Map>()
          .map((e) => Recipe.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      recipes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return recipes;
    } catch (_) {
      return [];
    }
  }

  @override
  Recipe? getById(String id) {
    for (final recipe in getAll()) {
      if (recipe.id == id) return recipe;
    }
    return null;
  }

  @override
  List<RecipeSummary> getSummaries({
    int offset = 0,
    int limit = 60,
    String query = '',
    bool favoritesOnly = false,
    RecipeSortMode sort = RecipeSortMode.newest,
  }) {
    final matches = _matching(query, favoritesOnly, sort);
    if (offset >= matches.length) return const [];
    final end = (offset + limit).clamp(0, matches.length).toInt();
    return matches.sublist(offset, end).map(RecipeSummary.fromRecipe).toList();
  }

  @override
  int count({String query = '', bool favoritesOnly = false}) {
    return _matching(query, favoritesOnly, RecipeSortMode.newest).length;
  }

  List<Recipe> _matching(
    String query,
    bool favoritesOnly,
    RecipeSortMode sort,
  ) {
    final needle = query.trim().toLowerCase();
    final result = getAll().where((recipe) {
      if (favoritesOnly && !recipe.isFavorite) return false;
      if (needle.isEmpty) return true;
      return recipe.title.toLowerCase().contains(needle) ||
          (recipe.description?.toLowerCase().contains(needle) ?? false) ||
          recipe.ingredients.any(
            (ingredient) =>
                ingredient.name.toLowerCase().contains(needle) ||
                ingredient.rawLine.toLowerCase().contains(needle),
          ) ||
          recipe.tags.any((tag) => tag.toLowerCase().contains(needle)) ||
          recipe.categories.any(
            (category) => category.toLowerCase().contains(needle),
          );
    }).toList();

    switch (sort) {
      case RecipeSortMode.newest:
        result.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      case RecipeSortMode.title:
        result.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case RecipeSortMode.recentlyCooked:
        result.sort((a, b) {
          final aDate = a.lastCookedAt;
          final bDate = b.lastCookedAt;
          if (aDate == null && bDate == null) {
            return b.updatedAt.compareTo(a.updatedAt);
          }
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          return bDate.compareTo(aDate);
        });
    }
    return result;
  }

  @override
  Future<void> save(Recipe recipe) async {
    final recipes = getAll();
    final index = recipes.indexWhere((e) => e.id == recipe.id);
    if (index >= 0) {
      recipes[index] = recipe;
    } else {
      recipes.add(recipe);
    }
    await _write(recipes);
  }

  @override
  Future<void> delete(String id) async {
    final recipes = getAll()..removeWhere((e) => e.id == id);
    await _write(recipes);
  }

  @override
  Future<void> toggleFavorite(String id) async {
    final recipes = getAll();
    final index = recipes.indexWhere((e) => e.id == id);
    if (index < 0) return;
    final recipe = recipes[index];
    recipes[index] = recipe.copyWith(
      isFavorite: !recipe.isFavorite,
      updatedAt: DateTime.now(),
    );
    await _write(recipes);
  }

  @override
  Future<void> markCooked(String id) async {
    final recipes = getAll();
    final index = recipes.indexWhere((e) => e.id == id);
    if (index < 0) return;
    final recipe = recipes[index];
    recipes[index] = recipe.copyWith(
      cookedCount: recipe.cookedCount + 1,
      lastCookedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    await _write(recipes);
  }

  @override
  Future<void> replaceAll(List<Recipe> recipes) async {
    await _write(recipes);
  }

  Future<void> _write(List<Recipe> recipes) async {
    final encoded = jsonEncode(recipes.map((e) => e.toJson()).toList());
    await prefs.setString(storageKey, encoded);
  }
}
