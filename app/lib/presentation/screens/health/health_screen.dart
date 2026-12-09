import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../domain/entities/app_settings.dart';
import '../../../domain/entities/health.dart';
import '../../../domain/entities/meal_plan.dart';
import '../../../domain/entities/recipe.dart';
import '../../../domain/services/meal_nutrition.dart';
import '../../../domain/services/nutrition_calculator.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_chips.dart';
import '../../widgets/ui/app_feedback.dart';
import '../../widgets/ui/app_layout.dart';

class HealthScreen extends ConsumerWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(healthProvider);
    final settings = ref.watch(settingsProvider);
    final recipes = ref.watch(recipeListProvider);
    final entries = ref.watch(mealPlanProvider);
    final imperial = settings.units == UnitSystem.imperial;
    final weightFactor = imperial ? 2.20462 : 1.0;
    final weightUnit = context.tr(imperial ? 'lb' : 'kg');
    final now = DateTime.now();
    final recipeMap = {for (final recipe in recipes) recipe.id: recipe};
    final todayEntries = entries.where((entry) {
      return isSameDay(entry.date, now);
    }).toList()..sort((a, b) => a.mealType.index.compareTo(b.mealType.index));
    final todayNutrition = MealNutritionCalculator().forDay(
      now,
      entries,
      recipeMap,
    );
    final profile = health.profile;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Health & goals')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: AppIconButton(
              icon: Icons.tune_rounded,
              tooltip: context.tr(profile == null ? 'Set goal' : 'Edit goal'),
              tonal: true,
              onPressed: () => context.push('/health/goal'),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.xs,
              AppSpacing.screen,
              AppSpacing.xxl,
            ),
            children: [
              if (profile == null)
                _SetupGoalCard(onTap: () => context.push('/health/goal'))
              else
                _GoalSummaryCard(
                  profile: profile,
                  health: health,
                  weightFactor: weightFactor,
                  weightUnit: weightUnit,
                  onEdit: () => context.push('/health/goal'),
                ),
              const SizedBox(height: AppSpacing.sm),
              _TodayCard(
                nutrition: todayNutrition,
                profile: profile,
                entries: todayEntries,
                recipes: recipeMap,
                onOpenPlanner: () => context.go('/meal-planner'),
              ),
              const SizedBox(height: AppSpacing.sm),
              _WaterCard(
                health: health,
                onAdd: (milliliters) {
                  ref
                      .read(healthProvider.notifier)
                      .addWater(DateTime.now(), milliliters);
                },
                onUndo: () {
                  final total = health.waterFor(DateTime.now());
                  ref
                      .read(healthProvider.notifier)
                      .setWater(DateTime.now(), math.max(0, total - 250));
                },
                onReset: () {
                  ref.read(healthProvider.notifier).setWater(DateTime.now(), 0);
                },
                onEditGoal: () =>
                    _editWaterGoal(context, ref, health.waterGoalMl),
              ),
              const SizedBox(height: AppSpacing.sm),
              _WeightCard(
                health: health,
                profile: profile,
                weightFactor: weightFactor,
                weightUnit: weightUnit,
                onAdd: () =>
                    _addWeight(context, ref, health.currentWeightKg, imperial),
                onDelete: (id) =>
                    ref.read(healthProvider.notifier).deleteWeight(id),
                onSetGoal: () => context.push('/health/goal'),
              ),
              const SizedBox(height: AppSpacing.md),
              AppInlineNotice(
                message: context.tr(
                  'Nutrition values are estimates based on the ingredients in '
                  'each recipe. They are not a substitute for medical or '
                  'dietary advice.',
                ),
                icon: Icons.info_outline_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editWaterGoal(
    BuildContext context,
    WidgetRef ref,
    int current,
  ) async {
    final value = await showDialog<int>(
      context: context,
      builder: (context) => _WaterGoalDialog(initialValue: current),
    );
    if (value == null) return;
    await ref.read(healthProvider.notifier).setWaterGoal(value);
  }

  Future<void> _addWeight(
    BuildContext context,
    WidgetRef ref,
    double? currentKg,
    bool imperial,
  ) async {
    final value = await showDialog<double>(
      context: context,
      builder: (context) =>
          _WeightDialog(initialKg: currentKg ?? 70, imperial: imperial),
    );
    if (value == null) return;
    await ref.read(healthProvider.notifier).addWeight(value);
  }
}

class _SetupGoalCard extends StatelessWidget {
  final VoidCallback onTap;

  const _SetupGoalCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final foreground = palette.onPrimarySoft;
    return AppPanel(
      color: palette.primarySoft,
      border: Border.all(color: palette.primary.withValues(alpha: 0.18)),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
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
              Icons.flag_outlined,
              color: palette.onPrimary,
              size: 23,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            context.tr('Set a nutrition goal'),
            style: context.texts.titleLarge?.copyWith(color: foreground),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(
              'Calculate a daily calorie target for weight loss, maintenance '
              'or gain, and see how your planned meals stack up.',
            ),
            style: context.texts.bodyMedium?.copyWith(
              color: foreground.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: context.tr('Calculate my target'),
            icon: Icons.calculate_outlined,
            onPressed: onTap,
          ),
        ],
      ),
    );
  }
}

class _GoalSummaryCard extends StatelessWidget {
  final HealthProfile profile;
  final HealthData health;
  final double weightFactor;
  final String weightUnit;
  final VoidCallback onEdit;

  const _GoalSummaryCard({
    required this.profile,
    required this.health,
    required this.weightFactor,
    required this.weightUnit,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final foreground = palette.onPrimarySoft;
    final current = health.currentWeightKg ?? profile.weightKg;
    final target = profile.targetWeightKg;
    final remaining = (current - target).abs();
    final start = health.startingWeightKg;
    final progress = (start != null && (target - start).abs() > 0.01)
        ? ((current - start) / (target - start)).clamp(0.0, 1.0)
        : null;
    return AppPanel(
      color: palette.primarySoft,
      border: Border.all(color: palette.primary.withValues(alpha: 0.18)),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.flag_outlined, size: 20, color: foreground),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        context.tr(profile.goal.label),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.titleLarge?.copyWith(
                          color: foreground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              AppButton(
                label: context.tr('Edit'),
                variant: AppButtonVariant.ghost,
                small: true,
                onPressed: onEdit,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${profile.calorieTarget.round()}',
                  style: context.texts.headlineLarge?.copyWith(
                    color: foreground,
                  ),
                ),
                TextSpan(
                  text: ' ${context.tr('kcal per day')}',
                  style: context.texts.bodyMedium?.copyWith(
                    color: foreground.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
          Text(
            context.tr(
              'Maintenance: {maintenance} kcal',
              args: {'maintenance': profile.maintenanceCalories.round()},
            ),
            style: context.texts.bodySmall?.copyWith(
              color: foreground.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              _MetricChip(
                label: context.tr(
                  '{nutrient} {value} g',
                  args: {
                    'nutrient': context.tr('Protein'),
                    'value': profile.proteinTargetGrams.round(),
                  },
                ),
                color: palette.protein,
              ),
              _MetricChip(
                label: context.tr(
                  '{nutrient} {value} g',
                  args: {
                    'nutrient': context.tr('Carbs'),
                    'value': profile.carbsTargetGrams.round(),
                  },
                ),
                color: palette.carbs,
              ),
              _MetricChip(
                label: context.tr(
                  '{nutrient} {value} g',
                  args: {
                    'nutrient': context.tr('Fat'),
                    'value': profile.fatTargetGrams.round(),
                  },
                ),
                color: palette.fat,
              ),
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppProgressBar(
                    value: progress,
                    color: palette.primary,
                    height: 6,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  context.tr(
                    '{remaining} {unit} to go',
                    args: {
                      'remaining': (remaining * weightFactor).toStringAsFixed(
                        1,
                      ),
                      'unit': weightUnit,
                    },
                  ),
                  style: context.texts.labelMedium?.copyWith(color: foreground),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  final NutritionEstimate nutrition;
  final HealthProfile? profile;
  final List<MealPlanEntry> entries;
  final Map<String, Recipe> recipes;
  final VoidCallback onOpenPlanner;

  const _TodayCard({
    required this.nutrition,
    required this.profile,
    required this.entries,
    required this.recipes,
    required this.onOpenPlanner,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final target = profile?.calorieTarget ?? 0;
    final progress = target <= 0
        ? 0.0
        : (nutrition.calories / target).clamp(0.0, 1.0);
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.restaurant_outlined,
                  size: 19,
                  color: palette.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  context.tr("Today's planned meals"),
                  style: context.texts.titleLarge,
                ),
              ),
              AppButton(
                label: context.tr('Plan'),
                variant: AppButtonVariant.ghost,
                small: true,
                onPressed: onOpenPlanner,
              ),
            ],
          ),
          if (entries.isEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              context.tr(
                'Nothing planned yet. Add recipes in the meal planner to see '
                'your daily nutrition.',
              ),
              style: context.texts.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: context.tr('Open meal planner'),
              icon: Icons.calendar_month_outlined,
              variant: AppButtonVariant.secondary,
              small: true,
              onPressed: onOpenPlanner,
            ),
          ] else ...[
            const SizedBox(height: AppSpacing.xs),
            for (var index = 0; index < entries.length; index++) ...[
              if (index > 0)
                Divider(
                  height: 1,
                  color: palette.border.withValues(alpha: 0.6),
                ),
              _MealEntryRow(
                entry: entries[index],
                recipe: recipes[entries[index].recipeId],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Divider(height: 1, color: palette.border),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                AppRing(
                  value: progress,
                  size: 88,
                  strokeWidth: 8,
                  color: palette.calories,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${nutrition.calories.round()}',
                        style: context.texts.titleLarge,
                      ),
                      Text(context.tr('kcal'), style: context.texts.labelSmall),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        target <= 0
                            ? context.tr('Estimated from your planned meals')
                            : context.tr(
                                '{value} of {target} kcal',
                                args: {
                                  'value': nutrition.calories.round(),
                                  'target': target.round(),
                                },
                              ),
                        style: context.texts.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _NutritionLine(
                        label: context.tr('Protein'),
                        value: nutrition.proteinGrams,
                        target: profile?.proteinTargetGrams ?? 0,
                        unit: context.tr('g'),
                        color: palette.protein,
                      ),
                      _NutritionLine(
                        label: context.tr('Carbs'),
                        value: nutrition.carbsGrams,
                        target: profile?.carbsTargetGrams ?? 0,
                        unit: context.tr('g'),
                        color: palette.carbs,
                      ),
                      _NutritionLine(
                        label: context.tr('Fat'),
                        value: nutrition.fatGrams,
                        target: profile?.fatTargetGrams ?? 0,
                        unit: context.tr('g'),
                        color: palette.fat,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MealEntryRow extends StatelessWidget {
  final MealPlanEntry entry;
  final Recipe? recipe;

  const _MealEntryRow({required this.entry, required this.recipe});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(_mealIcon(entry.mealType), size: 18, color: palette.primary),
          const SizedBox(width: AppSpacing.xs),
          SizedBox(
            width: 76,
            child: Text(
              context.tr(entry.mealType.label),
              style: context.texts.labelSmall,
            ),
          ),
          Expanded(
            child: Text(
              recipe?.title ?? context.tr('Recipe removed'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.texts.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _NutritionLine extends StatelessWidget {
  final String label;
  final double value;
  final double target;
  final String unit;
  final Color color;

  const _NutritionLine({
    required this.label,
    required this.value,
    required this.target,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final progress = target <= 0 ? 0.0 : (value / target).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: context.texts.labelMedium)),
              Text(
                target > 0
                    ? context.tr(
                        '{value} / {target} {unit}',
                        args: {
                          'value': value.round(),
                          'target': target.round(),
                          'unit': unit,
                        },
                      )
                    : context.tr(
                        '{value} {unit}',
                        args: {'value': value.round(), 'unit': unit},
                      ),
                style: context.texts.labelSmall,
              ),
            ],
          ),
          if (target > 0) ...[
            const SizedBox(height: 3),
            AppProgressBar(value: progress, color: color, height: 4),
          ],
        ],
      ),
    );
  }
}

class _WaterCard extends StatelessWidget {
  final HealthData health;
  final ValueChanged<int> onAdd;
  final VoidCallback onUndo;
  final VoidCallback onReset;
  final VoidCallback onEditGoal;

  const _WaterCard({
    required this.health,
    required this.onAdd,
    required this.onUndo,
    required this.onReset,
    required this.onEditGoal,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.now();
    final total = health.waterFor(now);
    final goal = health.waterGoalMl;
    final progress = goal <= 0 ? 0.0 : (total / goal).clamp(0.0, 1.0);
    final days = List.generate(
      7,
      (index) => now.subtract(Duration(days: 6 - index)),
    );
    final maxValue = math.max(
      goal,
      days.map(health.waterFor).fold<int>(0, math.max),
    );
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: palette.water.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.water_drop_outlined,
                  size: 19,
                  color: palette.water,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  context.tr('Water intake'),
                  style: context.texts.titleLarge,
                ),
              ),
              AppIconButton(
                icon: Icons.tune_rounded,
                tooltip: context.tr('Water goal'),
                tonal: true,
                onPressed: onEditGoal,
                size: 18,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  context.tr(
                    '{total} / {goal} ml today',
                    args: {'total': total, 'goal': goal},
                  ),
                  style: context.texts.headlineSmall,
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: context.texts.labelLarge?.copyWith(color: palette.water),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          AppProgressBar(value: progress, color: palette.water, height: 8),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              AppButton(
                label: context.tr('250 ml'),
                icon: Icons.add_rounded,
                variant: AppButtonVariant.secondary,
                small: true,
                onPressed: () => onAdd(250),
              ),
              AppButton(
                label: context.tr('500 ml'),
                icon: Icons.add_rounded,
                variant: AppButtonVariant.secondary,
                small: true,
                onPressed: () => onAdd(500),
              ),
              AppButton(
                label: context.tr('Undo'),
                variant: AppButtonVariant.ghost,
                small: true,
                onPressed: onUndo,
              ),
              AppButton(
                label: context.tr('Reset'),
                variant: AppButtonVariant.ghost,
                small: true,
                onPressed: onReset,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 56,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: days.map((day) {
                final value = health.waterFor(day);
                final ratio = maxValue == 0 ? 0.0 : value / maxValue;
                final isToday = isSameDay(day, now);
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          height: math.max(4.0, 38 * ratio),
                          decoration: BoxDecoration(
                            color: palette.water.withValues(
                              alpha: isToday ? 1 : 0.25,
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('EEEEE', localeName).format(day),
                          style: context.texts.labelSmall?.copyWith(
                            color: isToday ? palette.ink : palette.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightCard extends StatelessWidget {
  final HealthData health;
  final HealthProfile? profile;
  final double weightFactor;
  final String weightUnit;
  final VoidCallback onAdd;
  final ValueChanged<String> onDelete;
  final VoidCallback onSetGoal;

  const _WeightCard({
    required this.health,
    required this.profile,
    required this.weightFactor,
    required this.weightUnit,
    required this.onAdd,
    required this.onDelete,
    required this.onSetGoal,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final entries = [...health.weightEntries]
      ..sort((a, b) => b.date.compareTo(a.date));
    final current = health.currentWeightKg;
    final start = health.startingWeightKg;
    final target = profile?.targetWeightKg;
    final progress =
        (start != null &&
            current != null &&
            target != null &&
            (target - start).abs() > 0.01)
        ? ((current - start) / (target - start)).clamp(0.0, 1.0)
        : 0.0;
    return AppPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.monitor_weight_outlined,
                  size: 19,
                  color: palette.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  context.tr('Weight progress'),
                  style: context.texts.titleLarge,
                ),
              ),
              if (profile == null)
                AppButton(
                  label: context.tr('Set goal'),
                  variant: AppButtonVariant.ghost,
                  small: true,
                  onPressed: onSetGoal,
                ),
              const SizedBox(width: AppSpacing.xxs),
              AppIconButton(
                icon: Icons.add_rounded,
                tooltip: context.tr('Log weight'),
                tonal: true,
                onPressed: onAdd,
              ),
            ],
          ),
          if (current == null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                context.tr('Log your weight to start tracking progress.'),
                style: context.texts.bodyMedium,
              ),
            )
          else ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${(current * weightFactor).toStringAsFixed(1)} $weightUnit',
              style: context.texts.headlineLarge,
            ),
            if (start != null && target != null) ...[
              const SizedBox(height: 2),
              Text(
                context.tr(
                  'Start {start} – Goal {target} {unit}',
                  args: {
                    'start': (start * weightFactor).toStringAsFixed(1),
                    'target': (target * weightFactor).toStringAsFixed(1),
                    'unit': weightUnit,
                  },
                ),
                style: context.texts.bodySmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              AppProgressBar(
                value: progress,
                color: palette.primary,
                height: 7,
              ),
            ],
          ],
          if (entries.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Divider(height: 1, color: palette.border),
            for (
              var index = 0;
              index < math.min(entries.length, 5);
              index++
            ) ...[
              if (index > 0)
                Divider(
                  height: 1,
                  color: palette.border.withValues(alpha: 0.5),
                ),
              _WeightEntryRow(
                entry: entries[index],
                weightFactor: weightFactor,
                weightUnit: weightUnit,
                localeName: localeName,
                onDelete: () => onDelete(entries[index].id),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _WeightEntryRow extends StatelessWidget {
  final WeightEntry entry;
  final double weightFactor;
  final String weightUnit;
  final String localeName;
  final VoidCallback onDelete;

  const _WeightEntryRow({
    required this.entry,
    required this.weightFactor,
    required this.weightUnit,
    required this.localeName,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${(entry.weightKg * weightFactor).toStringAsFixed(1)} '
                  '$weightUnit',
                  style: context.texts.titleSmall,
                ),
                Text(
                  DateFormat('MMM d, yyyy', localeName).format(entry.date),
                  style: context.texts.bodySmall,
                ),
              ],
            ),
          ),
          AppIconButton(
            icon: Icons.close_rounded,
            tooltip: context.tr('Delete entry'),
            size: 18,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final Color color;

  const _MetricChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: context.texts.labelSmall?.copyWith(
              color: palette.ink,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _WaterGoalDialog extends StatefulWidget {
  final int initialValue;

  const _WaterGoalDialog({required this.initialValue});

  @override
  State<_WaterGoalDialog> createState() => _WaterGoalDialogState();
}

class _WaterGoalDialogState extends State<_WaterGoalDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue.toString(),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = int.tryParse(_controller.text.trim());
    Navigator.pop(
      context,
      (value ?? widget.initialValue).clamp(500, 6000).toInt(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: context.tr('Daily water goal'),
      icon: Icons.water_drop_outlined,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: context.tr('Millilitres')),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [1500, 2000, 2500, 3000]
                .map(
                  (value) => AppChip(
                    label: '$value',
                    selected: _controller.text.trim() == value.toString(),
                    onTap: () =>
                        setState(() => _controller.text = value.toString()),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      actions: [
        AppButton(
          label: context.tr('Cancel'),
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () => Navigator.pop(context),
        ),
        AppButton(label: context.tr('Save'), expand: true, onPressed: _save),
      ],
    );
  }
}

class _WeightDialog extends StatefulWidget {
  final double initialKg;
  final bool imperial;

  const _WeightDialog({required this.initialKg, required this.imperial});

  @override
  State<_WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<_WeightDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: (widget.imperial ? widget.initialKg * 2.20462 : widget.initialKg)
        .toStringAsFixed(1),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = double.tryParse(_controller.text.trim().replaceAll(',', '.'));
    if (value == null || value <= 0) return;
    final kg = widget.imperial ? value / 2.20462 : value;
    Navigator.pop(context, kg);
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: context.tr('Log weight'),
      icon: Icons.monitor_weight_outlined,
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: context.tr(
            widget.imperial ? 'Weight (lb)' : 'Weight (kg)',
          ),
        ),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        AppButton(
          label: context.tr('Cancel'),
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () => Navigator.pop(context),
        ),
        AppButton(label: context.tr('Save'), expand: true, onPressed: _save),
      ],
    );
  }
}

IconData _mealIcon(MealType meal) {
  switch (meal) {
    case MealType.breakfast:
      return Icons.wb_sunny_outlined;
    case MealType.lunch:
      return Icons.lunch_dining_outlined;
    case MealType.dinner:
      return Icons.dinner_dining_outlined;
    case MealType.snack:
      return Icons.cookie_outlined;
  }
}
