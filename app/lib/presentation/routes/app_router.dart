import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../screens/cookbooks/cookbook_detail_screen.dart';
import '../screens/cookbooks/cookbooks_screen.dart';
import '../screens/cooking/cooking_mode_screen.dart';
import '../screens/grocery/grocery_screen.dart';
import '../screens/grocery/order_groceries_screen.dart';
import '../screens/health/health_goal_screen.dart';
import '../screens/health/health_screen.dart';
import '../screens/import/import_screen.dart';
import '../screens/import/photo_import_screen.dart';
import '../screens/import/social_import_screen.dart';
import '../screens/import/text_import_screen.dart';
import '../screens/import/voice_import_screen.dart';
import '../screens/library/library_screen.dart';
import '../screens/meal_planner/meal_planner_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/recipe_detail/recipe_detail_screen.dart';
import '../screens/recipe_detail/recipe_edit_screen.dart';
import '../screens/settings/backup_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/settings/sync_screen.dart';
import '../widgets/app_shell.dart';

String socialImportLocation(String url) =>
    Uri(path: '/import/social', queryParameters: {'url': url}).toString();

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final settings = ref.read(settingsProvider);
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: settings.onboardingDone ? '/' : '/onboarding',
    redirect: (context, state) {
      final done = ref.read(settingsProvider).onboardingDone;
      final atOnboarding = state.matchedLocation == '/onboarding';
      if (!done && !atOnboarding) return '/onboarding';
      if (done && atOnboarding) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const LibraryScreen(),
          ),
          GoRoute(
            path: '/cookbooks',
            builder: (context, state) => const CookbooksScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => CookbookDetailScreen(
                  cookbookId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/groceries',
            builder: (context, state) => const GroceryScreen(),
          ),
          GoRoute(
            path: '/meal-planner',
            builder: (context, state) => const MealPlannerScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/recipe/new',
        builder: (context, state) => const RecipeEditScreen(),
      ),
      GoRoute(
        path: '/recipe/:id',
        builder: (context, state) =>
            RecipeDetailScreen(recipeId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/recipe/:id/edit',
        builder: (context, state) =>
            RecipeEditScreen(recipeId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/recipe/:id/cook',
        builder: (context, state) =>
            CookingModeScreen(recipeId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/import',
        builder: (context, state) => const ImportScreen(),
      ),
      GoRoute(
        path: '/import/photo',
        builder: (context, state) => const PhotoImportScreen(),
      ),
      GoRoute(
        path: '/import/social',
        builder: (context, state) =>
            SocialImportScreen(initialUrl: state.uri.queryParameters['url']),
      ),
      GoRoute(
        path: '/import/text',
        builder: (context, state) => const TextImportScreen(),
      ),
      GoRoute(
        path: '/import/voice',
        builder: (context, state) => const VoiceImportScreen(),
      ),
      GoRoute(
        path: '/order',
        builder: (context, state) =>
            OrderGroceriesScreen(listId: state.uri.queryParameters['listId']),
      ),
      GoRoute(
        path: '/backup',
        builder: (context, state) => const BackupScreen(),
      ),
      GoRoute(path: '/sync', builder: (context, state) => const SyncScreen()),
      GoRoute(
        path: '/health',
        builder: (context, state) => const HealthScreen(),
      ),
      GoRoute(
        path: '/health/goal',
        builder: (context, state) => const HealthGoalScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: Text(context.tr('Not found'))),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.explore_off, size: 56),
            const SizedBox(height: 12),
            Text(context.tr('That page does not exist.')),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.go('/'),
              child: Text(context.tr('Go to library')),
            ),
          ],
        ),
      ),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});
