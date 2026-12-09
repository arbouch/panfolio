import '../entities/meal_plan.dart';

export '../entities/meal_plan.dart';

abstract class MealPlanRepository {
  List<MealPlanEntry> getAll();
  Future<void> save(MealPlanEntry entry);
  Future<void> delete(String id);
  Future<void> replaceAll(List<MealPlanEntry> entries);
}
