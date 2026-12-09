import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/data/local/prefs_recipe_repository.dart';
import 'package:panfolio/domain/repositories/recipe_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('recipe repository persists, favorites and deletes', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = PrefsRecipeRepository(prefs);
    final now = DateTime.now();

    await repo.save(
      Recipe(
        id: 'recipe-1',
        title: 'Tomato soup',
        ingredients: const [
          RecipeIngredient(rawLine: '2 cups tomatoes', name: 'tomatoes'),
        ],
        instructions: const ['Simmer everything.'],
        createdAt: now,
        updatedAt: now,
      ),
    );

    expect(repo.getAll(), hasLength(1));
    expect(repo.getById('recipe-1')?.title, 'Tomato soup');
    expect(repo.getAll().first.ingredients.first.name, 'tomatoes');

    await repo.toggleFavorite('recipe-1');
    expect(repo.getById('recipe-1')?.isFavorite, true);

    await repo.markCooked('recipe-1');
    expect(repo.getById('recipe-1')?.cookedCount, 1);

    await repo.delete('recipe-1');
    expect(repo.getAll(), isEmpty);
  });

  test('recipe repository round-trips through JSON storage', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = PrefsRecipeRepository(prefs);
    final now = DateTime.now();

    await repo.save(
      Recipe(
        id: 'recipe-2',
        title: 'Pancakes',
        description: 'Fluffy',
        servings: 4,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final reloaded = PrefsRecipeRepository(prefs).getById('recipe-2');
    expect(reloaded?.title, 'Pancakes');
    expect(reloaded?.description, 'Fluffy');
    expect(reloaded?.servings, 4);
  });

  test(
    'recipe summaries support search, favorites, sorting and paging',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = PrefsRecipeRepository(prefs);
      final now = DateTime.now();

      await repo.save(
        Recipe(
          id: 'a',
          title: 'Apple pie',
          ingredients: const [
            RecipeIngredient(rawLine: '3 apples', name: 'apples'),
          ],
          isFavorite: true,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repo.save(
        Recipe(
          id: 'b',
          title: 'Banana bread',
          createdAt: now,
          updatedAt: now.add(const Duration(minutes: 1)),
        ),
      );
      await repo.save(
        Recipe(
          id: 'c',
          title: 'Cherry tart',
          createdAt: now,
          updatedAt: now.add(const Duration(minutes: 2)),
        ),
      );

      expect(repo.count(), 3);
      expect(repo.count(favoritesOnly: true), 1);
      expect(repo.getSummaries(limit: 2), hasLength(2));
      expect(repo.getSummaries(offset: 2, limit: 2).single.title, 'Apple pie');
      expect(
        repo.getSummaries(sort: RecipeSortMode.title).map((s) => s.title),
        ['Apple pie', 'Banana bread', 'Cherry tart'],
      );
      expect(repo.getSummaries(query: 'apples').single.title, 'Apple pie');
      expect(repo.getSummaries(favoritesOnly: true).single.id, 'a');
    },
  );
}
