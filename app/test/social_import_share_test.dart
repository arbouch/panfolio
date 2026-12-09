import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/data/services/social_importer.dart';
import 'package:panfolio/domain/services/recipe_parser.dart';
import 'package:panfolio/l10n/app_localizations.dart';
import 'package:panfolio/presentation/providers/app_providers.dart';
import 'package:panfolio/presentation/screens/import/social_import_screen.dart';
import 'package:panfolio/presentation/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSocialImporter implements SocialImporter {
  final urls = <String>[];

  @override
  Future<SocialImportResult> import(String url) async {
    urls.add(url);
    return SocialImportResult(
      recipe: ParsedRecipe(
        title: 'Shared pasta',
        sourceUrl: url,
        ingredients: const ['200 g pasta'],
        instructions: const ['Boil the pasta.'],
      ),
      platform: SocialPlatform.tiktok,
      usedCaptionFallback: false,
    );
  }
}

void main() {
  testWidgets('auto imports a link shared into the app', (tester) async {
    SharedPreferences.setMockInitialValues({
      'settings_v1': '{"onboardingDone":true}',
    });
    final prefs = await SharedPreferences.getInstance();
    final importer = _FakeSocialImporter();
    const sharedUrl = 'https://www.tiktok.com/@chef/video/123';

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
          home: SocialImportScreen(initialUrl: sharedUrl, importer: importer),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(importer.urls, [sharedUrl]);
    expect(find.text('Shared pasta'), findsWidgets);
  });
}
