import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';

Future<bool> ensureImportConsent(BuildContext context, WidgetRef ref) async {
  if (ref.read(settingsProvider).importConsentGiven) return true;
  final accepted = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(dialogContext.tr('Before you import')),
      content: Text(
        dialogContext.tr(
          'Only import recipes you have the right to save or adapt. Imported '
          'content stays on this device and is never uploaded by Panfolio. '
          "You are responsible for respecting copyright and each site's terms.",
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(dialogContext.tr('Cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(dialogContext.tr('I agree')),
        ),
      ],
    ),
  );
  if (accepted != true) return false;
  await ref.read(settingsProvider.notifier).setImportConsentGiven(true);
  return true;
}
