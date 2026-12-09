import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../data/local/prefs_cookbook_repository.dart';
import '../../data/local/prefs_grocery_repository.dart';
import '../../data/local/prefs_health_repository.dart';
import '../../data/local/prefs_meal_plan_repository.dart';
import '../../data/local/prefs_recipe_repository.dart';
import '../../data/local/prefs_settings_repository.dart';
import '../../domain/entities/cookbook.dart';
import '../../domain/entities/health.dart';
import '../../domain/repositories/cookbook_repository.dart';
import '../../domain/repositories/grocery_repository.dart';
import '../../domain/repositories/health_repository.dart';
import '../../domain/repositories/meal_plan_repository.dart';
import '../../domain/repositories/recipe_repository.dart';
import '../../domain/repositories/settings_repository.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw StateError('SharedPreferences has not been initialised.');
});

final recipeRepositoryProvider = Provider<RecipeRepository>((ref) {
  return PrefsRecipeRepository(ref.watch(sharedPreferencesProvider));
});

final groceryRepositoryProvider = Provider<GroceryRepository>((ref) {
  return PrefsGroceryRepository(ref.watch(sharedPreferencesProvider));
});

final mealPlanRepositoryProvider = Provider<MealPlanRepository>((ref) {
  return PrefsMealPlanRepository(ref.watch(sharedPreferencesProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return PrefsSettingsRepository(ref.watch(sharedPreferencesProvider));
});

final cookbookRepositoryProvider = Provider<CookbookRepository>((ref) {
  return PrefsCookbookRepository(ref.watch(sharedPreferencesProvider));
});

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  return PrefsHealthRepository(ref.watch(sharedPreferencesProvider));
});

final recipeRevisionProvider = StateProvider<int>((ref) => 0);

final recipeListProvider = NotifierProvider<RecipeListNotifier, List<Recipe>>(
  RecipeListNotifier.new,
);

class RecipeListNotifier extends Notifier<List<Recipe>> {
  RecipeRepository get _repo => ref.read(recipeRepositoryProvider);

  @override
  List<Recipe> build() {
    ref.watch(recipeRevisionProvider);
    return ref.watch(recipeRepositoryProvider).getAll();
  }

  void _bumpRevision() {
    ref.read(recipeRevisionProvider.notifier).state++;
  }

  Future<void> save(Recipe recipe) async {
    await _repo.save(recipe);
    state = _repo.getAll();
    _bumpRevision();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    state = _repo.getAll();
    _bumpRevision();
  }

  Future<void> toggleFavorite(String id) async {
    await _repo.toggleFavorite(id);
    state = _repo.getAll();
    _bumpRevision();
  }

  Future<void> markCooked(String id) async {
    await _repo.markCooked(id);
    state = _repo.getAll();
    _bumpRevision();
  }

  Future<void> replaceAll(List<Recipe> recipes) async {
    await _repo.replaceAll(recipes);
    state = _repo.getAll();
    _bumpRevision();
  }
}

final recipeByIdProvider = Provider.family<Recipe?, String>((ref, id) {
  ref.watch(recipeRevisionProvider);
  return ref.watch(recipeRepositoryProvider).getById(id);
});

final recipeCountProvider = Provider<int>((ref) {
  ref.watch(recipeRevisionProvider);
  return ref.watch(recipeRepositoryProvider).count();
});

final groceryListsProvider =
    NotifierProvider<GroceryListsNotifier, List<GroceryList>>(
      GroceryListsNotifier.new,
    );

class GroceryListsNotifier extends Notifier<List<GroceryList>> {
  GroceryRepository get _repo => ref.read(groceryRepositoryProvider);

  @override
  List<GroceryList> build() {
    return ref.watch(groceryRepositoryProvider).getAll();
  }

  Future<void> saveList(GroceryList list) async {
    await _repo.save(list);
    state = _repo.getAll();
  }

  Future<void> deleteList(String id) async {
    await _repo.delete(id);
    state = _repo.getAll();
  }

  Future<void> replaceAll(List<GroceryList> lists) async {
    await _repo.replaceAll(lists);
    state = _repo.getAll();
  }
}

final mealPlanProvider =
    NotifierProvider<MealPlanNotifier, List<MealPlanEntry>>(
      MealPlanNotifier.new,
    );

class MealPlanNotifier extends Notifier<List<MealPlanEntry>> {
  MealPlanRepository get _repo => ref.read(mealPlanRepositoryProvider);

  @override
  List<MealPlanEntry> build() {
    return ref.watch(mealPlanRepositoryProvider).getAll();
  }

  Future<void> saveEntry(MealPlanEntry entry) async {
    await _repo.save(entry);
    state = _repo.getAll();
  }

  Future<void> deleteEntry(String id) async {
    await _repo.delete(id);
    state = _repo.getAll();
  }

  Future<void> replaceAll(List<MealPlanEntry> entries) async {
    await _repo.replaceAll(entries);
    state = _repo.getAll();
  }
}

final cookbooksProvider = NotifierProvider<CookbooksNotifier, List<Cookbook>>(
  CookbooksNotifier.new,
);

class CookbooksNotifier extends Notifier<List<Cookbook>> {
  CookbookRepository get _repo => ref.read(cookbookRepositoryProvider);

  @override
  List<Cookbook> build() {
    return ref.watch(cookbookRepositoryProvider).getAll();
  }

  Future<Cookbook> create({required String name, String? description}) async {
    final now = DateTime.now();
    final cookbook = Cookbook(
      id: const Uuid().v4(),
      name: name,
      description: description,
      createdAt: now,
      updatedAt: now,
    );
    await saveCookbook(cookbook);
    return cookbook;
  }

  Future<void> saveCookbook(Cookbook cookbook) async {
    await _repo.save(cookbook);
    state = _repo.getAll();
  }

  Future<void> deleteCookbook(String id) async {
    await _repo.delete(id);
    state = _repo.getAll();
  }

  Future<void> removeRecipe(String cookbookId, String recipeId) async {
    final matches = state.where((e) => e.id == cookbookId);
    if (matches.isEmpty) return;
    final cookbook = matches.first;
    await saveCookbook(
      cookbook.copyWith(
        recipeIds: cookbook.recipeIds.where((id) => id != recipeId).toList(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> setRecipeMembership(
    String recipeId,
    Set<String> cookbookIds,
  ) async {
    for (final cookbook in state) {
      final shouldContain = cookbookIds.contains(cookbook.id);
      final contains = cookbook.contains(recipeId);
      if (shouldContain == contains) continue;
      final ids = [...cookbook.recipeIds];
      if (shouldContain) {
        ids.add(recipeId);
      } else {
        ids.remove(recipeId);
      }
      await _repo.save(
        cookbook.copyWith(recipeIds: ids, updatedAt: DateTime.now()),
      );
    }
    state = _repo.getAll();
  }

  Future<void> replaceAll(List<Cookbook> cookbooks) async {
    await _repo.replaceAll(cookbooks);
    state = _repo.getAll();
  }
}

final cookbookByIdProvider = Provider.family<Cookbook?, String>((ref, id) {
  final cookbooks = ref.watch(cookbooksProvider);
  for (final cookbook in cookbooks) {
    if (cookbook.id == id) return cookbook;
  }
  return null;
});

final healthProvider = NotifierProvider<HealthNotifier, HealthData>(
  HealthNotifier.new,
);

class HealthNotifier extends Notifier<HealthData> {
  HealthRepository get _repo => ref.read(healthRepositoryProvider);

  @override
  HealthData build() {
    return ref.watch(healthRepositoryProvider).load();
  }

  Future<void> saveProfile(HealthProfile profile) async {
    await _write(state.copyWith(profile: profile));
  }

  Future<void> clearProfile() async {
    await _write(state.copyWith(clearProfile: true));
  }

  Future<void> addWater(DateTime date, int milliliters) async {
    final day = dateOnly(date);
    final total = state.waterFor(day) + milliliters;
    await setWater(day, total);
  }

  Future<void> setWater(DateTime date, int milliliters) async {
    final day = dateOnly(date);
    final logs = state.waterLogs
        .where((log) => !isSameDay(log.date, day))
        .toList();
    if (milliliters > 0) {
      logs.add(WaterLog(date: day, milliliters: milliliters));
    }
    logs.sort((a, b) => b.date.compareTo(a.date));
    await _write(state.copyWith(waterLogs: logs));
  }

  Future<void> setWaterGoal(int milliliters) async {
    await _write(
      state.copyWith(waterGoalMl: milliliters.clamp(500, 6000).toInt()),
    );
  }

  Future<void> addWeight(double weightKg, {DateTime? date}) async {
    final day = dateOnly(date ?? DateTime.now());
    final entries =
        state.weightEntries
            .where((entry) => !isSameDay(entry.date, day))
            .toList()
          ..add(
            WeightEntry(id: const Uuid().v4(), date: day, weightKg: weightKg),
          );
    entries.sort((a, b) => b.date.compareTo(a.date));
    final profile = state.profile;
    await _write(
      state.copyWith(
        weightEntries: entries,
        profile: profile?.copyWith(
          weightKg: weightKg,
          updatedAt: DateTime.now(),
        ),
      ),
    );
  }

  Future<void> deleteWeight(String id) async {
    final entries = state.weightEntries
        .where((entry) => entry.id != id)
        .toList();
    await _write(state.copyWith(weightEntries: entries));
  }

  Future<void> replaceAll(HealthData data) async {
    await _write(data);
  }

  Future<void> clearAll() async {
    await _write(HealthData.empty);
  }

  Future<void> _write(HealthData data) async {
    await _repo.save(data);
    state = data;
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<AppSettings> {
  SettingsRepository get _repo => ref.read(settingsRepositoryProvider);

  @override
  AppSettings build() {
    final loaded = ref.watch(settingsRepositoryProvider).get();
    final next = loaded.copyWith(
      firstLaunchAt: loaded.firstLaunchAt ?? DateTime.now(),
      sessionCount: loaded.sessionCount + 1,
    );
    unawaited(_repo.save(next));
    return next;
  }

  Future<void> update(AppSettings settings) async {
    await _repo.save(settings);
    state = settings;
  }

  Future<void> completeOnboarding() async {
    await update(state.copyWith(onboardingDone: true));
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    await update(state.copyWith(themeMode: mode));
  }

  Future<void> setLocaleCode(String localeCode) async {
    await update(state.copyWith(localeCode: localeCode));
  }

  Future<void> setUnits(UnitSystem units) async {
    await update(state.copyWith(units: units));
  }

  Future<void> setSyncEnabled(bool enabled) async {
    await update(state.copyWith(syncEnabled: enabled));
  }

  Future<void> setImportConsentGiven(bool given) async {
    await update(state.copyWith(importConsentGiven: given));
  }

  Future<void> setAdsPrePromptShown(bool shown) async {
    await update(state.copyWith(adsPrePromptShown: shown));
  }
}
