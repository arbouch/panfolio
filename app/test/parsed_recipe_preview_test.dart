import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/domain/services/recipe_parser.dart';
import 'package:panfolio/l10n/app_localizations.dart';
import 'package:panfolio/presentation/theme/app_theme.dart';
import 'package:panfolio/presentation/widgets/parsed_recipe_preview.dart';

void main() {
  testWidgets('preview actions fit a narrow French screen', (tester) async {
    tester.view.physicalSize = const Size(472, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: ParsedRecipePreview(
                parsed: const ParsedRecipe(
                  title: 'à la tomate',
                  sourceUrl: 'voice',
                  ingredients: [
                    '200 g de pâtes',
                    '1 tasse de sauce tomate de cuillère à soupe de crème',
                  ],
                  instructions: ['Mélanger et servir.'],
                ),
                onSave: () {},
                onSaveAndEdit: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Enregistrer la recette'), findsOneWidget);
    expect(find.text('Enregistrer et modifier'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
