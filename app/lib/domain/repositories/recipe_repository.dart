import '../entities/recipe.dart';
import '../entities/recipe_summary.dart';

export '../entities/recipe.dart';
export '../entities/recipe_summary.dart';

enum RecipeSortMode { newest, title, recentlyCooked }

abstract class RecipeRepository {
  List<Recipe> getAll();
  Recipe? getById(String id);
  List<RecipeSummary> getSummaries({
    int offset = 0,
    int limit = 60,
    String query = '',
    bool favoritesOnly = false,
    RecipeSortMode sort = RecipeSortMode.newest,
  });
  int count({String query = '', bool favoritesOnly = false});
  Future<void> save(Recipe recipe);
  Future<void> delete(String id);
  Future<void> toggleFavorite(String id);
  Future<void> markCooked(String id);
  Future<void> replaceAll(List<Recipe> recipes);
}
