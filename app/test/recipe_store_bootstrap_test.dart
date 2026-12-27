import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/data/local/prefs_recipe_repository.dart';
import 'package:panfolio/data/local/recipe_store_exception.dart';
import 'package:panfolio/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('shows a localized error and retries opening the recipe store', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'settings_v1': '{"onboardingDone":true}',
    });
    final prefs = await SharedPreferences.getInstance();
    var calls = 0;

    await tester.pumpWidget(
      RecipeStoreBootstrap(
        prefs: prefs,
        openRepository: (prefs) async {
          calls++;
          if (calls == 1) {
            throw const RecipeStoreException('database locked');
          }
          return PrefsRecipeRepository(prefs);
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(calls, 1);
    expect(find.text('Recipes unavailable'), findsOneWidget);
    expect(
      find.text(
        'Panfolio could not open the local recipe database. Nothing was '
        'deleted or overwritten. Try again.',
      ),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'Retry'), findsOneWidget);
    expect(find.byType(PanfolioApp), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.byType(PanfolioApp), findsOneWidget);
    expect(find.text('Recipes unavailable'), findsNothing);
    expect(find.text('Your recipe library is empty'), findsOneWidget);
  });
}
