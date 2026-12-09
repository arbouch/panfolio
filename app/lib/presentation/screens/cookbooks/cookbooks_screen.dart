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

class CookbooksScreen extends ConsumerWidget {
  const CookbooksScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final result = await showCookbookEditor(context);
    if (result == null) return;
    await ref
        .read(cookbooksProvider.notifier)
        .create(name: result.name, description: result.description);
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    Cookbook cookbook,
  ) async {
    final result = await showCookbookEditor(
      context,
      initialName: cookbook.name,
      initialDescription: cookbook.description,
      title: context.tr('Rename cookbook'),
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
  }

  Recipe? _coverRecipe(Cookbook cookbook, Map<String, Recipe> recipes) {
    for (final id in cookbook.recipeIds) {
      final recipe = recipes[id];
      if (recipe != null && recipe.imageUrl != null) return recipe;
    }
    for (final id in cookbook.recipeIds) {
      final recipe = recipes[id];
      if (recipe != null) return recipe;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cookbooks = ref.watch(cookbooksProvider);
    final recipes = ref.watch(recipeListProvider);
    final recipeMap = {for (final recipe in recipes) recipe.id: recipe};

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Cookbooks')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: AppIconButton(
              icon: Icons.add_rounded,
              tooltip: context.tr('New cookbook'),
              onPressed: () => _create(context, ref),
            ),
          ),
        ],
      ),
      body: cookbooks.isEmpty
          ? EmptyState(
              icon: Icons.collections_bookmark_outlined,
              title: context.tr('No cookbooks yet'),
              message: context.tr(
                'Group recipes into cookbooks for holidays, weeknights, or '
                'any collection you like.',
              ),
              actions: [
                AppButton(
                  label: context.tr('Create a cookbook'),
                  icon: Icons.add_rounded,
                  onPressed: () => _create(context, ref),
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
                    AppSectionHeader(
                      title: context.tr('Your collections'),
                      trailing: AppButton(
                        label: context.tr('New cookbook'),
                        icon: Icons.add_rounded,
                        small: true,
                        onPressed: () => _create(context, ref),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final twoColumns = constraints.maxWidth >= 700;
                        final width = twoColumns
                            ? (constraints.maxWidth - AppSpacing.sm) / 2
                            : constraints.maxWidth;
                        return Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            for (final cookbook in cookbooks)
                              SizedBox(
                                width: width,
                                child: _CookbookCard(
                                  cookbook: cookbook,
                                  cover: _coverRecipe(cookbook, recipeMap),
                                  onOpen: () =>
                                      context.push('/cookbooks/${cookbook.id}'),
                                  onRename: () =>
                                      _rename(context, ref, cookbook),
                                  onDelete: () =>
                                      _delete(context, ref, cookbook),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _CookbookCard extends StatelessWidget {
  final Cookbook cookbook;
  final Recipe? cover;
  final VoidCallback onOpen;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const _CookbookCard({
    required this.cookbook,
    required this.cover,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      height: 132,
      child: AppPanel(
        onTap: onOpen,
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            _CookbookCover(recipe: cover, seed: cookbook.id),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          cookbook.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.titleLarge,
                        ),
                      ),
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: PopupMenuButton<String>(
                          tooltip: context.tr('Cookbook actions'),
                          icon: Icon(
                            Icons.more_horiz_rounded,
                            size: 20,
                            color: palette.muted,
                          ),
                          onSelected: (value) {
                            if (value == 'rename') onRename();
                            if (value == 'delete') onDelete();
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'rename',
                              child: Text(context.tr('Rename')),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                context.tr('Delete'),
                                style: TextStyle(color: palette.accent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Text(
                    context.trc('recipe', cookbook.recipeCount),
                    style: context.texts.labelMedium?.copyWith(
                      color: palette.primary,
                    ),
                  ),
                  if (cookbook.description != null &&
                      cookbook.description!.isNotEmpty) ...[
                    const SizedBox(height: 4),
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
          ],
        ),
      ),
    );
  }
}

class _CookbookCover extends StatelessWidget {
  final Recipe? recipe;
  final String seed;

  const _CookbookCover({required this.recipe, required this.seed});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final imageUrl = recipe?.imageUrl;
    final tint = palette.tintFor(seed);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.small),
      child: SizedBox(
        width: 88,
        height: 104,
        child: imageUrl == null
            ? Container(
                color: tint,
                child: Icon(
                  Icons.collections_bookmark_outlined,
                  color: palette.ink,
                  size: 28,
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
                    size: 28,
                  ),
                ),
              ),
      ),
    );
  }
}
