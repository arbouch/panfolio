import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_strings.dart';
import '../../theme/app_tokens.dart';
import 'app_feedback.dart';

Future<void> showAddRecipeSheet(BuildContext context) {
  final router = GoRouter.of(context);
  return showAppSheet<void>(
    context,
    builder: (sheetContext) {
      void go(String route) {
        Navigator.of(sheetContext).pop();
        router.push(route);
      }

      return SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppSheetHeader(
              title: context.tr('Add recipe'),
              subtitle: context.tr(
                'Start from scratch or bring one in from anywhere.',
              ),
              icon: Icons.add,
            ),
            AppSheetOption(
              icon: Icons.edit_note,
              title: context.tr('Add manually'),
              subtitle: context.tr('Type your own recipe'),
              onTap: () => go('/recipe/new'),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.md,
                AppSpacing.screen,
                AppSpacing.xs,
              ),
              child: Text(
                context.tr('OR IMPORT').toUpperCase(),
                style: context.texts.labelSmall,
              ),
            ),
            AppSheetOption(
              icon: Icons.language,
              title: context.tr('Import from web'),
              subtitle: context.tr('Paste a recipe URL or page source'),
              onTap: () => go('/import'),
            ),
            AppSheetOption(
              icon: Icons.public,
              title: context.tr('Import from social media'),
              subtitle: context.tr(
                'Instagram, Facebook, TikTok, YouTube, Pinterest',
              ),
              onTap: () => go('/import/social'),
            ),
            AppSheetOption(
              icon: Icons.photo_camera_outlined,
              title: context.tr('Import from photo'),
              subtitle: context.tr('Scan a page or handwritten recipe'),
              onTap: () => go('/import/photo'),
            ),
            AppSheetOption(
              icon: Icons.content_paste,
              title: context.tr('Paste or upload text'),
              subtitle: context.tr(
                'Notes, Google Docs, Notion, Evernote, or a file',
              ),
              onTap: () => go('/import/text'),
            ),
            AppSheetOption(
              icon: Icons.mic_none,
              title: context.tr('Describe a recipe'),
              subtitle: context.tr('Use your voice to draft a recipe'),
              onTap: () => go('/import/voice'),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      );
    },
  );
}
