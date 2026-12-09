import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_tokens.dart';
import 'ui/add_recipe_sheet.dart';

class AppShell extends StatelessWidget {
  final String location;
  final Widget child;

  const AppShell({super.key, required this.location, required this.child});

  int get _index {
    if (location.startsWith('/meal-planner')) return 1;
    if (location.startsWith('/groceries')) return 2;
    if (location.startsWith('/settings')) return 3;
    return 0;
  }

  void _setIndex(BuildContext context, int index) {
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    HapticFeedback.selectionClick();
    switch (index) {
      case 0:
        context.go('/');
      case 1:
        context.go('/meal-planner');
      case 2:
        context.go('/groceries');
      case 3:
        context.go('/settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    final index = _index;
    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || index == 0) return;
        _setIndex(context, 0);
      },
      child: Scaffold(
        body: child,
        floatingActionButton: FloatingActionButton(
          tooltip: context.tr('Add recipe'),
          onPressed: () => showAddRecipeSheet(context),
          child: const Icon(Icons.add, size: 28),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border(top: BorderSide(color: palette.border)),
          ),
          child: SafeArea(
            top: false,
            child: BottomAppBar(
              height: AppSpacing.navHeight,
              padding: EdgeInsets.zero,
              color: palette.surface,
              surfaceTintColor: AppColors.transparent,
              elevation: 0,
              shape: const CircularNotchedRectangle(),
              notchMargin: 8,
              child: Row(
                children: [
                  Expanded(
                    child: _NavItem(
                      icon: Icons.menu_book_outlined,
                      selectedIcon: Icons.menu_book,
                      label: l10n.recipes,
                      selected: index == 0,
                      onTap: () => _setIndex(context, 0),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.calendar_month_outlined,
                      selectedIcon: Icons.calendar_month,
                      label: l10n.mealPlanner,
                      selected: index == 1,
                      onTap: () => _setIndex(context, 1),
                    ),
                  ),
                  const SizedBox(width: 68),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.shopping_basket_outlined,
                      selectedIcon: Icons.shopping_basket,
                      label: l10n.groceryList,
                      selected: index == 2,
                      onTap: () => _setIndex(context, 2),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: Icons.tune,
                      selectedIcon: Icons.tune,
                      label: l10n.settings,
                      selected: index == 3,
                      onTap: () => _setIndex(context, 3),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? palette.primary : palette.muted;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: AppDurations.fast,
              width: 40,
              height: 28,
              decoration: BoxDecoration(
                color: selected ? palette.primarySoft : AppColors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: Icon(
                selected ? selectedIcon : icon,
                size: 21,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.texts.labelSmall?.copyWith(
                color: color,
                letterSpacing: 0.1,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
