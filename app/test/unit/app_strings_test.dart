import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/data/services/share_service.dart';
import 'package:panfolio/domain/entities/grocery.dart';
import 'package:panfolio/domain/entities/recipe.dart';
import 'package:panfolio/l10n/app_strings.dart';

void main() {
  group('AppStrings', () {
    test('falls back to English and fills placeholders', () {
      expect(
        AppStrings.tr(const Locale('en'), '+ {count} more', args: {'count': 3}),
        '+ 3 more',
      );
      expect(AppStrings.tr(const Locale('en'), 'Unknown key'), 'Unknown key');
    });

    test('translates French UI strings', () {
      expect(
        AppStrings.tr(const Locale('fr'), 'Save recipe'),
        'Enregistrer la recette',
      );
      expect(
        AppStrings.tr(const Locale('fr'), 'Save & edit'),
        'Enregistrer et modifier',
      );
      expect(
        AppStrings.tr(const Locale('fr'), '+ {count} more', args: {'count': 3}),
        '+ 3 de plus',
      );
    });

    test('translates redesign strings in French and Arabic', () {
      expect(
        AppStrings.tr(const Locale('fr'), 'Your collections'),
        'Vos collections',
      );
      expect(AppStrings.tr(const Locale('ar'), 'Your collections'), 'مجموعاتك');
      expect(AppStrings.tr(const Locale('fr'), 'Basics'), 'L’essentiel');
      expect(
        AppStrings.tr(
          const Locale('fr'),
          'Decrease {label}',
          args: {'label': 'Servings'},
        ),
        'Diminuer Servings',
      );
    });

    test('translates backup sharing messages in French and Arabic', () {
      expect(
        AppStrings.tr(
          const Locale('fr'),
          'Backup shared: {name}',
          args: {'name': 'backup.jsonl'},
        ),
        'Sauvegarde partagée : backup.jsonl',
      );
      expect(
        AppStrings.tr(
          const Locale('ar'),
          'Backup share cancelled. The file was not saved outside the app.',
        ),
        'تم إلغاء مشاركة النسخة الاحتياطية. لم يُحفظ الملف خارج التطبيق.',
      );
      expect(
        AppStrings.tr(
          const Locale('fr'),
          'The backup file was created, but the share sheet could not be opened.',
        ),
        'Le fichier de sauvegarde a été créé, mais la feuille de partage n’a pas pu être ouverte.',
      );
      expect(
        AppStrings.tr(const Locale('fr'), 'Recipes unavailable'),
        'Recettes indisponibles',
      );
      expect(
        AppStrings.tr(const Locale('ar'), 'Recipes unavailable'),
        'الوصفات غير متاحة',
      );
    });

    test('uses French and Arabic plural counts', () {
      expect(AppStrings.count(const Locale('fr'), 'recipe', 0), '0 recette');
      expect(AppStrings.count(const Locale('fr'), 'recipe', 2), '2 recettes');

      final arabicCounts = [0, 1, 2, 5, 11]
          .map((count) => AppStrings.count(const Locale('ar'), 'recipe', count))
          .toList();
      expect(arabicCounts.toSet(), hasLength(5));
      expect(arabicCounts[3], contains('5'));
      expect(arabicCounts[4], contains('11'));
    });

    test('formats durations per locale', () {
      expect(AppStrings.minutes(const Locale('fr'), 90), '1 h 30 min');
      expect(AppStrings.minutes(const Locale('en'), 25), '25 min');
      expect(
        AppStrings.duration(const Locale('fr'), const Duration(seconds: 30)),
        '30 s',
      );
      expect(
        AppStrings.minutes(const Locale('ar'), 90),
        isNot(contains('90 min')),
      );
    });

    test('localizes known service messages and keeps unknown ones', () {
      expect(
        AppStrings.serviceMessage(
          const Locale('fr'),
          'Scraper service returned 503.',
        ),
        'Le service d’extraction a renvoyé 503.',
      );
      expect(
        AppStrings.serviceMessage(const Locale('fr'), 'Custom failure'),
        'Custom failure',
      );
    });
  });

  group('ShareService localization', () {
    test('builds French recipe text', () {
      final now = DateTime.now();
      final recipe = Recipe(
        id: 'r1',
        title: 'Garlic pasta',
        sourceUrl: 'https://example.com/pasta',
        ingredients: const [
          RecipeIngredient(
            rawLine: '200 g pasta',
            name: 'pasta',
            quantity: 200,
            unit: 'g',
          ),
        ],
        instructions: const ['Boil the pasta.'],
        createdAt: now,
        updatedAt: now,
      );

      final text = ShareService().buildRecipeText(
        recipe,
        locale: const Locale('fr'),
      );
      expect(text, contains('Ingrédients'));
      expect(text, contains('Instructions'));
      expect(text, contains('Source : https://example.com/pasta'));
      expect(text, contains('Partagé depuis Panfolio'));
    });

    test('builds French grocery text with translated aisles', () {
      final now = DateTime.now();
      final list = GroceryList(
        id: 'g1',
        name: 'Weekly shop',
        createdAt: now,
        updatedAt: now,
        items: const [
          GroceryItem(id: 'i1', name: 'Milk', aisle: 'Dairy & Eggs'),
          GroceryItem(id: 'i2', name: 'Bread', checked: true, aisle: 'Bakery'),
        ],
      );

      final text = ShareService().buildGroceryText(
        list,
        locale: const Locale('fr'),
      );
      expect(text, contains('1 article'));
      expect(text, contains('Produits laitiers et œufs'));
      expect(text, contains('Partagé depuis Panfolio'));
      expect(text, isNot(contains('Bread')));
    });
  });
}
