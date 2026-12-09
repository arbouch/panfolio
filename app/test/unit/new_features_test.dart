import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/core/utils/aisle_catalog.dart';
import 'package:panfolio/data/local/prefs_cookbook_repository.dart';
import 'package:panfolio/data/services/backup_service.dart';
import 'package:panfolio/data/services/share_service.dart';
import 'package:panfolio/data/services/social_importer.dart';
import 'package:panfolio/domain/entities/app_settings.dart';
import 'package:panfolio/domain/entities/cookbook.dart';
import 'package:panfolio/domain/entities/grocery.dart';
import 'package:panfolio/domain/entities/recipe.dart';
import 'package:panfolio/domain/services/nutrition_calculator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AisleCatalog', () {
    test('classifies common ingredients', () {
      expect(AisleCatalog.classify('Chicken breast'), 'Meat & Seafood');
      expect(AisleCatalog.classify('Whole milk'), 'Dairy & Eggs');
      expect(AisleCatalog.classify('Frozen peas'), 'Frozen');
      expect(AisleCatalog.classify('Olive oil'), 'Pantry');
      expect(AisleCatalog.classify('Paper towels'), 'Household');
      expect(AisleCatalog.classify('Sourdough bread'), 'Bakery');
      expect(AisleCatalog.classify('Bananas'), 'Produce');
      expect(AisleCatalog.classify('Mystery item'), 'Other');
    });

    test('orders aisles for shopping', () {
      final aisles = ['Other', 'Dairy & Eggs', 'Produce', 'Pantry']
        ..sort(AisleCatalog.compareAisles);
      expect(aisles.first, 'Produce');
      expect(aisles.last, 'Other');
    });
  });

  group('NutritionCalculator', () {
    test('estimates per-serving nutrition from grams and spoons', () {
      final now = DateTime.now();
      final recipe = Recipe(
        id: 'r1',
        title: 'Chicken',
        servings: 2,
        ingredients: const [
          RecipeIngredient(
            rawLine: '200 g chicken breast',
            name: 'chicken breast',
            quantity: 200,
            unit: 'g',
          ),
          RecipeIngredient(
            rawLine: '1 tbsp olive oil',
            name: 'olive oil',
            quantity: 1,
            unit: 'tbsp',
          ),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final estimate = NutritionCalculator().estimatePerServing(recipe);
      expect(estimate.calories, closeTo(225, 5));
      expect(estimate.proteinGrams, closeTo(31, 1));
      expect(estimate.fatGrams, closeTo(10.4, 1));
      expect(estimate.hasData, true);
    });

    test('ignores ingredients without a quantity', () {
      final now = DateTime.now();
      final recipe = Recipe(
        id: 'r2',
        title: 'Salt water',
        ingredients: const [
          RecipeIngredient(rawLine: 'Salt to taste', name: 'salt'),
        ],
        createdAt: now,
        updatedAt: now,
      );

      final estimate = NutritionCalculator().estimatePerServing(recipe);
      expect(estimate.hasData, false);
    });
  });

  group('Sharing', () {
    test('builds readable recipe text', () {
      final now = DateTime.now();
      final recipe = Recipe(
        id: 'r3',
        title: 'Garlic pasta',
        sourceUrl: 'https://example.com/pasta',
        servings: 2,
        ingredients: const [
          RecipeIngredient(
            rawLine: '200 g pasta',
            name: 'pasta',
            quantity: 200,
            unit: 'g',
          ),
        ],
        instructions: const ['Boil the pasta.', 'Toss with garlic.'],
        createdAt: now,
        updatedAt: now,
      );

      final text = ShareService().buildRecipeText(recipe);
      expect(text, contains('Garlic pasta'));
      expect(text, contains('200 g pasta'));
      expect(text, contains('1. Boil the pasta.'));
      expect(text, contains('https://example.com/pasta'));
      expect(text, contains('Shared from Panfolio'));
    });

    test('builds grocery text grouped by aisle and skips checked items', () {
      final now = DateTime.now();
      final list = GroceryList(
        id: 'g1',
        name: 'Weekly shop',
        createdAt: now,
        updatedAt: now,
        items: const [
          GroceryItem(id: 'i1', name: 'Milk', aisle: 'Dairy & Eggs'),
          GroceryItem(id: 'i2', name: 'Bananas', aisle: 'Produce'),
          GroceryItem(id: 'i3', name: 'Bread', checked: true, aisle: 'Bakery'),
        ],
      );

      final text = ShareService().buildGroceryText(list);
      expect(text, contains('2 items'));
      expect(text, contains('Dairy & Eggs'));
      expect(text, contains('• Milk'));
      expect(text, contains('Produce'));
      expect(text, isNot(contains('Bread')));
    });
  });

  group('SocialImporter', () {
    test('detects supported platforms', () {
      expect(
        SocialImporter.detectPlatform('https://www.instagram.com/reel/abc'),
        SocialPlatform.instagram,
      );
      expect(
        SocialImporter.detectPlatform('https://fb.watch/abc'),
        SocialPlatform.facebook,
      );
      expect(
        SocialImporter.detectPlatform('https://www.tiktok.com/@cook/video/1'),
        SocialPlatform.tiktok,
      );
      expect(
        SocialImporter.detectPlatform('https://youtu.be/abc'),
        SocialPlatform.youtube,
      );
      expect(
        SocialImporter.detectPlatform('https://pin.it/abc'),
        SocialPlatform.pinterest,
      );
      expect(
        SocialImporter.detectPlatform('https://example.com/recipe'),
        SocialPlatform.other,
      );
    });
  });

  group('Cookbooks', () {
    test('repository persists and deletes cookbooks', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = PrefsCookbookRepository(prefs);
      final now = DateTime.now();

      await repo.save(
        Cookbook(
          id: 'c1',
          name: 'Weeknights',
          description: 'Quick dinners',
          recipeIds: const ['r1', 'r2'],
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repo.save(
        Cookbook(id: 'c2', name: 'Baking', createdAt: now, updatedAt: now),
      );

      final all = repo.getAll();
      expect(all, hasLength(2));
      expect(all.first.name, 'Baking');
      expect(all.last.recipeIds, ['r1', 'r2']);

      await repo.delete('c2');
      expect(repo.getAll().single.id, 'c1');
    });
  });

  group('Nutrition persistence', () {
    test('recipe JSON keeps manual nutrition values', () {
      final now = DateTime.now();
      final recipe = Recipe(
        id: 'r4',
        title: 'Toast',
        calories: 120,
        proteinGrams: 4,
        carbsGrams: 20,
        fatGrams: 2,
        createdAt: now,
        updatedAt: now,
      );

      final restored = Recipe.fromJson(recipe.toJson());
      expect(restored.calories, 120);
      expect(restored.proteinGrams, 4);
      expect(restored.hasCustomNutrition, true);

      final cleared = restored.withNutrition();
      expect(cleared.hasCustomNutrition, false);
      expect(cleared.title, 'Toast');
    });
  });

  test('backup includes cookbooks and reads older backups', () {
    final now = DateTime.now();
    final service = BackupService();
    final payload = BackupPayload(
      recipes: [
        Recipe(id: 'r5', title: 'Soup', createdAt: now, updatedAt: now),
      ],
      groceryLists: const [],
      mealPlan: const [],
      cookbooks: [
        Cookbook(
          id: 'c3',
          name: 'Soups',
          recipeIds: const ['r5'],
          createdAt: now,
          updatedAt: now,
        ),
      ],
    );

    final decoded = service.decode(service.encode(payload));
    expect(decoded.cookbooks, hasLength(1));
    expect(decoded.cookbooks.single.recipeIds, ['r5']);

    final older = service.decode(
      '{"app":"papricka","version":1,"recipes":[],'
      '"groceryLists":[],"mealPlan":[]}',
    );
    expect(older.cookbooks, isEmpty);
  });

  test('unit system enum stays serialisation-safe', () {
    expect(
      AppSettings.fromJson({'units': 'imperial'}).units,
      UnitSystem.imperial,
    );
  });
}
