import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/repositories/recipe_repository.dart';
import 'recipe_store_exception.dart';
import 'sqlite_recipe_repository.dart';

Future<RecipeRepository> createRecipeRepository(
  SharedPreferences prefs, {
  Directory? supportDirectory,
}) async {
  Database? database;
  SqliteRecipeRepository? repository;
  try {
    final support = supportDirectory ?? await getApplicationSupportDirectory();
    final folder = Directory(p.join(support.path, AppConstants.appName));
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    database = sqlite3.open(
      p.join(folder.path, SqliteRecipeRepository.databaseName),
    );
    repository = SqliteRecipeRepository(database);
    await repository.migrateFromPrefs(prefs);
    return repository;
  } catch (error) {
    if (repository != null) {
      try {
        repository.close();
      } catch (_) {}
    } else if (database != null) {
      try {
        database.dispose();
      } catch (_) {}
    }
    if (error is RecipeStoreException) rethrow;
    throw RecipeStoreException(
      'The local recipe database could not be opened. '
      'Your existing data has not been changed.',
      cause: error,
    );
  }
}
