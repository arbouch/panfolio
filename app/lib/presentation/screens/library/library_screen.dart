import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/ads/ad_policy.dart';
import '../../../domain/entities/cookbook.dart';
import '../../../domain/repositories/recipe_repository.dart';
import '../../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/recipe_library_provider.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/ads/ad_banner_slot.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/recipe_card.dart';
import '../../widgets/ui/add_recipe_sheet.dart';
import '../../widgets/ui/app_buttons.dart';
import '../../widgets/ui/app_chips.dart';
import '../../widgets/ui/app_inputs.dart';
import '../../widgets/ui/app_layout.dart';
import '../../widgets/ui/brand_mark.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _searchDebounce;
  bool _grid = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreIfNeeded);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _loadMoreIfNeeded() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 700) {
      ref.read(recipeLibraryProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      ref.read(recipeLibraryProvider.notifier).setQuery(value);
    });
  }

  void _clearFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    ref.read(recipeLibraryProvider.notifier).clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final library = ref.watch(recipeLibraryProvider);
    final cookbooks = ref.watch(cookbooksProvider);
    final hasFilters = library.query.isNotEmpty || library.favoritesOnly;
    final showDiscover = library.total > 0 && library.items.isNotEmpty;

    return Scaffold(
      backgroundColor: palette.background,
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverAppBar(
            pinned: true,
            primary: true,
            automaticallyImplyLeading: false,
            backgroundColor: palette.background,
            surfaceTintColor: AppColors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            titleSpacing: AppSpacing.screen,
            title: const BrandWordmark(compact: true),
            actions: [
              PopupMenuButton<RecipeSortMode>(
                tooltip: context.tr('Sort'),
                icon: Icon(Icons.sort, color: palette.ink),
                initialValue: library.sort,
                onSelected: (value) =>
                    ref.read(recipeLibraryProvider.notifier).setSort(value),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: RecipeSortMode.newest,
                    child: Text(context.tr('Newest first')),
                  ),
                  PopupMenuItem(
                    value: RecipeSortMode.title,
                    child: Text(context.tr('Title (A-Z)')),
                  ),
                  PopupMenuItem(
                    value: RecipeSortMode.recentlyCooked,
                    child: Text(context.tr('Recently cooked')),
                  ),
                ],
              ),
              AppIconButton(
                tooltip: _grid
                    ? context.tr('Show list')
                    : context.tr('Show grid'),
                icon: _grid ? Icons.view_list_outlined : Icons.grid_view,
                onPressed: () => setState(() => _grid = !_grid),
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(118),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.background,
                  border: Border(bottom: BorderSide(color: palette.border)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.xs,
                    AppSpacing.screen,
                    10,
                  ),
                  child: Column(
                    children: [
                      AppSearchField(
                        controller: _searchController,
                        hint: context.tr('Search recipes, ingredients, tags'),
                        onChanged: _onSearchChanged,
                        onClear: _clearFilters,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          AppChip(
                            label: context.tr('All'),
                            selected: !library.favoritesOnly,
                            onTap: () => ref
                                .read(recipeLibraryProvider.notifier)
                                .setFavoritesOnly(false),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          AppChip(
                            label: context.tr('Favorites'),
                            icon: Icons.favorite_border,
                            selected: library.favoritesOnly,
                            onTap: () => ref
                                .read(recipeLibraryProvider.notifier)
                                .setFavoritesOnly(true),
                          ),
                          const Spacer(),
                          Flexible(
                            child: Text(
                              context.trc('recipe', library.total),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!showDiscover && !hasFilters)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.lg,
                AppSpacing.screen,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: Text(
                  context.tr('All your recipes, one place'),
                  style: context.texts.displaySmall,
                ),
              ),
            ),
          if (showDiscover) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.lg,
                AppSpacing.screen,
                AppSpacing.md,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('All your recipes, one place'),
                      style: context.texts.displaySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr('A calm home for everything you cook.'),
                      style: context.texts.bodyMedium?.copyWith(
                        color: palette.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppSectionHeader(
                    title: context.tr('Cookbooks'),
                    actionLabel: context.tr('See all'),
                    onAction: () => context.push('/cookbooks'),
                    onTitleTap: () => context.push('/cookbooks'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screen,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: 168,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screen,
                      ),
                      itemCount: cookbooks.length + 1,
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return SizedBox(
                            width: 176,
                            child: _NewCookbookTile(
                              onTap: () => context.push('/cookbooks'),
                            ),
                          );
                        }
                        final Cookbook cookbook = cookbooks[index - 1];
                        return SizedBox(
                          width: 230,
                          child: CookbookCard(
                            cookbook: cookbook,
                            onTap: () =>
                                context.push('/cookbooks/${cookbook.id}'),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppSectionHeader(
                    title: context.tr('Recipes'),
                    trailing: AppStatusPill(
                      label: context.trc('recipe', library.total),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screen,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ),
            ),
            ..._recipeSlivers(library),
            if (library.hasMore || library.loadingMore)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  0,
                  AppSpacing.screen,
                  AppSpacing.xxl,
                ),
                sliver: SliverToBoxAdapter(
                  child: AppButton(
                    label: context.tr(
                      library.loadingMore ? 'Loading...' : 'Load more',
                    ),
                    icon: Icons.expand_more_rounded,
                    variant: AppButtonVariant.secondary,
                    loading: library.loadingMore,
                    expand: true,
                    onPressed: library.loadingMore
                        ? null
                        : () => ref
                              .read(recipeLibraryProvider.notifier)
                              .loadMore(),
                  ),
                ),
              )
            else
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
          ] else if (!hasFilters)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: EmptyState(
                  icon: Icons.menu_book_outlined,
                  title: context.tr('Your recipe library is empty'),
                  message: context.tr(
                    'Import a recipe from the web, scan a photo, or add one '
                    'manually to get started.',
                  ),
                  actions: [
                    AppButton(
                      label: context.tr('Add recipe'),
                      icon: Icons.add,
                      expand: true,
                      onPressed: () => showAddRecipeSheet(context),
                    ),
                    AppButton(
                      label: context.tr('Import from web'),
                      icon: Icons.language,
                      variant: AppButtonVariant.secondary,
                      expand: true,
                      onPressed: () => context.push('/import'),
                    ),
                    AppButton(
                      label: context.tr('Cookbooks'),
                      icon: Icons.collections_bookmark_outlined,
                      variant: AppButtonVariant.ghost,
                      expand: true,
                      onPressed: () => context.push('/cookbooks'),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.search_off,
                title: context.tr('No recipes found'),
                message: context.tr(
                  'Try a different search term or clear the filters.',
                ),
                actions: [
                  AppButton(
                    label: context.tr('Clear filters'),
                    icon: Icons.filter_alt_off_outlined,
                    variant: AppButtonVariant.secondary,
                    expand: true,
                    onPressed: _clearFilters,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _recipeSlivers(RecipeLibraryState library) {
    final slivers = <Widget>[];
    for (
      var start = 0;
      start < library.items.length;
      start += AdPolicy.libraryInterval
    ) {
      final end = (start + AdPolicy.libraryInterval)
          .clamp(0, library.items.length)
          .toInt();
      final chunk = library.items.sublist(start, end);
      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            0,
            AppSpacing.screen,
            14,
          ),
          sliver: _grid
              ? SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 245,
                    mainAxisExtent: 274,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                  itemCount: chunk.length,
                  itemBuilder: (context, index) {
                    final summary = chunk[index];
                    return RecipeCard(
                      recipe: summary.toRecipe(),
                      onTap: () => context.push('/recipe/${summary.id}'),
                      onFavorite: () => ref
                          .read(recipeListProvider.notifier)
                          .toggleFavorite(summary.id),
                    );
                  },
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final summary = chunk[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: RecipeCard(
                        grid: false,
                        recipe: summary.toRecipe(),
                        onTap: () => context.push('/recipe/${summary.id}'),
                        onFavorite: () => ref
                            .read(recipeListProvider.notifier)
                            .toggleFavorite(summary.id),
                      ),
                    );
                  }, childCount: chunk.length),
                ),
        ),
      );
      if (end < library.items.length) {
        slivers.add(
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screen,
              0,
              AppSpacing.screen,
              14,
            ),
            sliver: SliverToBoxAdapter(
              child: AdBannerSlot(placement: 'library_inline'),
            ),
          ),
        );
      }
    }
    return slivers;
  }
}

class _NewCookbookTile extends StatelessWidget {
  final VoidCallback onTap;

  const _NewCookbookTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surfaceMuted,
      borderRadius: BorderRadius.circular(AppRadii.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: Icon(Icons.add, color: palette.primary, size: 22),
              ),
              const Spacer(),
              Text(context.tr('New cookbook'), style: context.texts.titleSmall),
              const SizedBox(height: 3),
              Text(
                context.tr('Group recipes your way.'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.texts.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
