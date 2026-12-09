import '../entities/meal_plan.dart';
import '../entities/recipe.dart';
import 'nutrition_calculator.dart';

class MealNutritionCalculator {
  final NutritionCalculator _calculator;

  MealNutritionCalculator({NutritionCalculator? calculator})
    : _calculator = calculator ?? NutritionCalculator();

  NutritionEstimate recipePerServing(Recipe recipe) {
    if (recipe.hasCustomNutrition) {
      return NutritionEstimate(
        calories: recipe.calories ?? 0,
        proteinGrams: recipe.proteinGrams ?? 0,
        carbsGrams: recipe.carbsGrams ?? 0,
        fatGrams: recipe.fatGrams ?? 0,
      );
    }
    return _calculator.estimatePerServing(recipe);
  }

  NutritionEstimate forEntry(Recipe recipe, MealPlanEntry entry) {
    return recipePerServing(
      recipe,
    ).scaled((entry.servingsOverride ?? 1).toDouble());
  }

  NutritionEstimate forEntries(
    List<MealPlanEntry> entries,
    Map<String, Recipe> recipes,
  ) {
    var total = NutritionEstimate.zero;
    for (final entry in entries) {
      final recipe = recipes[entry.recipeId];
      if (recipe == null) continue;
      final nutrition = forEntry(recipe, entry);
      total = NutritionEstimate(
        calories: total.calories + nutrition.calories,
        proteinGrams: total.proteinGrams + nutrition.proteinGrams,
        carbsGrams: total.carbsGrams + nutrition.carbsGrams,
        fatGrams: total.fatGrams + nutrition.fatGrams,
      );
    }
    return total;
  }

  NutritionEstimate forDay(
    DateTime date,
    List<MealPlanEntry> entries,
    Map<String, Recipe> recipes,
  ) {
    final dayEntries = entries.where((entry) {
      return entry.date.year == date.year &&
          entry.date.month == date.month &&
          entry.date.day == date.day;
    }).toList();
    return forEntries(dayEntries, recipes);
  }
}
