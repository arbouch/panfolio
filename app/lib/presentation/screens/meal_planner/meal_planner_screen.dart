import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/entities/meal_plan.dart';
import '../../../domain/entities/recipe.dart';
import '../../../domain/services/meal_nutrition.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/ads/ad_banner_slot.dart';
import '../../widgets/recipe_card.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_feedback.dart';
import '../../widgets/ui/app_layout.dart';

class MealPlannerScreen extends ConsumerStatefulWidget {
  const MealPlannerScreen({super.key});

  @override
  ConsumerState<MealPlannerScreen> createState() => _MealPlannerScreenState();
}

class _MealPlannerScreenState extends ConsumerState<MealPlannerScreen> {
  late DateTime _weekStart;

  final MealNutritionCalculator _nutrition = MealNutritionCalculator();

  @override
  void initState() {
    super.initState();
    _weekStart = _startOfWeek(DateTime.now());
  }

  DateTime _startOfWeek(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  MealPlanEntry? _entryFor(
    List<MealPlanEntry> entries,
    DateTime date,
    MealType meal,
  ) {
    for (final entry in entries) {
      if (entry.mealType == meal && _sameDay(entry.date, date)) {
        return entry;
      }
    }
    return null;
  }

  void _shiftWeek(int weeks) {
    setState(() {
      _weekStart = _weekStart.add(Duration(days: 7 * weeks));
    });
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(mealPlanProvider);
    final recipes = ref.watch(recipeListProvider);
    final profile = ref.watch(healthProvider).profile;
    final recipeMap = {for (final recipe in recipes) recipe.id: recipe};
    final now = DateTime.now();
    final days = List.generate(
      7,
      (index) => _weekStart.add(Duration(days: index)),
    );
    final weekEnd = _weekStart.add(const Duration(days: 7));
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final formatter = DateFormat('MMM d', localeName);
    final weekdayFormatter = DateFormat('EEEE', localeName);
    final dayNumberFormatter = DateFormat('d', localeName);
    final isCurrentWeek = _sameDay(_weekStart, _startOfWeek(now));
    final plannedThisWeek = entries.where((entry) {
      return !entry.date.isBefore(_weekStart) &&
          entry.date.isBefore(weekEnd) &&
          recipeMap.containsKey(entry.recipeId);
    }).length;
    final totalSlots = 7 * MealType.values.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Meal planner')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: AppIconButton(
              icon: Icons.favorite_outline_rounded,
              tooltip: context.tr('Health & goals'),
              tonal: true,
              onPressed: () => context.push('/health'),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.xs,
                  AppSpacing.screen,
                  AppSpacing.md,
                ),
                child: AppPanel(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          AppIconButton(
                            icon: Icons.chevron_left_rounded,
                            tooltip: context.tr('Previous week'),
                            tonal: true,
                            onPressed: () => _shiftWeek(-1),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  isCurrentWeek
                                      ? context.tr('This week')
                                      : context.tr('Week plan'),
                                  style: context.texts.labelSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${formatter.format(_weekStart)} – '
                                  '${formatter.format(days.last)}',
                                  style: context.texts.titleSmall,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          AppIconButton(
                            icon: Icons.chevron_right_rounded,
                            tooltip: context.tr('Next week'),
                            tonal: true,
                            onPressed: () => _shiftWeek(1),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: AppProgressBar(
                              value: plannedThisWeek / totalSlots,
                              height: 6,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            '$plannedThisWeek/$totalSlots',
                            style: context.texts.labelMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              context.tr(
                                '{planned} of {total} meals planned',
                                args: {
                                  'planned': plannedThisWeek,
                                  'total': totalSlots,
                                },
                              ),
                              style: context.texts.bodySmall,
                            ),
                          ),
                          AppButton(
                            label: context.tr('Today'),
                            variant: AppButtonVariant.ghost,
                            small: true,
                            onPressed: () => setState(
                              () => _weekStart = _startOfWeek(DateTime.now()),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    0,
                    AppSpacing.screen,
                    AppSpacing.xxl,
                  ),
                  itemCount: days.length + 1,
                  itemBuilder: (context, index) {
                    if (index == days.length) {
                      return const Padding(
                        padding: EdgeInsets.only(top: AppSpacing.xs),
                        child: AdBannerSlot(placement: 'planner_footer'),
                      );
                    }
                    final day = days[index];
                    final isToday = _sameDay(day, now);
                    final dayTotal = _nutrition.forDay(day, entries, recipeMap);
                    final calorieTarget = profile?.calorieTarget.round();
                    final overTarget =
                        calorieTarget != null &&
                        dayTotal.calories > calorieTarget;
                    final macroText = context.tr(
                      'P {protein} g · C {carbs} g · F {fat} g',
                      args: {
                        'protein': dayTotal.proteinGrams.round(),
                        'carbs': dayTotal.carbsGrams.round(),
                        'fat': dayTotal.fatGrams.round(),
                      },
                    );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppPanel(
                        padding: EdgeInsets.zero,
                        border: Border.all(
                          color: isToday
                              ? context.palette.primary.withValues(alpha: 0.65)
                              : context.palette.border,
                          width: isToday ? 1.5 : 1,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md,
                                AppSpacing.md,
                                AppSpacing.md,
                                AppSpacing.sm,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: isToday
                                          ? context.palette.primary
                                          : context.palette.surfaceMuted,
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: Text(
                                      dayNumberFormatter.format(day),
                                      style: context.texts.titleLarge?.copyWith(
                                        color: isToday
                                            ? context.palette.onPrimary
                                            : context.palette.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          weekdayFormatter.format(day),
                                          style: context.texts.titleSmall,
                                        ),
                                        Text(
                                          formatter.format(day),
                                          style: context.texts.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isToday)
                                    AppStatusPill(
                                      label: context.tr('Today'),
                                      color: context.palette.primary,
                                    ),
                                ],
                              ),
                            ),
                            if (dayTotal.hasData)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.md,
                                  0,
                                  AppSpacing.md,
                                  AppSpacing.sm,
                                ),
                                child: Wrap(
                                  spacing: AppSpacing.sm,
                                  runSpacing: AppSpacing.xxs,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.local_fire_department_outlined,
                                          size: 16,
                                          color: overTarget
                                              ? context.palette.accent
                                              : context.palette.calories,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          calorieTarget == null
                                              ? context.tr(
                                                  '~{calories} kcal',
                                                  args: {
                                                    'calories': dayTotal
                                                        .calories
                                                        .round(),
                                                  },
                                                )
                                              : context.tr(
                                                  '{calories} / {target} kcal',
                                                  args: {
                                                    'calories': dayTotal
                                                        .calories
                                                        .round(),
                                                    'target': calorieTarget,
                                                  },
                                                ),
                                          style: context.texts.labelMedium
                                              ?.copyWith(
                                                color: overTarget
                                                    ? context.palette.accent
                                                    : context.palette.ink,
                                              ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      macroText,
                                      style: context.texts.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            if (dayTotal.hasData && calorieTarget != null)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.md,
                                  0,
                                  AppSpacing.md,
                                  AppSpacing.sm,
                                ),
                                child: AppProgressBar(
                                  value: calorieTarget == 0
                                      ? 0
                                      : dayTotal.calories / calorieTarget,
                                  color: overTarget
                                      ? context.palette.accent
                                      : context.palette.primary,
                                  height: 5,
                                ),
                              ),
                            Divider(
                              height: 1,
                              color: context.palette.border.withValues(
                                alpha: 0.7,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: AppSpacing.xxs,
                              ),
                              child: Column(
                                children: [
                                  for (
                                    var mealIndex = 0;
                                    mealIndex < MealType.values.length;
                                    mealIndex++
                                  ) ...[
                                    if (mealIndex > 0)
                                      Divider(
                                        height: 1,
                                        indent: 62,
                                        endIndent: AppSpacing.sm,
                                        color: context.palette.border
                                            .withValues(alpha: 0.6),
                                      ),
                                    _mealSlot(
                                      day: day,
                                      meal: MealType.values[mealIndex],
                                      entry: _entryFor(
                                        entries,
                                        day,
                                        MealType.values[mealIndex],
                                      ),
                                      recipeMap: recipeMap,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mealSlot({
    required DateTime day,
    required MealType meal,
    required MealPlanEntry? entry,
    required Map<String, Recipe> recipeMap,
  }) {
    final recipe = entry == null ? null : recipeMap[entry.recipeId];
    final nutrition = entry != null && recipe != null
        ? _nutrition.forEntry(recipe, entry)
        : null;
    final nutritionText = nutrition != null && nutrition.hasData
        ? context.tr(
            '~{calories} kcal · P {protein} g · C {carbs} g · F {fat} g',
            args: {
              'calories': nutrition.calories.round(),
              'protein': nutrition.proteinGrams.round(),
              'carbs': nutrition.carbsGrams.round(),
              'fat': nutrition.fatGrams.round(),
            },
          )
        : null;
    return _MealSlot(
      meal: meal,
      recipeTitle: recipe?.title,
      nutritionText: nutritionText,
      onTap: () async {
        if (recipe != null) {
          context.push('/recipe/${recipe.id}');
        } else {
          await _pickRecipe(day, meal);
        }
      },
      onRemove: entry == null
          ? null
          : () => ref.read(mealPlanProvider.notifier).deleteEntry(entry.id),
    );
  }

  Future<void> _pickRecipe(DateTime date, MealType meal) async {
    final recipes = ref.read(recipeListProvider);
    if (recipes.isEmpty) {
      final router = GoRouter.of(context);
      showAppSnackBar(
        context,
        context.tr('Add a recipe first.'),
        icon: Icons.info_outline,
        actionLabel: context.tr('Add'),
        onAction: () => router.push('/import'),
      );
      return;
    }
    final sorted = [...recipes]
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    final recipe = await showAppSheet<Recipe>(
      context,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.72,
        child: Column(
          children: [
            AppSheetHeader(
              title: context.tr(
                'Choose for {meal}',
                args: {'meal': context.tr(meal.label).toLowerCase()},
              ),
              subtitle: context.tr('Pick a recipe for this slot.'),
              icon: Icons.restaurant_menu_rounded,
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  0,
                  AppSpacing.screen,
                  AppSpacing.xl,
                ),
                itemCount: sorted.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.xs),
                itemBuilder: (context, index) {
                  final item = sorted[index];
                  return _RecipePickOption(
                    recipe: item,
                    onTap: () => Navigator.pop(context, item),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (recipe == null) return;

    final entries = ref.read(mealPlanProvider);
    final existing = _entryFor(entries, date, meal);
    if (existing != null) {
      await ref.read(mealPlanProvider.notifier).deleteEntry(existing.id);
    }
    await ref
        .read(mealPlanProvider.notifier)
        .saveEntry(
          MealPlanEntry(
            id: const Uuid().v4(),
            date: _dateOnly(date),
            mealType: meal,
            recipeId: recipe.id,
          ),
        );
  }
}

class _MealSlot extends StatelessWidget {
  final MealType meal;
  final String? recipeTitle;
  final String? nutritionText;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  const _MealSlot({
    required this.meal,
    required this.recipeTitle,
    required this.onTap,
    this.nutritionText,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final empty = recipeTitle == null;
    return Material(
      color: AppColors.transparent,
      borderRadius: BorderRadius.circular(AppRadii.input),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 10,
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: palette.tintFor(meal.name),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_mealIcon(meal), size: 20, color: palette.ink),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(meal.label).toUpperCase(),
                      style: context.texts.labelSmall?.copyWith(
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      recipeTitle ?? context.tr('Add a recipe'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.titleSmall?.copyWith(
                        color: empty ? palette.muted : palette.ink,
                      ),
                    ),
                    if (nutritionText != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        nutritionText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              if (onRemove != null)
                AppIconButton(
                  icon: Icons.close_rounded,
                  tooltip: context.tr('Remove'),
                  onPressed: onRemove,
                  size: 18,
                )
              else
                Icon(
                  Icons.add_circle_outline_rounded,
                  size: 22,
                  color: palette.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecipePickOption extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback onTap;

  const _RecipePickOption({required this.recipe, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final time =
        recipe.totalMinutes ?? recipe.cookMinutes ?? recipe.prepMinutes;
    final meta = [
      if (time != null) context.minutes(time),
      context.trc('ingredient', recipe.ingredients.length),
    ].join(' · ');
    return AppPanel(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 52,
              height: 52,
              child: RecipeImage(recipe: recipe),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recipe.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(meta, style: context.texts.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Icon(
            Icons.chevron_right_rounded,
            color: context.palette.muted,
            size: 20,
          ),
        ],
      ),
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
