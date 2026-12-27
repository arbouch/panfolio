import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/platform/file_saver.dart';
import '../../../data/services/backup_service.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_feedback.dart';
import '../../widgets/ui/app_layout.dart';

typedef BackupFileSaver =
    Future<String?> Function(String fileName, Stream<String> content);
typedef BackupFileSharer = Future<ShareResult> Function(ShareParams params);

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key, this.saveFile, this.shareFile});

  final BackupFileSaver? saveFile;
  final BackupFileSharer? shareFile;

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  final BackupService _service = BackupService();
  bool _busy = false;
  String? _lastExport;

  BackupPayload _payload() {
    return BackupPayload(
      recipes: ref.read(recipeListProvider),
      groceryLists: ref.read(groceryListsProvider),
      mealPlan: ref.read(mealPlanProvider),
      cookbooks: ref.read(cookbooksProvider),
      health: ref.read(healthProvider),
    );
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final name = 'panfolio_backup_$stamp.jsonl';
      final save = widget.saveFile ?? saveTextFileFromStream;
      final path = await save(name, _service.encodeLines(_payload()));
      if (!mounted) return;
      if (path == null) {
        throw const FileSaveException('The backup file could not be saved.');
      }
      if (kIsWeb) {
        setState(() => _lastExport = name);
        showAppSnackBar(
          context,
          context.tr('Backup downloaded: {name}', args: {'name': name}),
          icon: Icons.check_circle_outline_rounded,
        );
        return;
      }
      final share = widget.shareFile ?? SharePlus.instance.share;
      final ShareResult result;
      try {
        result = await share(
          ShareParams(
            files: [XFile(path, mimeType: 'application/json')],
            fileNameOverrides: [name],
            sharePositionOrigin: _shareOrigin(context),
          ),
        );
      } catch (_) {
        throw const FileSaveException(
          'The backup file was created, but the share sheet could not be opened.',
        );
      }
      if (!mounted) return;
      switch (result.status) {
        case ShareResultStatus.success:
          setState(() => _lastExport = name);
          showAppSnackBar(
            context,
            context.tr('Backup shared: {name}', args: {'name': name}),
            icon: Icons.check_circle_outline_rounded,
          );
          break;
        case ShareResultStatus.dismissed:
          showAppSnackBar(
            context,
            context.tr(
              'Backup share cancelled. The file was not saved outside the app.',
            ),
            icon: Icons.info_outline_rounded,
          );
          break;
        case ShareResultStatus.unavailable:
          setState(() => _lastExport = name);
          showAppSnackBar(
            context,
            context.tr('Backup exported: {name}', args: {'name': name}),
            icon: Icons.check_circle_outline_rounded,
          );
          break;
      }
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        context.tr(
          'Could not export: {error}',
          args: {'error': _errorMessage(context, error)},
        ),
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Rect? _shareOrigin(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  String _errorMessage(BuildContext context, Object error) {
    if (error is FileSaveException) {
      return context.tr(
        error.storageFull
            ? 'Not enough free storage to save the backup. '
                  'Free up space and try again.'
            : error.message,
      );
    }
    if (error is FormatException) return error.message;
    return context.serviceMessage(error.toString());
  }

  Future<void> _copy() async {
    final json = _service.encode(_payload());
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) return;
    showAppSnackBar(
      context,
      context.tr('Backup JSON copied to clipboard.'),
      icon: Icons.copy_all_outlined,
    );
  }

  Future<void> _import() async {
    setState(() => _busy = true);
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json', 'jsonl'],
        withData: kIsWeb,
        withReadStream: !kIsWeb,
      );
      if (result == null) return;
      if (!mounted) return;
      final file = result.files.single;
      final readStream = file.readStream;
      final bytes = file.bytes;
      final BackupPayload payload;
      if (readStream != null) {
        payload = await _service.decodeStream(readStream);
      } else if (bytes != null) {
        payload = _service.decode(utf8.decode(bytes));
      } else {
        throw FormatException(
          context.tr('The selected file could not be read.'),
        );
      }
      if (!mounted) return;
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AppDialog(
          title: context.tr('Restore backup?'),
          icon: Icons.settings_backup_restore_rounded,
          message: context.tr(
            'Your current data will be replaced with this backup.',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BackupCountRow(
                icon: Icons.menu_book_outlined,
                label: context.trc('recipe', payload.recipes.length),
              ),
              _BackupCountRow(
                icon: Icons.shopping_basket_outlined,
                label: context.trc('groceryList', payload.groceryLists.length),
              ),
              _BackupCountRow(
                icon: Icons.calendar_month_outlined,
                label: context.trc('mealPlanEntry', payload.mealPlan.length),
              ),
              _BackupCountRow(
                icon: Icons.collections_bookmark_outlined,
                label: context.trc('cookbook', payload.cookbooks.length),
              ),
              _BackupCountRow(
                icon: Icons.monitor_weight_outlined,
                label: context.trc(
                  'weightEntry',
                  payload.health.weightEntries.length,
                ),
              ),
              _BackupCountRow(
                icon: Icons.water_drop_outlined,
                label: context.trc('waterLog', payload.health.waterLogs.length),
              ),
            ],
          ),
          actions: [
            AppButton(
              label: context.tr('Cancel'),
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: () => Navigator.pop(dialogContext, false),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppButton(
              label: context.tr('Restore'),
              icon: Icons.restore_rounded,
              expand: true,
              onPressed: () => Navigator.pop(dialogContext, true),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await ref.read(recipeListProvider.notifier).replaceAll(payload.recipes);
      await ref
          .read(groceryListsProvider.notifier)
          .replaceAll(payload.groceryLists);
      await ref.read(mealPlanProvider.notifier).replaceAll(payload.mealPlan);
      await ref.read(cookbooksProvider.notifier).replaceAll(payload.cookbooks);
      await ref.read(healthProvider.notifier).replaceAll(payload.health);
      if (!mounted) return;
      showAppSnackBar(
        context,
        context.tr('Backup restored.'),
        icon: Icons.check_circle_outline_rounded,
      );
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        context.tr(
          'Could not restore: {error}',
          args: {'error': _errorMessage(context, error)},
        ),
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final recipeCount = ref.watch(recipeCountProvider);
    final lists = ref.watch(groceryListsProvider);
    final plan = ref.watch(mealPlanProvider);
    final cookbooks = ref.watch(cookbooksProvider);
    final health = ref.watch(healthProvider);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Backup & restore'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.xs,
              AppSpacing.screen,
              AppSpacing.xxl,
            ),
            children: [
              AppPanel(
                color: palette.primarySoft,
                border: Border.all(
                  color: palette.primary.withValues(alpha: 0.18),
                ),
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: palette.primary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.inventory_2_outlined,
                        color: palette.onPrimary,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('Your data, portable'),
                            style: context.texts.headlineSmall?.copyWith(
                              color: palette.onPrimarySoft,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.tr(
                              'Create a complete JSON backup of your recipes, '
                              'plans, lists, cookbooks and health history.',
                            ),
                            style: context.texts.bodyMedium?.copyWith(
                              color: palette.onPrimarySoft.withValues(
                                alpha: 0.82,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSectionHeader(title: context.tr('Your data')),
              const SizedBox(height: AppSpacing.xs),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth > 620;
                  return GridView.count(
                    crossAxisCount: wide ? 3 : 2,
                    crossAxisSpacing: AppSpacing.xs,
                    mainAxisSpacing: AppSpacing.xs,
                    childAspectRatio: wide ? 2.0 : 1.55,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      AppStatTile(
                        label: context.tr('Recipes'),
                        value: '$recipeCount',
                        icon: Icons.menu_book_outlined,
                      ),
                      AppStatTile(
                        label: context.tr('Grocery lists'),
                        value: '${lists.length}',
                        icon: Icons.shopping_basket_outlined,
                        accent: palette.water,
                      ),
                      AppStatTile(
                        label: context.tr('Meal entries'),
                        value: '${plan.length}',
                        icon: Icons.calendar_month_outlined,
                        accent: palette.carbs,
                      ),
                      AppStatTile(
                        label: context.tr('Cookbooks'),
                        value: '${cookbooks.length}',
                        icon: Icons.collections_bookmark_outlined,
                        accent: palette.fat,
                      ),
                      AppStatTile(
                        label: context.tr('Weight entries'),
                        value: '${health.weightEntries.length}',
                        icon: Icons.monitor_weight_outlined,
                        accent: palette.primary,
                      ),
                      AppStatTile(
                        label: context.tr('Water logs'),
                        value: '${health.waterLogs.length}',
                        icon: Icons.water_drop_outlined,
                        accent: palette.water,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSectionHeader(title: context.tr('Export')),
              const SizedBox(height: AppSpacing.xs),
              AppPanel(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                        'Create a portable JSON file containing all of your '
                        'Panfolio data.',
                      ),
                      style: context.texts.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: context.tr(
                        _busy ? 'Working...' : 'Export backup file',
                      ),
                      icon: Icons.download_outlined,
                      loading: _busy,
                      expand: true,
                      onPressed: _export,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    AppButton(
                      label: context.tr('Copy backup JSON'),
                      icon: Icons.copy_all_outlined,
                      variant: AppButtonVariant.secondary,
                      expand: true,
                      onPressed: _busy ? null : _copy,
                    ),
                    if (_lastExport != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      AppInlineNotice(
                        message: context.tr(
                          'Last export: {name}',
                          args: {'name': _lastExport},
                        ),
                        icon: Icons.check_circle_outline_rounded,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSectionHeader(title: context.tr('Restore')),
              const SizedBox(height: AppSpacing.xs),
              AppPanel(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppInlineNotice(
                      message: context.tr(
                        'Importing a backup replaces the data currently on '
                        'this device.',
                      ),
                      icon: Icons.warning_amber_rounded,
                      color: palette.accent,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      context.tr(
                        'Choose a Panfolio JSON backup from this device or '
                        'your cloud storage.',
                      ),
                      style: context.texts.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: context.tr('Choose backup file'),
                      icon: Icons.upload_file_outlined,
                      variant: AppButtonVariant.secondary,
                      expand: true,
                      onPressed: _busy ? null : _import,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackupCountRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _BackupCountRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 17, color: palette.primary),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: Text(label, style: context.texts.bodyMedium)),
        ],
      ),
    );
  }
}
