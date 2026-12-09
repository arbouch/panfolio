import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:panfolio/main.dart';
import 'package:panfolio/presentation/providers/app_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(SharedPreferences prefs) {
  return ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: const PanfolioApp(),
  );
}

void main() {
  testWidgets('App builds', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'settings_v1': '{"onboardingDone":true}',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(_app(prefs));
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsWidgets);
  });

  testWidgets('Onboarding leads into the library', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(_app(prefs));
    await tester.pumpAndSettle();

    expect(find.text('All your recipes, one place'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Your recipe library is empty'), findsOneWidget);
    expect(find.text('Recipes'), findsWidgets);
  });

  testWidgets('Can create a cookbook', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'settings_v1': '{"onboardingDone":true}',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(_app(prefs));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Cookbooks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cookbooks'));
    await tester.pumpAndSettle();

    expect(find.text('No cookbooks yet'), findsOneWidget);

    await tester.tap(find.text('Create a cookbook'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Weeknights');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('Weeknights'), findsOneWidget);
    expect(find.text('0 recipes'), findsOneWidget);
  });

  testWidgets('Can create a recipe manually', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'settings_v1': '{"onboardingDone":true}',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(_app(prefs));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add manually'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Test Pasta');

    final ingredientHint = find.text(
      '2 cups flour\n1 tbsp olive oil\nSalt and pepper',
    );
    final instructionHint = find.text('Chop the onions.\nSauté until golden.');
    final scrollable = find.byType(Scrollable).first;

    await tester.scrollUntilVisible(
      ingredientHint,
      200,
      scrollable: scrollable,
    );
    final ingredientField = find.ancestor(
      of: ingredientHint,
      matching: find.byType(TextField),
    );
    await tester.enterText(ingredientField, '200 g pasta\n2 tbsp olive oil');

    await tester.scrollUntilVisible(
      instructionHint,
      200,
      scrollable: scrollable,
    );
    final instructionField = find.ancestor(
      of: instructionHint,
      matching: find.byType(TextField),
    );
    await tester.enterText(instructionField, 'Boil pasta.\nToss with oil.');

    await tester.tap(find.text('Save recipe'));
    await tester.pumpAndSettle();

    expect(find.text('Test Pasta'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Ingredients'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Ingredients'));
    await tester.pumpAndSettle();
    expect(find.text('pasta'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Methods'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Methods'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Boil pasta.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Boil pasta.'), findsOneWidget);
  });

  testWidgets(
    'Planner empty-slot snackbar opens import and clears on tab change',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({
        'settings_v1': '{"onboardingDone":true}',
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(_app(prefs));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Meal Planner').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Add a recipe').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add a recipe').first);
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Add a recipe first.'), findsOneWidget);
      final action = tester.widget<SnackBarAction>(find.byType(SnackBarAction));
      action.onPressed();
      await tester.pumpAndSettle();
      expect(find.text('Import a recipe'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add a recipe').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add a recipe').first);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Add a recipe first.'), findsOneWidget);

      await tester.tap(find.text('Recipes').last);
      await tester.pumpAndSettle();
      expect(find.text('Add a recipe first.'), findsNothing);
    },
  );
}
