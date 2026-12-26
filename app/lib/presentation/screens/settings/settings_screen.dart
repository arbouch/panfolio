import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/ads/ad_service.dart';
import '../../../domain/entities/app_settings.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/ad_providers.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/ui/app_feedback.dart';
import '../../widgets/ui/app_layout.dart';
import '../../widgets/ui/brand_mark.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final recipeCount = ref.watch(recipeCountProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final palette = context.palette;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Settings'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.xs,
              AppSpacing.screen,
              AppSpacing.xxl,
            ),
            children: [
              _SettingsHero(),
              _SectionLabel(context.tr('Appearance')),
              _SettingsGroup(
                children: [
                  _SettingsRow(
                    icon: Icons.dark_mode_outlined,
                    title: context.tr('Theme'),
                    subtitle: context.tr(
                      'Match your system or choose a look for Panfolio.',
                    ),
                    trailing: Text(
                      context.tr(settings.themeMode.label),
                      style: context.texts.labelMedium?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                    onTap: () => _chooseTheme(context, ref, settings),
                  ),
                  _SettingsRow(
                    icon: Icons.translate_rounded,
                    title: context.tr('Language'),
                    subtitle: context.tr(
                      'Switch the interface language across the app.',
                    ),
                    trailing: Text(
                      _localeLabel(context, settings.localeCode),
                      style: context.texts.labelMedium?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                    onTap: () => _chooseLanguage(context, ref, settings),
                  ),
                  _SettingsRow(
                    icon: Icons.straighten_rounded,
                    title: context.tr('Measurement units'),
                    subtitle: context.tr(
                      'Used for ingredients, weight and nutrition.',
                    ),
                    trailing: Text(
                      context.tr(
                        settings.units == UnitSystem.metric
                            ? 'Metric'
                            : 'Imperial',
                      ),
                      style: context.texts.labelMedium?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                    onTap: () => _chooseUnits(context, ref, settings),
                  ),
                ],
              ),
              _SectionLabel(context.tr('Library')),
              _SettingsGroup(
                children: [
                  _SettingsRow(
                    icon: Icons.menu_book_outlined,
                    title: context.tr('Recipes'),
                    subtitle: context.tr(
                      '{count} saved on this device',
                      args: {'count': recipeCount},
                    ),
                  ),
                ],
              ),
              _SectionLabel(context.tr('Health')),
              _SettingsGroup(
                children: [
                  _SettingsRow(
                    icon: Icons.favorite_outline_rounded,
                    title: context.tr('Health & goals'),
                    subtitle: context.tr(
                      'Calorie target, macros, weight progress and water intake',
                    ),
                    onTap: () => context.push('/health'),
                  ),
                ],
              ),
              _SectionLabel(context.tr('Sync')),
              _SettingsGroup(
                children: [
                  _SettingsRow(
                    icon: Icons.cloud_sync_outlined,
                    title: context.tr('Sync & devices'),
                    subtitle: settings.syncEnabled
                        ? context.tr(
                            'On. Data still stays on this device until a '
                            'backend is connected.',
                          )
                        : context.tr('Local-first. Move data with backups.'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: settings.syncEnabled,
                          onChanged: (value) => notifier.setSyncEnabled(value),
                        ),
                      ],
                    ),
                    onTap: () => context.push('/sync'),
                  ),
                ],
              ),
              _SectionLabel(context.tr('Data')),
              _SettingsGroup(
                children: [
                  _SettingsRow(
                    icon: Icons.backup_outlined,
                    title: context.tr('Backup & restore'),
                    subtitle: context.tr(
                      'Export or import all your Panfolio data',
                    ),
                    onTap: () => context.push('/backup'),
                  ),
                  _SettingsRow(
                    icon: Icons.delete_forever_outlined,
                    title: context.tr('Clear all data'),
                    subtitle: context.tr(
                      'Remove recipes, cookbooks, grocery lists, meal plans and health data',
                    ),
                    accent: palette.accent,
                    onTap: () => _confirmClear(context, ref),
                  ),
                ],
              ),
              _SectionLabel(context.tr('Privacy')),
              _SettingsGroup(
                children: [
                  _SettingsRow(
                    icon: Icons.privacy_tip_outlined,
                    title: context.tr('Privacy choices'),
                    subtitle: context.tr(
                      'Manage ad personalization and tracking permissions',
                    ),
                    onTap: () => _openPrivacyChoices(context, ref),
                  ),
                  _SettingsRow(
                    icon: Icons.policy_outlined,
                    title: context.tr('Privacy policy'),
                    subtitle: context.tr('Read how Panfolio handles your data'),
                    onTap: () => _openPrivacyPolicy(context),
                  ),
                ],
              ),
              _SectionLabel(context.tr('About')),
              _SettingsGroup(
                children: [
                  _SettingsRow(
                    icon: Icons.info_outline_rounded,
                    title: context.tr('Panfolio'),
                    subtitle: context.tr(
                      'Version 1.0.0 · Offline-first recipe manager',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: Text(
                  context.tr('Made for home cooks').toUpperCase(),
                  style: context.texts.labelSmall?.copyWith(letterSpacing: 1.4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _localeLabel(BuildContext context, String code) {
    switch (code) {
      case 'en':
        return 'English';
      case 'fr':
        return 'Français';
      case 'ar':
        return 'العربية';
      default:
        return context.tr('System');
    }
  }

  Future<void> _chooseTheme(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final choice = await _choose<AppThemeMode>(
      context,
      title: context.tr('Theme'),
      icon: Icons.dark_mode_outlined,
      selected: settings.themeMode,
      choices: AppThemeMode.values
          .map((mode) => _Choice(mode, context.tr(mode.label)))
          .toList(),
    );
    if (choice == null) return;
    await ref.read(settingsProvider.notifier).setThemeMode(choice);
  }

  Future<void> _chooseLanguage(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final choice = await _choose<String>(
      context,
      title: context.tr('Language'),
      icon: Icons.translate_rounded,
      selected: settings.localeCode,
      choices: [
        _Choice('system', context.tr('System')),
        const _Choice('en', 'English'),
        const _Choice('fr', 'Français'),
        const _Choice('ar', 'العربية'),
      ],
    );
    if (choice == null) return;
    await ref.read(settingsProvider.notifier).setLocaleCode(choice);
  }

  Future<void> _chooseUnits(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final choice = await _choose<UnitSystem>(
      context,
      title: context.tr('Measurement units'),
      icon: Icons.straighten_rounded,
      selected: settings.units,
      choices: [
        _Choice(UnitSystem.metric, context.tr('Metric')),
        _Choice(UnitSystem.imperial, context.tr('Imperial')),
      ],
    );
    if (choice == null) return;
    await ref.read(settingsProvider.notifier).setUnits(choice);
  }

  Future<T?> _choose<T>(
    BuildContext context, {
    required String title,
    required IconData icon,
    required T selected,
    required List<_Choice<T>> choices,
  }) {
    return showAppSheet<T>(
      context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppSheetHeader(title: title, icon: icon),
            for (final choice in choices)
              _ChoiceRow(
                label: choice.label,
                selected: choice.value == selected,
                onTap: () => Navigator.pop(sheetContext, choice.value),
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  Future<void> _openPrivacyChoices(BuildContext context, WidgetRef ref) async {
    if (AdService.supported && await AdService.canShowPrivacyOptions()) {
      await AdService.showPrivacyOptions();
      if (!context.mounted) return;
      ref.read(adsReadyProvider.notifier).state = AdService.adsReady;
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        final status =
            await AppTrackingTransparency.trackingAuthorizationStatus;
        if (status == TrackingStatus.notDetermined) {
          await AdService.requestTrackingAuthorization();
          return;
        }
      } catch (_) {}
    }
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      context.tr('No privacy choices are required right now.'),
      icon: Icons.privacy_tip_outlined,
    );
  }

  Future<void> _openPrivacyPolicy(BuildContext context) async {
    const url = String.fromEnvironment(
      'PRIVACY_POLICY_URL',
      defaultValue: 'https://arbouch.github.io/panfolio-privacy/',
    );
    final uri = Uri.tryParse(url);
    if (uri == null || url.contains('[')) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(dialogContext.tr('Privacy policy')),
          content: Text(
            dialogContext.tr(
              'The privacy policy link is not configured yet. Recipes and '
              'health entries stay on this device. Ads use Google AdMob and '
              'never receive health data.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(dialogContext.tr('Close')),
            ),
          ],
        ),
      );
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _confirmClear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showAppConfirm(
      context,
      title: context.tr('Clear all data?'),
      message: context.tr(
        'All recipes, cookbooks, grocery lists, meal plans and health '
        'data will be deleted from this device. This cannot be undone.',
      ),
      confirmLabel: context.tr('Delete everything'),
      cancelLabel: context.tr('Cancel'),
      destructive: true,
      icon: Icons.delete_forever_outlined,
    );
    if (!confirmed) return;
    await ref.read(recipeListProvider.notifier).replaceAll([]);
    await ref.read(groceryListsProvider.notifier).replaceAll([]);
    await ref.read(mealPlanProvider.notifier).replaceAll([]);
    await ref.read(cookbooksProvider.notifier).replaceAll([]);
    await ref.read(healthProvider.notifier).clearAll();
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      context.tr('All data cleared.'),
      icon: Icons.check_circle_outline_rounded,
    );
  }
}

class _SettingsHero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final foreground = palette.onPrimarySoft;
    return AppPanel(
      color: palette.primarySoft,
      border: Border.all(color: palette.primary.withValues(alpha: 0.18)),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          const BrandMark(size: 54),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Panfolio',
                  style: context.texts.headlineSmall?.copyWith(
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  context.tr(
                    'Your kitchen, your data. Everything stays on this device.',
                  ),
                  style: context.texts.bodySmall?.copyWith(
                    color: foreground.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                AppStatusPill(
                  label: context.tr('Local-first'),
                  icon: Icons.shield_outlined,
                  color: palette.primary,
                  background: palette.surface,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String title;

  const _SectionLabel(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxs,
        AppSpacing.lg,
        AppSpacing.xxs,
        AppSpacing.xs,
      ),
      child: Text(title.toUpperCase(), style: context.texts.labelSmall),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: AppPanel(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var index = 0; index < children.length; index++) ...[
              if (index > 0)
                Divider(
                  height: 1,
                  indent: 64,
                  endIndent: AppSpacing.md,
                  color: palette.border,
                ),
              children[index],
            ],
          ],
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Color? accent;
  final VoidCallback? onTap;

  const _SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.accent,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final tone = accent ?? palette.primary;
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: tone),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.texts.titleSmall?.copyWith(
                    color: accent ?? palette.ink,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: context.texts.bodySmall),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.xs),
            trailing!,
          ],
          if (onTap != null) ...[
            const SizedBox(width: AppSpacing.xxs),
            Icon(Icons.chevron_right_rounded, size: 20, color: palette.muted),
          ],
        ],
      ),
    );
    return Material(
      color: AppColors.transparent,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

class _Choice<T> {
  final T value;
  final String label;

  const _Choice(this.value, this.label);
}

class _ChoiceRow extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screen,
            vertical: 14,
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 21,
                color: selected ? palette.primary : palette.borderStrong,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: selected
                      ? context.texts.titleSmall?.copyWith(
                          color: palette.primary,
                        )
                      : context.texts.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
