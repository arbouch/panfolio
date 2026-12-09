import 'package:flutter/material.dart';

import '../../domain/services/recipe_parser.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_tokens.dart';
import 'ui/app_buttons.dart';
import 'ui/app_layout.dart';

class ParsedRecipePreview extends StatelessWidget {
  final ParsedRecipe parsed;
  final bool saving;
  final VoidCallback? onSave;
  final VoidCallback? onSaveAndEdit;

  const ParsedRecipePreview({
    super.key,
    required this.parsed,
    this.saving = false,
    this.onSave,
    this.onSaveAndEdit,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final total =
        parsed.totalMinutes ??
        ((parsed.prepMinutes ?? 0) + (parsed.cookMinutes ?? 0) > 0
            ? (parsed.prepMinutes ?? 0) + (parsed.cookMinutes ?? 0)
            : null);
    return AppPanel(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: palette.primarySoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.check_circle_outline,
                  color: palette.onPrimarySoft,
                  size: 21,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Imported recipe').toUpperCase(),
                      style: context.texts.labelSmall,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      parsed.title?.isNotEmpty == true
                          ? parsed.title!
                          : context.tr('Imported recipe'),
                      style: context.texts.titleLarge,
                    ),
                  ],
                ),
              ),
              AppStatusPill(
                label: context.tr('DRAFT'),
                icon: Icons.auto_awesome,
              ),
            ],
          ),
          if (parsed.description != null &&
              parsed.description!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              parsed.description!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: context.texts.bodyMedium,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              _MetaChip(
                icon: Icons.list_alt,
                text: context.trc('ingredient', parsed.ingredients.length),
              ),
              _MetaChip(
                icon: Icons.format_list_numbered,
                text: context.trc('step', parsed.instructions.length),
              ),
              if (total != null)
                _MetaChip(icon: Icons.schedule, text: context.minutes(total)),
              if (parsed.servings != null)
                _MetaChip(
                  icon: Icons.people_outline,
                  text: context.trc('serving', parsed.servings!),
                ),
            ],
          ),
          if (parsed.ingredients.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              context.tr('Ingredients preview'),
              style: context.texts.titleSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: palette.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadii.input),
              ),
              child: Column(
                children: [
                  for (final ingredient in parsed.ingredients.take(5))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: palette.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              ingredient,
                              style: context.texts.bodySmall?.copyWith(
                                color: palette.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (parsed.ingredients.length > 5)
                    Padding(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.xs,
                        left: 13,
                      ),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          context.tr(
                            '+ {count} more',
                            args: {'count': parsed.ingredients.length - 5},
                          ),
                          style: context.texts.bodySmall,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          LayoutBuilder(
            builder: (context, constraints) {
              final stack = constraints.maxWidth < 560;
              final save = AppButton(
                label: context.tr('Save recipe'),
                icon: Icons.bookmark_add_outlined,
                loading: saving,
                expand: stack,
                onPressed: onSave,
              );
              if (onSaveAndEdit == null) return save;
              final saveAndEdit = AppButton(
                label: context.tr('Save & edit'),
                icon: Icons.edit_outlined,
                variant: AppButtonVariant.secondary,
                expand: stack,
                onPressed: saving ? null : onSaveAndEdit,
              );
              if (stack) {
                return Column(
                  children: [
                    save,
                    const SizedBox(height: AppSpacing.xs),
                    saveAndEdit,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: save),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(child: saveAndEdit),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: palette.muted),
          const SizedBox(width: 4),
          Text(text, style: context.texts.bodySmall),
        ],
      ),
    );
  }
}
