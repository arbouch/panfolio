import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/repositories/recipe_repository.dart';
import 'prefs_recipe_repository.dart';
import 'sqlite_recipe_repository.dart';

Future<RecipeRepository> createRecipeRepository(SharedPreferences prefs) async {
  try {
    final support = await getApplicationSupportDirectory();
    final folder = Directory(p.join(support.path, AppConstants.appName));
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final database = sqlite3.open(
      p.join(folder.path, SqliteRecipeRepository.databaseName),
    );
    final repository = SqliteRecipeRepository(database);
    await repository.migrateFromPrefs(prefs);
    return repository;
  } catch (_) {
    return PrefsRecipeRepository(prefs);
  }
}
