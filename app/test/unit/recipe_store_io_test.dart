import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/core/constants/app_constants.dart';
import 'package:panfolio/data/local/recipe_store_exception.dart';
import 'package:panfolio/data/local/recipe_store_io.dart';
import 'package:panfolio/data/local/sqlite_recipe_repository.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'throws and leaves legacy recipes intact when the store cannot open',
    () async {
      final temp = await Directory.systemTemp.createTemp(
        'panfolio_recipe_store_test_',
      );
      addTearDown(() async {
        if (await temp.exists()) {
          await temp.delete(recursive: true);
        }
      });
      final blocker = File(p.join(temp.path, AppConstants.appName));
      await blocker.writeAsString('not a directory');

      const legacy = '[{"id":"r1","title":"Legacy soup"}]';
      SharedPreferences.setMockInitialValues({
        SqliteRecipeRepository.legacyStorageKey: legacy,
      });
      final prefs = await SharedPreferences.getInstance();

      await expectLater(
        createRecipeRepository(prefs, supportDirectory: temp),
        throwsA(isA<RecipeStoreException>()),
      );

      expect(prefs.getString(SqliteRecipeRepository.legacyStorageKey), legacy);
      expect(await blocker.exists(), isTrue);
    },
  );
}
