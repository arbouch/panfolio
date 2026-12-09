import 'recipe.dart';

class RecipeSummary {
  final String id;
  final String title;
  final String? description;
  final String? imageUrl;
  final int? totalMinutes;
  final int? cookMinutes;
  final int? prepMinutes;
  final int? servings;
  final double? calories;
  final bool isFavorite;
  final int cookedCount;
  final DateTime? lastCookedAt;
  final DateTime updatedAt;
  final List<String> categories;
  final List<String> tags;

  const RecipeSummary({
    required this.id,
    required this.title,
    this.description,
    this.imageUrl,
    this.totalMinutes,
    this.cookMinutes,
    this.prepMinutes,
    this.servings,
    this.calories,
    this.isFavorite = false,
    this.cookedCount = 0,
    this.lastCookedAt,
    required this.updatedAt,
    this.categories = const [],
    this.tags = const [],
  });

  Recipe toRecipe() {
    return Recipe(
      id: id,
      title: title,
      description: description,
      imageUrl: imageUrl,
      totalMinutes: totalMinutes,
      cookMinutes: cookMinutes,
      prepMinutes: prepMinutes,
      servings: servings,
      calories: calories,
      isFavorite: isFavorite,
      cookedCount: cookedCount,
      lastCookedAt: lastCookedAt,
      categories: categories,
      tags: tags,
      createdAt: updatedAt,
      updatedAt: updatedAt,
    );
  }

  factory RecipeSummary.fromRecipe(Recipe recipe) {
    return RecipeSummary(
      id: recipe.id,
      title: recipe.title,
      description: recipe.description,
      imageUrl: recipe.imageUrl,
      totalMinutes: recipe.totalMinutes,
      cookMinutes: recipe.cookMinutes,
      prepMinutes: recipe.prepMinutes,
      servings: recipe.servings,
      calories: recipe.calories,
      isFavorite: recipe.isFavorite,
      cookedCount: recipe.cookedCount,
      lastCookedAt: recipe.lastCookedAt,
      updatedAt: recipe.updatedAt,
      categories: recipe.categories,
      tags: recipe.tags,
    );
  }
}
