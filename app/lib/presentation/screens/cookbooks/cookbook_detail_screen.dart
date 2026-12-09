import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/entities/cookbook.dart';
import '../../../domain/entities/recipe.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/cookbook_editor_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_feedback.dart';
import '../../widgets/ui/app_layout.dart';

class CookbookDetailScreen extends ConsumerWidget {
  final String cookbookId;

  const CookbookDetailScreen({super.key, required this.cookbookId});

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Cookbook cookbook,
  ) async {
    final result = await showCookbookEditor(
      context,
      initialName: cookbook.name,
      initialDescription: cookbook.description,
      title: context.tr('Edit cookbook'),
      actionLabel: context.tr('Save'),
    );
    if (result == null) return;
    await ref
        .read(cookbooksProvider.notifier)
        .saveCookbook(
          cookbook.copyWith(
            name: result.name,
            description: result.description,
            updatedAt: DateTime.now(),
          ),
        );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Cookbook cookbook,
  ) async {
    final confirmed = await showAppConfirm(
      context,
      title: context.tr('Delete cookbook?'),
      message: context.tr(
        '“{name}” will be removed. The recipes inside it stay in your '
        'library.',
        args: {'name': cookbook.name},
      ),
      confirmLabel: context.tr('Delete'),
      cancelLabel: context.tr('Cancel'),
      destructive: true,
      icon: Icons.collections_bookmark_outlined,
    );
    if (!confirmed) return;
    await ref.read(cookbooksProvider.notifier).deleteCookbook(cookbook.id);
    if (context.mounted) context.go('/cookbooks');
  }

  Future<void> _pickRecipes(
    BuildContext context,
    WidgetRef ref,
    Cookbook cookbook,
    List<Recipe> recipes,
  ) async {
    final sorted = [...recipes]
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    final selected = {...cookbook.recipeIds};
    final result = await showAppSheet<Set<String>>(
      context,
      builder: (sheetContext) {
        final listHeight = (MediaQuery.sizeOf(sheetContext).height * 0.45)
            .clamp(240.0, 460.0);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: StatefulBuilder(
              builder: (context, setSheetState) {
                void toggle(Recipe recipe, bool? checked) {
                  setSheetState(() {
                    if (checked == true) {
                      selected.add(recipe.id);
                    } else {
                      selected.remove(recipe.id);
                    }
                  });
                }

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppSheetHeader(
                      title: context.tr('Choose recipes'),
                      subtitle: context.trc('recipe', selected.length),
                      icon: Icons.playlist_add_check_rounded,
                    ),
                    if (sorted.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screen,
                        ),
                        child: AppInlineNotice(
                          message: context.tr(
                            'Your recipe library is empty. Add or import a '
                            'recipe first.',
                          ),
                          icon: Icons.menu_book_outlined,
                        ),
                      )
                    else
                      SizedBox(
                        height: listHeight,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                          ),
                          itemCount: sorted.length,
                          itemBuilder: (context, index) {
                            final recipe = sorted[index];
                            return _RecipePickRow(
                              recipe: recipe,
                              selected: selected.contains(recipe.id),
                              onChanged: (checked) => toggle(recipe, checked),
                            );
                          },
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.screen),
                      child: Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: context.tr('Cancel'),
                              variant: AppButtonVariant.secondary,
                              onPressed: () => Navigator.pop(sheetContext),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: AppButton(
                              label: context.tr('Done'),
                              icon: Icons.check_rounded,
                              onPressed: () =>
                                  Navigator.pop(sheetContext, selected),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
    if (result == null) return;
    final current = ref.read(cookbookByIdProvider(cookbook.id)) ?? cookbook;
    await ref
        .read(cookbooksProvider.notifier)
        .saveCookbook(
          current.copyWith(
            recipeIds: result.toList(),
            updatedAt: DateTime.now(),
          ),
        );
  }

  Future<void> _removeRecipe(
    BuildContext context,
    WidgetRef ref,
    Cookbook cookbook,
    Recipe recipe,
  ) async {
    await ref
        .read(cookbooksProvider.notifier)
        .removeRecipe(cookbook.id, recipe.id);
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      context.tr('{name} removed from cookbook.', args: {'name': recipe.title}),
      icon: Icons.remove_circle_outline_rounded,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cookbook = ref.watch(cookbookByIdProvider(cookbookId));
    final allRecipes = ref.watch(recipeListProvider);
    final palette = context.palette;

    if (cookbook == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('Cookbook'))),
        body: EmptyState(
          icon: Icons.collections_bookmark_outlined,
          title: context.tr('Cookbook not found'),
          message: context.tr('It may have been deleted.'),
          actions: [
            AppButton(
              label: context.tr('Back to cookbooks'),
              onPressed: () => context.go('/cookbooks'),
            ),
          ],
        ),
      );
    }

    final recipeMap = {for (final recipe in allRecipes) recipe.id: recipe};
    final recipes = cookbook.recipeIds
        .map((id) => recipeMap[id])
        .whereType<Recipe>()
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(cookbook.name),
        actions: [
          AppIconButton(
            icon: Icons.edit_outlined,
            tooltip: context.tr('Edit cookbook'),
            onPressed: () => _edit(context, ref, cookbook),
          ),
          PopupMenuButton<String>(
            tooltip: context.tr('Cookbook actions'),
            icon: Icon(Icons.more_horiz_rounded, color: palette.muted),
            onSelected: (value) {
              if (value == 'delete') _delete(context, ref, cookbook);
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  context.tr('Delete cookbook'),
                  style: TextStyle(color: palette.accent),
                ),
              ),
            ],
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: recipes.isEmpty
          ? EmptyState(
              icon: Icons.menu_book_outlined,
              title: context.tr('This cookbook is empty'),
              message:
                  cookbook.description ??
                  context.tr(
                    'Add recipes from your library to build this collection.',
                  ),
              actions: [
                AppButton(
                  label: context.tr('Add recipes'),
                  icon: Icons.playlist_add_rounded,
                  onPressed: () =>
                      _pickRecipes(context, ref, cookbook, allRecipes),
                ),
              ],
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.xs,
                    AppSpacing.screen,
                    AppSpacing.xxl,
                  ),
                  children: [
                    AppPanel(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: palette.primarySoft,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              Icons.collections_bookmark_outlined,
                              size: 21,
                              color: palette.onPrimarySoft,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.trc('recipe', recipes.length),
                                  style: context.texts.titleSmall,
                                ),
                                if (cookbook.description != null &&
                                    cookbook.description!.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    cookbook.description!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.texts.bodySmall,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          AppButton(
                            label: context.tr('Add recipes'),
                            icon: Icons.playlist_add_rounded,
                            variant: AppButtonVariant.secondary,
                            small: true,
                            onPressed: () => _pickRecipes(
                              context,
                              ref,
                              cookbook,
                              allRecipes,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppPanel(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (
                            var index = 0;
                            index < recipes.length;
                            index++
                          ) ...[
                            if (index > 0)
                              Divider(
                                height: 1,
                                indent: 76,
                                color: palette.border,
                              ),
                            _CookbookRecipeRow(
                              recipe: recipes[index],
                              onOpen: () =>
                                  context.push('/recipe/${recipes[index].id}'),
                              onRemove: () => _removeRecipe(
                                context,
                                ref,
                                cookbook,
                                recipes[index],
                              ),
                            ),
                          ],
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

class _RecipePickRow extends StatelessWidget {
  final Recipe recipe;
  final bool selected;
  final ValueChanged<bool?> onChanged;

  const _RecipePickRow({
    required this.recipe,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: () => onChanged(!selected),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              Checkbox(value: selected, onChanged: onChanged),
              const SizedBox(width: AppSpacing.xxs),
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
                    Text(
                      context.trc('ingredient', recipe.ingredients.length),
                      style: context.texts.bodySmall,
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

class _CookbookRecipeRow extends StatelessWidget {
  final Recipe recipe;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  const _CookbookRecipeRow({
    required this.recipe,
    required this.onOpen,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              _RecipeThumb(recipe: recipe),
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
                    Text(
                      [
                        if (recipe.totalMinutes != null)
                          context.minutes(recipe.totalMinutes!),
                        context.trc('ingredient', recipe.ingredients.length),
                      ].join(' · '),
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              AppIconButton(
                icon: Icons.remove_circle_outline_rounded,
                tooltip: context.tr('Remove from cookbook'),
                size: 19,
                onPressed: onRemove,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecipeThumb extends StatelessWidget {
  final Recipe recipe;

  const _RecipeThumb({required this.recipe});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final imageUrl = recipe.imageUrl;
    final tint = palette.tintFor(recipe.id);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.small),
      child: SizedBox(
        width: 56,
        height: 56,
        child: imageUrl == null
            ? Container(
                color: tint,
                child: Icon(
                  Icons.restaurant_menu_rounded,
                  color: palette.ink,
                  size: 22,
                ),
              )
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: tint,
                  child: Icon(
                    Icons.restaurant_menu_rounded,
                    color: palette.ink,
                    size: 22,
                  ),
                ),
              ),
      ),
    );
  }
}
