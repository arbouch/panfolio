import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/recipe_repository.dart';
import 'prefs_recipe_repository.dart';

Future<RecipeRepository> createRecipeRepository(SharedPreferences prefs) async {
  return PrefsRecipeRepository(prefs);
}
