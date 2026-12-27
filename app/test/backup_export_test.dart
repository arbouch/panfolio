import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/l10n/app_localizations.dart';
import 'package:panfolio/presentation/providers/app_providers.dart';
import 'package:panfolio/presentation/screens/settings/backup_screen.dart';
import 'package:panfolio/presentation/theme/app_theme.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> pumpBackupScreen(
    WidgetTester tester, {
    required BackupFileSaver saveFile,
    required BackupFileSharer shareFile,
  }) async {
    SharedPreferences.setMockInitialValues({
      'settings_v1': '{"onboardingDone":true}',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
          home: BackupScreen(saveFile: saveFile, shareFile: shareFile),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapExport(WidgetTester tester) async {
    final button = find.text('Export backup file');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('shares the exported backup file after writing it', (
    tester,
  ) async {
    String? savedName;
    String? savedContent;
    ShareParams? sharedParams;

    await pumpBackupScreen(
      tester,
      saveFile: (name, content) async {
        savedName = name;
        savedContent = await content.join();
        return '/tmp/$name';
      },
      shareFile: (params) async {
        sharedParams = params;
        return const ShareResult('ok', ShareResultStatus.success);
      },
    );
    await tapExport(tester);

    expect(savedName, matches(RegExp(r'^panfolio_backup_\d{8}_\d{4}\.jsonl$')));
    expect(savedContent, contains('"app":"panfolio"'));
    expect(sharedParams, isNotNull);
    expect(sharedParams!.files, hasLength(1));
    expect(sharedParams!.files!.single.path, '/tmp/$savedName');
    expect(sharedParams!.files!.single.mimeType, 'application/json');
    expect(sharedParams!.fileNameOverrides, [savedName]);
    expect(find.text('Backup shared: $savedName'), findsOneWidget);
    expect(find.textContaining('Backup saved:'), findsNothing);
    expect(find.text('Last export: $savedName'), findsOneWidget);
  });

  testWidgets('does not report success when the share sheet is dismissed', (
    tester,
  ) async {
    String? savedName;
    await pumpBackupScreen(
      tester,
      saveFile: (name, content) async {
        savedName = name;
        await content.drain<void>();
        return '/tmp/$name';
      },
      shareFile: (_) async =>
          const ShareResult('', ShareResultStatus.dismissed),
    );
    await tapExport(tester);

    expect(
      find.text(
        'Backup share cancelled. The file was not saved outside the app.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Backup saved:'), findsNothing);
    expect(find.textContaining('Last export:'), findsNothing);
  });

  testWidgets('does not report success when the share sheet cannot open', (
    tester,
  ) async {
    await pumpBackupScreen(
      tester,
      saveFile: (name, content) async {
        await content.drain<void>();
        return '/tmp/$name';
      },
      shareFile: (_) async => throw Exception('share failed'),
    );
    await tapExport(tester);

    expect(
      find.textContaining(
        'Could not export: The backup file was created, but the share sheet '
        'could not be opened.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Backup saved:'), findsNothing);
    expect(find.textContaining('Last export:'), findsNothing);
  });
}
