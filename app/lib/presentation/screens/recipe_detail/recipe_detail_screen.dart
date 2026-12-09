import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/aisle_catalog.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/unit_display.dart';
import '../../../data/services/share_service.dart';
import '../../../domain/entities/app_settings.dart';
import '../../../domain/entities/grocery.dart';
import '../../../domain/entities/meal_plan.dart';
import '../../../domain/entities/recipe.dart';
import '../../../domain/services/nutrition_calculator.dart';
import '../../../domain/services/timer_detector.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/ads/ad_banner_slot.dart';
import '../../widgets/cookbook_editor_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/recipe_card.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_chips.dart';
import '../../widgets/ui/app_feedback.dart';
import '../../widgets/ui/app_layout.dart';

class RecipeDetailScreen extends ConsumerStatefulWidget {
  final String recipeId;

  const RecipeDetailScreen({super.key, required this.recipeId});

  @override
  ConsumerState<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends ConsumerState<RecipeDetailScreen> {
  final ShareService _shareService = ShareService();
  final Set<int> _checked = {};
  int? _servingsOverride;
  int _tabIndex = 0;

  Recipe? _recipe(WidgetRef ref) =>
      ref.watch(recipeByIdProvider(widget.recipeId));

  @override
  Widget build(BuildContext context) {
    final recipe = _recipe(ref);
    if (recipe == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.search_off,
          title: context.tr('Recipe not found'),
          message: context.tr('It may have been deleted.'),
        ),
      );
    }

    final palette = context.palette;
    final unitSystem = ref.watch(settingsProvider).units;
    final servings = _servingsOverride ?? recipe.servings;
    final factor = (servings != null && (recipe.servings ?? 0) > 0)
        ? servings / recipe.servings!
        : 1.0;
    final time = context.minutes(
      recipe.totalMinutes ?? recipe.cookMinutes ?? recipe.prepMinutes,
    );
    final screenWidth = MediaQuery.sizeOf(context).width;
    final side = screenWidth > 900
        ? (screenWidth - 820) / 2
        : AppSpacing.screen;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: Text(
          recipe.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.texts.titleSmall,
        ),
        actions: [
          AppIconButton(
            tooltip: recipe.isFavorite
                ? context.tr('Remove from favorites')
                : context.tr('Add to favorites'),
            icon: recipe.isFavorite ? Icons.favorite : Icons.favorite_border,
            foreground: recipe.isFavorite ? palette.accent : null,
            onPressed: () =>
                ref.read(recipeListProvider.notifier).toggleFavorite(recipe.id),
          ),
          PopupMenuButton<String>(
            tooltip: context.tr('More'),
            icon: Icon(Icons.more_horiz, color: palette.ink),
            onSelected: (value) async {
              switch (value) {
                case 'edit':
                  context.push('/recipe/${recipe.id}/edit');
                case 'cooked':
                  await ref
                      .read(recipeListProvider.notifier)
                      .markCooked(recipe.id);
                  if (!context.mounted) return;
                  showAppSnackBar(
                    context,
                    context.tr('Marked as cooked'),
                    icon: Icons.check_circle_outline,
                  );
                case 'cookbook':
                  await _addToCookbook(recipe);
                case 'share':
                  await _shareRecipe(recipe);
                case 'delete':
                  await _confirmDelete(recipe);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'edit',
                child: _MenuItem(
                  icon: Icons.edit_outlined,
                  label: context.tr('Edit recipe'),
                ),
              ),
              PopupMenuItem(
                value: 'cooked',
                child: _MenuItem(
                  icon: Icons.restaurant_outlined,
                  label: context.tr('Mark as cooked'),
                ),
              ),
              PopupMenuItem(
                value: 'cookbook',
                child: _MenuItem(
                  icon: Icons.collections_bookmark_outlined,
                  label: context.tr('Add to cookbook'),
                ),
              ),
              PopupMenuItem(
                value: 'share',
                child: _MenuItem(
                  icon: Icons.ios_share,
                  label: context.tr('Share'),
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: _MenuItem(
                  icon: Icons.delete_outline,
                  label: context.tr('Delete'),
                  color: palette.accent,
                ),
              ),
            ],
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(side, AppSpacing.xs, side, 0),
              child: _Hero(recipe: recipe, time: time, servings: servings),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(side, AppSpacing.md, side, 0),
              child: _HeroStats(
                time: time,
                servings: servings,
                calories: recipe.calories,
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabsHeader(
              background: palette.background,
              border: palette.border,
              side: side,
              child: AppTabs(
                labels: [
                  context.tr('Overview'),
                  context.tr('Ingredients'),
                  context.tr('Methods'),
                  context.tr('Notes'),
                ],
                selectedIndex: _tabIndex,
                onChanged: (index) => setState(() => _tabIndex = index),
              ),
            ),
          ),
          ..._tabSlivers(
            recipe: recipe,
            unitSystem: unitSystem,
            servings: servings,
            factor: factor,
            side: side,
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, AppSpacing.md, side, 0),
            sliver: const SliverToBoxAdapter(
              child: AdBannerSlot(placement: 'recipe_detail_footer'),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
        ],
      ),
      bottomNavigationBar: AppBottomBar(
        child: Row(
          children: [
            AppIconButton(
              tooltip: context.tr('Add to grocery list'),
              icon: Icons.shopping_basket_outlined,
              tonal: true,
              onPressed: () => _addToGroceries(recipe),
            ),
            const SizedBox(width: AppSpacing.xs),
            AppIconButton(
              tooltip: context.tr('Meal plan'),
              icon: Icons.calendar_month_outlined,
              tonal: true,
              onPressed: () => _addToMealPlan(recipe),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppButton(
                label: context.tr('Start cooking'),
                icon: Icons.play_arrow,
                onPressed: () => context.push('/recipe/${recipe.id}/cook'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _tabSlivers({
    required Recipe recipe,
    required UnitSystem unitSystem,
    required int? servings,
    required double factor,
    required double side,
  }) {
    switch (_tabIndex) {
      case 0:
        return [_overview(recipe, servings, side)];
      case 1:
        return _ingredients(recipe, unitSystem, servings, factor, side);
      case 2:
        return _methods(recipe, side);
      default:
        return _notes(recipe, side);
    }
  }

  Widget _overview(Recipe recipe, int? servings, double side) {
    final palette = context.palette;
    return SliverPadding(
      padding: EdgeInsets.fromLTRB(side, AppSpacing.lg, side, 0),
      sliver: SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (recipe.description != null &&
                recipe.description!.trim().isNotEmpty) ...[
              Text(recipe.description!, style: context.texts.bodyLarge),
              const SizedBox(height: AppSpacing.md),
            ],
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                if (recipe.prepMinutes != null)
                  AppChip(
                    icon: Icons.kitchen_outlined,
                    label: context.tr(
                      'Prep {time}',
                      args: {'time': context.minutes(recipe.prepMinutes)},
                    ),
                  ),
                if (recipe.cookMinutes != null)
                  AppChip(
                    icon: Icons.local_fire_department_outlined,
                    label: context.tr(
                      'Cook {time}',
                      args: {'time': context.minutes(recipe.cookMinutes)},
                    ),
                  ),
                if (recipe.author != null && recipe.author!.isNotEmpty)
                  AppChip(icon: Icons.person_outline, label: recipe.author!),
                if (recipe.cookedCount > 0)
                  AppChip(
                    icon: Icons.restaurant_outlined,
                    label: context.trc('timeCooked', recipe.cookedCount),
                  ),
              ],
            ),
            if (recipe.sourceUrl != null && recipe.sourceUrl!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => _openSource(recipe.sourceUrl!),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: Text(context.tr('View original recipe')),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            _nutritionPanel(recipe),
            if (recipe.categories.isNotEmpty || recipe.tags.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                context.tr('Tags').toUpperCase(),
                style: context.texts.labelSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  ...recipe.categories.map(
                    (category) => AppChip(label: category),
                  ),
                  ...recipe.tags.map(
                    (tag) => AppChip(icon: Icons.tag, label: tag),
                  ),
                ],
              ),
            ],
            if (recipe.cookedCount > 0) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                context.trc('timeCooked', recipe.cookedCount),
                style: context.texts.bodySmall?.copyWith(color: palette.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _ingredients(
    Recipe recipe,
    UnitSystem unitSystem,
    int? servings,
    double factor,
    double side,
  ) {
    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(side, AppSpacing.md, side, 0),
        sliver: SliverToBoxAdapter(
          child: AppPanel(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('Ingredients'),
                        style: context.texts.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.trc('ingredient', recipe.ingredients.length),
                        style: context.texts.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (recipe.servings != null)
                  AppServingScaler(
                    value: servings ?? recipe.servings!,
                    label: context.tr('Servings'),
                    onChanged: (value) =>
                        setState(() => _servingsOverride = value),
                  ),
              ],
            ),
          ),
        ),
      ),
      if (recipe.ingredients.isEmpty)
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, AppSpacing.md, side, 0),
          sliver: SliverToBoxAdapter(
            child: AppInlineNotice(
              message: context.tr('No ingredients added.'),
              icon: Icons.list_alt,
            ),
          ),
        )
      else
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, AppSpacing.sm, side, 0),
          sliver: SliverList.builder(
            itemCount: recipe.ingredients.length,
            itemBuilder: (context, index) {
              final ingredient = recipe.ingredients[index];
              final checked = _checked.contains(index);
              final display = convertForDisplay(
                ingredient.quantity,
                ingredient.unit,
                unitSystem,
              );
              final quantity = display.quantity == null
                  ? null
                  : formatQuantityWithUnit(
                      display.quantity,
                      display.unit,
                      factor: factor,
                    );
              return _IngredientRow(
                checked: checked,
                name: ingredient.name,
                note: ingredient.note,
                quantity: quantity,
                onChanged: (value) {
                  setState(() {
                    if (value) {
                      _checked.add(index);
                    } else {
                      _checked.remove(index);
                    }
                  });
                },
              );
            },
          ),
        ),
    ];
  }

  List<Widget> _methods(Recipe recipe, double side) {
    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(side, AppSpacing.lg, side, AppSpacing.xs),
        sliver: SliverToBoxAdapter(
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('Methods'),
                  style: context.texts.titleLarge,
                ),
              ),
              AppStatusPill(
                label: context.trc('step', recipe.instructions.length),
              ),
            ],
          ),
        ),
      ),
      if (recipe.instructions.isEmpty)
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, AppSpacing.sm, side, 0),
          sliver: SliverToBoxAdapter(
            child: AppInlineNotice(
              message: context.tr('No instructions added.'),
              icon: Icons.format_list_numbered,
            ),
          ),
        )
      else
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, AppSpacing.xs, side, 0),
          sliver: SliverList.builder(
            itemCount: recipe.instructions.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _MethodStep(
                  number: index + 1,
                  text: recipe.instructions[index],
                ),
              );
            },
          ),
        ),
    ];
  }

  List<Widget> _notes(Recipe recipe, double side) {
    if (recipe.notes == null || recipe.notes!.trim().isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            side,
            AppSpacing.lg,
            side,
            AppSpacing.xl,
          ),
          sliver: SliverToBoxAdapter(
            child: _NotesEmpty(
              onEdit: () => context.push('/recipe/${recipe.id}/edit'),
            ),
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(side, AppSpacing.lg, side, 0),
        sliver: SliverToBoxAdapter(
          child: AppPanel(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('Notes'),
                        style: context.texts.titleLarge,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          context.push('/recipe/${recipe.id}/edit'),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: Text(context.tr('Edit')),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(recipe.notes!, style: context.texts.bodyLarge),
              ],
            ),
          ),
        ),
      ),
      if (recipe.cookedCount > 0)
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, AppSpacing.md, side, 0),
          sliver: SliverToBoxAdapter(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppStatusPill(
                icon: Icons.restaurant_outlined,
                label: context.trc('timeCooked', recipe.cookedCount),
              ),
            ),
          ),
        ),
    ];
  }

  Widget _nutritionPanel(Recipe recipe) {
    final palette = context.palette;
    final custom = recipe.hasCustomNutrition;
    final estimate = NutritionCalculator().estimatePerServing(recipe);
    final calories = recipe.calories ?? estimate.calories;
    final protein = recipe.proteinGrams ?? estimate.proteinGrams;
    final carbs = recipe.carbsGrams ?? estimate.carbsGrams;
    final fat = recipe.fatGrams ?? estimate.fatGrams;
    final hasData = custom || estimate.hasData;
    final perServing = (recipe.servings ?? 0) > 0;

    return AppPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: palette.primarySoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.local_dining_outlined,
                  size: 18,
                  color: palette.onPrimarySoft,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  context.tr('Nutrition'),
                  style: context.texts.titleMedium,
                ),
              ),
              if (hasData)
                AppStatusPill(
                  label: custom
                      ? context.tr('Custom')
                      : context.tr('Estimated'),
                  color: custom ? palette.fat : palette.primary,
                ),
              const SizedBox(width: AppSpacing.xxs),
              AppIconButton(
                tooltip: context.tr('Edit nutrition'),
                icon: Icons.edit_outlined,
                onPressed: () => _editNutrition(recipe),
              ),
            ],
          ),
          if (!hasData)
            Text(
              context.tr(
                'Not enough measurable ingredients to estimate nutrition. '
                'Tap the edit icon to add values yourself.',
              ),
              style: context.texts.bodySmall,
            )
          else ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _MacroStat(
                    value: calories,
                    unit: 'kcal',
                    label: context.tr('Calories'),
                    color: palette.calories,
                  ),
                ),
                Expanded(
                  child: _MacroStat(
                    value: protein,
                    unit: 'g',
                    label: context.tr('Protein'),
                    color: palette.protein,
                  ),
                ),
                Expanded(
                  child: _MacroStat(
                    value: carbs,
                    unit: 'g',
                    label: context.tr('Carbs'),
                    color: palette.carbs,
                  ),
                ),
                Expanded(
                  child: _MacroStat(
                    value: fat,
                    unit: 'g',
                    label: context.tr('Fat'),
                    color: palette.fat,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              custom
                  ? context.tr(
                      perServing
                          ? 'Your values (per serving).'
                          : 'Your values.',
                    )
                  : perServing
                  ? context.tr(
                      'Estimated per serving from the ingredient list. '
                      'Values will vary by brand and portion.',
                    )
                  : context.tr(
                      'Estimated total from the ingredient list. Values will '
                      'vary by brand and portion.',
                    ),
              style: context.texts.bodySmall,
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openSource(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _shareRecipe(Recipe recipe) async {
    try {
      await _shareService.shareRecipe(recipe, locale: context.appLocale);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        context.tr('Could not share: {error}', args: {'error': error}),
        icon: Icons.error_outline,
      );
    }
  }

  Future<void> _editNutrition(Recipe recipe) async {
    final estimate = NutritionCalculator().estimatePerServing(recipe);
    final custom = recipe.hasCustomNutrition;
    final result = await showDialog<_NutritionValues>(
      context: context,
      builder: (context) => _NutritionDialog(
        calories: _nutritionText(
          custom ? recipe.calories ?? 0 : estimate.calories,
        ),
        protein: _nutritionText(
          custom ? recipe.proteinGrams ?? 0 : estimate.proteinGrams,
        ),
        carbs: _nutritionText(
          custom ? recipe.carbsGrams ?? 0 : estimate.carbsGrams,
        ),
        fat: _nutritionText(custom ? recipe.fatGrams ?? 0 : estimate.fatGrams),
      ),
    );
    if (result == null) return;
    final updated = recipe.withNutrition(
      calories: result.calories,
      proteinGrams: result.protein,
      carbsGrams: result.carbs,
      fatGrams: result.fat,
    );
    await ref.read(recipeListProvider.notifier).save(updated);
  }

  String _nutritionText(double value) {
    if (value <= 0) return '';
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toStringAsFixed(1);
  }

  Future<void> _addToCookbook(Recipe recipe) async {
    final cookbooks = ref.read(cookbooksProvider);
    if (cookbooks.isEmpty) {
      final result = await showCookbookEditor(
        context,
        title: context.tr('Create a cookbook'),
        actionLabel: context.tr('Create & add'),
      );
      if (result == null) return;
      final created = await ref
          .read(cookbooksProvider.notifier)
          .create(name: result.name, description: result.description);
      await ref.read(cookbooksProvider.notifier).setRecipeMembership(
        recipe.id,
        {created.id},
      );
      if (!mounted) return;
      showAppSnackBar(
        context,
        context.tr('Added to {name}', args: {'name': created.name}),
        icon: Icons.check_circle_outline,
      );
      return;
    }

    final selected = {
      for (final cookbook in cookbooks)
        if (cookbook.contains(recipe.id)) cookbook.id,
    };
    final result = await showDialog<Set<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AppDialog(
          title: context.tr('Add to cookbooks'),
          icon: Icons.collections_bookmark_outlined,
          content: SizedBox(
            width: double.maxFinite,
            height: 320,
            child: ListView.builder(
              itemCount: cookbooks.length,
              itemBuilder: (context, index) {
                final cookbook = cookbooks[index];
                return CheckboxListTile(
                  value: selected.contains(cookbook.id),
                  title: Text(cookbook.name),
                  subtitle: Text(context.trc('recipe', cookbook.recipeCount)),
                  onChanged: (checked) {
                    setDialogState(() {
                      if (checked == true) {
                        selected.add(cookbook.id);
                      } else {
                        selected.remove(cookbook.id);
                      }
                    });
                  },
                );
              },
            ),
          ),
          actions: [
            AppButton(
              label: context.tr('Cancel'),
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: () => Navigator.pop(dialogContext),
            ),
            AppButton(
              label: context.tr('Done'),
              expand: true,
              onPressed: () => Navigator.pop(dialogContext, selected),
            ),
          ],
        ),
      ),
    );
    if (result == null) return;
    await ref
        .read(cookbooksProvider.notifier)
        .setRecipeMembership(recipe.id, result);
    if (!mounted) return;
    showAppSnackBar(
      context,
      context.tr('Cookbooks updated'),
      icon: Icons.check_circle_outline,
    );
  }

  Future<void> _confirmDelete(Recipe recipe) async {
    final confirmed = await showAppConfirm(
      context,
      title: context.tr('Delete recipe?'),
      message: context.tr(
        '"{title}" will be removed from your library.',
        args: {'title': recipe.title},
      ),
      confirmLabel: context.tr('Delete'),
      cancelLabel: context.tr('Cancel'),
      destructive: true,
      icon: Icons.delete_outline,
    );
    if (!confirmed) return;
    await ref.read(recipeListProvider.notifier).delete(recipe.id);
    if (!mounted) return;
    context.go('/');
  }

  Future<void> _addToGroceries(Recipe recipe) async {
    final lists = ref.read(groceryListsProvider);
    GroceryList? target;
    if (lists.isEmpty) {
      target = _newList(context.tr('Groceries'));
    } else {
      target = await showAppSheet<GroceryList>(
        context,
        builder: (sheetContext) => SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppSheetHeader(
                title: context.tr('Add to grocery list'),
                subtitle: context.tr('Choose a list for these ingredients.'),
                icon: Icons.shopping_basket_outlined,
              ),
              ...lists.map(
                (list) => AppSheetOption(
                  icon: Icons.shopping_basket_outlined,
                  title: list.name,
                  subtitle: context.trc('item', list.items.length),
                  onTap: () => Navigator.pop(sheetContext, list),
                ),
              ),
              AppSheetOption(
                icon: Icons.add,
                title: context.tr('+ New list'),
                onTap: () => Navigator.pop(
                  sheetContext,
                  _newList(context.tr('Groceries')),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      );
    }
    if (target == null) return;

    const uuid = Uuid();
    final items = recipe.ingredients
        .map(
          (ingredient) => GroceryItem(
            id: uuid.v4(),
            name: ingredient.name,
            quantity: ingredient.quantity,
            unit: ingredient.unit,
            recipeId: recipe.id,
            aisle: AisleCatalog.classify(ingredient.name),
          ),
        )
        .toList();
    final updated = target.copyWith(
      items: [...target.items, ...items],
      updatedAt: DateTime.now(),
    );
    await ref.read(groceryListsProvider.notifier).saveList(updated);
    if (!mounted) return;
    final router = GoRouter.of(context);
    showAppSnackBar(
      context,
      context.tr(
        'Added {count} items to {name}',
        args: {'count': items.length, 'name': target.name},
      ),
      icon: Icons.check_circle_outline,
      actionLabel: context.tr('View'),
      onAction: () => router.go('/groceries'),
    );
  }

  GroceryList _newList(String name) {
    final now = DateTime.now();
    return GroceryList(
      id: const Uuid().v4(),
      name: name,
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> _addToMealPlan(Recipe recipe) async {
    var date = DateTime.now();
    var mealType = MealType.dinner;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AppDialog(
          title: context.tr('Add to meal plan'),
          icon: Icons.calendar_month_outlined,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(AppRadii.input),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime.now().subtract(
                      const Duration(days: 365),
                    ),
                    lastDate: DateTime.now().add(const Duration(days: 730)),
                  );
                  if (picked != null) setDialogState(() => date = picked);
                },
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: context.palette.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadii.input),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.today, size: 20),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          MaterialLocalizations.of(
                            context,
                          ).formatMediumDate(date),
                          style: context.texts.titleSmall,
                        ),
                      ),
                      const Icon(Icons.chevron_right, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<MealType>(
                initialValue: mealType,
                isExpanded: true,
                decoration: InputDecoration(labelText: context.tr('Meal')),
                items: MealType.values
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(context.tr(e.label)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() => mealType = value);
                  }
                },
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
            AppButton(
              label: context.tr('Add'),
              expand: true,
              onPressed: () => Navigator.pop(dialogContext, true),
            ),
          ],
        ),
      ),
    );
    if (result != true) return;
    await ref
        .read(mealPlanProvider.notifier)
        .saveEntry(
          MealPlanEntry(
            id: const Uuid().v4(),
            date: date,
            mealType: mealType,
            recipeId: recipe.id,
          ),
        );
    if (!mounted) return;
    showAppSnackBar(
      context,
      context.tr('Added to meal plan'),
      icon: Icons.check_circle_outline,
    );
  }
}

class _Hero extends StatelessWidget {
  final Recipe recipe;
  final String time;
  final int? servings;

  const _Hero({
    required this.recipe,
    required this.time,
    required this.servings,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.cardLarge),
      child: SizedBox(
        height: 248,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RecipeImage(recipe: recipe),
            PositionedDirectional(
              start: AppSpacing.sm,
              end: AppSpacing.sm,
              bottom: AppSpacing.sm,
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: palette.surface.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(AppRadii.card),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.headlineMedium,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (time.isNotEmpty)
                          AppMetaRow(icon: Icons.schedule, label: time),
                        if (time.isNotEmpty && servings != null)
                          const SizedBox(width: AppSpacing.sm),
                        if (servings != null)
                          AppMetaRow(
                            icon: Icons.people_outline,
                            label: context.trc('serving', servings!),
                          ),
                        if (recipe.calories != null) ...[
                          const SizedBox(width: AppSpacing.sm),
                          AppMetaRow(
                            icon: Icons.local_fire_department_outlined,
                            label: '${recipe.calories!.round()} kcal',
                            color: palette.calories,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStats extends StatelessWidget {
  final String time;
  final int? servings;
  final double? calories;

  const _HeroStats({
    required this.time,
    required this.servings,
    required this.calories,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AppPanel(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _HeroStat(
                icon: Icons.schedule,
                color: palette.primary,
                value: time.isEmpty ? '—' : time,
                label: context.tr('Time'),
              ),
            ),
            _StatDivider(color: palette.border),
            Expanded(
              child: _HeroStat(
                icon: Icons.people_outline,
                color: palette.water,
                value: servings == null ? '—' : '$servings',
                label: context.tr('Servings'),
              ),
            ),
            _StatDivider(color: palette.border),
            Expanded(
              child: _HeroStat(
                icon: Icons.local_fire_department_outlined,
                color: palette.calories,
                value: calories == null ? '—' : '${calories!.round()}',
                label: context.tr('Calories'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _HeroStat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.titleMedium,
          ),
          const SizedBox(height: 1),
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.texts.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  final Color color;

  const _StatDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return VerticalDivider(color: color, width: 1, thickness: 1);
  }
}

class _TabsHeader extends SliverPersistentHeaderDelegate {
  final Widget child;
  final Color background;
  final Color border;
  final double side;

  const _TabsHeader({
    required this.child,
    required this.background,
    required this.border,
    required this.side,
  });

  @override
  double get minExtent => 66;

  @override
  double get maxExtent => 66;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(side, 10, side, 10),
        child: child,
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _TabsHeader oldDelegate) {
    return oldDelegate.child != child ||
        oldDelegate.background != background ||
        oldDelegate.border != border ||
        oldDelegate.side != side;
  }
}

class _IngredientRow extends StatelessWidget {
  final bool checked;
  final String name;
  final String? note;
  final String? quantity;
  final ValueChanged<bool> onChanged;

  const _IngredientRow({
    required this.checked,
    required this.name,
    required this.onChanged,
    this.note,
    this.quantity,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.border)),
      ),
      child: InkWell(
        onTap: () => onChanged(!checked),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 32,
                height: 32,
                child: Checkbox(
                  value: checked,
                  onChanged: (value) => onChanged(value ?? false),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: context.texts.titleSmall?.copyWith(
                        decoration: checked ? TextDecoration.lineThrough : null,
                        color: checked ? palette.muted : palette.ink,
                      ),
                    ),
                    if (note != null && note!.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(note!, style: context.texts.bodySmall),
                    ],
                  ],
                ),
              ),
              if (quantity != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  quantity!,
                  style: context.texts.titleSmall?.copyWith(
                    color: checked ? palette.muted : palette.primary,
                    decoration: checked ? TextDecoration.lineThrough : null,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MethodStep extends StatelessWidget {
  final int number;
  final String text;

  const _MethodStep({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    final timers = TimerDetector().detect(text);
    return AppPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.palette.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: context.texts.labelLarge?.copyWith(
                color: context.palette.onPrimarySoft,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: context.texts.bodyMedium),
                if (timers.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final timer in timers.take(2))
                        AppChip(
                          icon: Icons.timer_outlined,
                          label: timer.label,
                          compact: true,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotesEmpty extends StatelessWidget {
  final VoidCallback onEdit;

  const _NotesEmpty({required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AppPanel(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: palette.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.notes, color: palette.onPrimarySoft, size: 24),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(context.tr('No notes yet'), style: context.texts.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            context.tr(
              'Keep tweaks, substitutions, and family favourites here.',
            ),
            textAlign: TextAlign.center,
            style: context.texts.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: context.tr('Edit recipe'),
            icon: Icons.edit_outlined,
            variant: AppButtonVariant.secondary,
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}

class _MacroStat extends StatelessWidget {
  final double value;
  final String unit;
  final String label;
  final Color color;

  const _MacroStat({
    required this.value,
    required this.unit,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final display = value <= 0
        ? '—'
        : value == value.roundToDouble()
        ? value.round().toString()
        : value.toStringAsFixed(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(height: 6),
        Text(
          '$display$unit',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.texts.titleMedium,
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.texts.labelSmall,
        ),
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _MenuItem({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: AppSpacing.sm),
        Text(label, style: context.texts.bodyMedium?.copyWith(color: color)),
      ],
    );
  }
}

class _NutritionValues {
  final double? calories;
  final double? protein;
  final double? carbs;
  final double? fat;

  const _NutritionValues({this.calories, this.protein, this.carbs, this.fat});

  static const _NutritionValues empty = _NutritionValues();
}

class _NutritionDialog extends StatefulWidget {
  final String calories;
  final String protein;
  final String carbs;
  final String fat;

  const _NutritionDialog({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  @override
  State<_NutritionDialog> createState() => _NutritionDialogState();
}

class _NutritionDialogState extends State<_NutritionDialog> {
  late final TextEditingController _calories = TextEditingController(
    text: widget.calories,
  );
  late final TextEditingController _protein = TextEditingController(
    text: widget.protein,
  );
  late final TextEditingController _carbs = TextEditingController(
    text: widget.carbs,
  );
  late final TextEditingController _fat = TextEditingController(
    text: widget.fat,
  );

  @override
  void dispose() {
    _calories.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    super.dispose();
  }

  void _save() {
    Navigator.pop(
      context,
      _NutritionValues(
        calories: _parseNutritionValue(_calories.text),
        protein: _parseNutritionValue(_protein.text),
        carbs: _parseNutritionValue(_carbs.text),
        fat: _parseNutritionValue(_fat.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: context.tr('Nutrition values'),
      message: context.tr(
        'Enter values for one serving. Leave a field empty to skip it.',
      ),
      icon: Icons.local_dining_outlined,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _NutritionField(
            controller: _calories,
            label: context.tr('Calories (kcal)'),
          ),
          const SizedBox(height: AppSpacing.xs),
          _NutritionField(
            controller: _protein,
            label: context.tr('Protein (g)'),
          ),
          const SizedBox(height: AppSpacing.xs),
          _NutritionField(controller: _carbs, label: context.tr('Carbs (g)')),
          const SizedBox(height: AppSpacing.xs),
          _NutritionField(controller: _fat, label: context.tr('Fat (g)')),
        ],
      ),
      actions: [
        AppButton(
          label: context.tr('Cancel'),
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () => Navigator.pop(context),
        ),
        AppButton(
          label: context.tr('Use estimate'),
          variant: AppButtonVariant.ghost,
          expand: true,
          onPressed: () => Navigator.pop(context, _NutritionValues.empty),
        ),
        AppButton(label: context.tr('Save'), expand: true, onPressed: _save),
      ],
    );
  }
}

double? _parseNutritionValue(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  return double.tryParse(trimmed.replaceAll(',', '.'));
}

class _NutritionField extends StatelessWidget {
  final TextEditingController controller;
  final String label;

  const _NutritionField({required this.controller, required this.label});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(labelText: label),
    );
  }
}
