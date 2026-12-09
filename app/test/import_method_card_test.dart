import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/l10n/app_localizations.dart';
import 'package:panfolio/presentation/screens/import/import_widgets.dart';
import 'package:panfolio/presentation/theme/app_theme.dart';

void main() {
  testWidgets('import method card grows for wrapped French and Arabic copy', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(472, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final entry in const [
      (
        Locale('fr'),
        'Photo du livre de recettes',
        'Scanner une page ou une fiche recette',
      ),
      (Locale('ar'), 'صورة كتاب الوصفات', 'امسح صفحة أو بطاقة وصفة'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          locale: entry.$1,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 212,
                child: ImportMethodCard(
                  icon: Icons.photo_camera_outlined,
                  title: entry.$2,
                  subtitle: entry.$3,
                  tint: Colors.orange,
                  onTap: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    }
  });
}
