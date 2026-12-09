import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_layout.dart';

class SyncScreen extends ConsumerWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final palette = context.palette;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Sync & devices'))),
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
                        Icons.cloud_sync_outlined,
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
                            context.tr('Local-first mode'),
                            style: context.texts.headlineSmall?.copyWith(
                              color: palette.onPrimarySoft,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            context.tr(
                              'Panfolio stores everything on this device. '
                              'This build does not include a cloud backend '
                              'yet, so the sync switch only saves your '
                              'preference. Your data is never uploaded.',
                            ),
                            style: context.texts.bodyMedium?.copyWith(
                              color: palette.onPrimarySoft.withValues(
                                alpha: 0.82,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppStatusPill(
                            label: context.tr('Not connected'),
                            icon: Icons.cloud_off_outlined,
                            color: palette.accent,
                            background: palette.surface,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSectionHeader(title: context.tr('Device sync')),
              const SizedBox(height: AppSpacing.xs),
              AppPanel(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: palette.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        Icons.sync_outlined,
                        size: 19,
                        color: palette.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('Sync across devices'),
                            style: context.texts.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            settings.syncEnabled
                                ? context.tr(
                                    'On. A backend connection is still required '
                                    'for data to move between devices.',
                                  )
                                : context.tr(
                                    'Off. Turn this on when a cloud backend is '
                                    'connected.',
                                  ),
                            style: context.texts.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Switch(
                      value: settings.syncEnabled,
                      onChanged: (value) => notifier.setSyncEnabled(value),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSectionHeader(title: context.tr('Move your data')),
              const SizedBox(height: AppSpacing.xs),
              AppPanel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _SyncActionRow(
                      icon: Icons.phone_iphone_rounded,
                      title: context.tr('iPhone and iPad'),
                      subtitle: context.tr(
                        'The app is cross-platform. Install the same build on '
                        'iOS or iPadOS, then restore a backup or use sync once '
                        'it is connected.',
                      ),
                    ),
                    Divider(height: 1, color: palette.border),
                    _SyncActionRow(
                      icon: Icons.backup_outlined,
                      title: context.tr('Move data manually today'),
                      subtitle: context.tr(
                        'Export a backup on this device and restore it on '
                        'another. This works on web, Android, iOS, and desktop.',
                      ),
                      onTap: () => context.push('/backup'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSectionHeader(title: context.tr('How data moves today')),
              const SizedBox(height: AppSpacing.xs),
              AppPanel(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SyncStep(
                      number: '1',
                      text: context.tr('Export a backup file on this device.'),
                    ),
                    _SyncStep(
                      number: '2',
                      text: context.tr('Save it wherever you keep your files.'),
                    ),
                    _SyncStep(
                      number: '3',
                      text: context.tr(
                        'Restore it on another device when you are ready.',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      context.tr(
                        'Panfolio does not upload your recipes. The sync '
                        'switch only records your preference for a future '
                        'backend.',
                      ),
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: context.tr('Open backup & restore'),
                icon: Icons.inventory_2_outlined,
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: () => context.push('/backup'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _SyncActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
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
              color: palette.surfaceMuted,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: palette.ink),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.texts.titleSmall),
                const SizedBox(height: 2),
                Text(subtitle, style: context.texts.bodySmall),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: AppSpacing.xs),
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

class _SyncStep extends StatelessWidget {
  final String number;
  final String text;

  const _SyncStep({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: context.texts.labelMedium?.copyWith(
                color: palette.onPrimarySoft,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(text, style: context.texts.bodyMedium),
            ),
          ),
        ],
      ),
    );
  }
}
