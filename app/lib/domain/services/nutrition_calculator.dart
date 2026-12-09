import '../entities/recipe.dart';

class NutritionEstimate {
  final double calories;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;

  const NutritionEstimate({
    required this.calories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
  });

  static const NutritionEstimate zero = NutritionEstimate(
    calories: 0,
    proteinGrams: 0,
    carbsGrams: 0,
    fatGrams: 0,
  );

  bool get hasData =>
      calories > 0 || proteinGrams > 0 || carbsGrams > 0 || fatGrams > 0;

  NutritionEstimate scaled(double factor) {
    return NutritionEstimate(
      calories: calories * factor,
      proteinGrams: proteinGrams * factor,
      carbsGrams: carbsGrams * factor,
      fatGrams: fatGrams * factor,
    );
  }
}

class NutritionCalculator {
  static const Map<String, double> _volumeToMl = {
    'tsp': 4.92892,
    'teaspoon': 4.92892,
    'teaspoons': 4.92892,
    'tbsp': 14.7868,
    'tablespoon': 14.7868,
    'tablespoons': 14.7868,
    'cup': 236.588,
    'cups': 236.588,
    'ml': 1.0,
    'milliliter': 1.0,
    'milliliters': 1.0,
    'l': 1000.0,
    'liter': 1000.0,
    'liters': 1000.0,
  };

  static const Map<String, double> _weightToGrams = {
    'g': 1.0,
    'gram': 1.0,
    'grams': 1.0,
    'kg': 1000.0,
    'kilogram': 1000.0,
    'kilograms': 1000.0,
    'oz': 28.3495,
    'ounce': 28.3495,
    'ounces': 28.3495,
    'lb': 453.592,
    'lbs': 453.592,
    'pound': 453.592,
    'pounds': 453.592,
  };

  static const List<_Food> _foods = [
    _Food('chicken breast', 165, 31, 0, 3.6, pieceGrams: 174),
    _Food('chicken thigh', 209, 26, 0, 10.9, pieceGrams: 90),
    _Food('ground chicken', 189, 27, 0, 7.4),
    _Food('chicken stock', 4, 0.6, 0.4, 0.2),
    _Food('chicken broth', 4, 0.6, 0.4, 0.2),
    _Food('chicken', 189, 27, 0, 7.4, pieceGrams: 200),
    _Food('ground beef', 250, 26, 0, 15),
    _Food('beef stock', 4, 0.6, 0.4, 0.2),
    _Food('beef broth', 4, 0.6, 0.4, 0.2),
    _Food('beef', 250, 26, 0, 15),
    _Food('steak', 271, 25, 0, 19),
    _Food('pork', 242, 27, 0, 14),
    _Food('bacon', 541, 37, 1.4, 42, pieceGrams: 12),
    _Food('sausage', 301, 12, 2, 27, pieceGrams: 70),
    _Food('ham', 145, 21, 1.5, 6, pieceGrams: 30),
    _Food('lamb', 294, 25, 0, 21),
    _Food('turkey', 189, 29, 0, 7),
    _Food('salmon', 208, 20, 0, 13, pieceGrams: 170),
    _Food('tuna', 132, 28, 0, 1),
    _Food('shrimp', 99, 24, 0.2, 0.3, pieceGrams: 8),
    _Food('prawn', 99, 24, 0.2, 0.3, pieceGrams: 8),
    _Food('cod', 82, 18, 0, 0.7, pieceGrams: 150),
    _Food('tilapia', 96, 20, 0, 1.7, pieceGrams: 150),
    _Food('fish', 96, 20, 0, 1.5),
    _Food('seafood', 96, 20, 0, 1.5),
    _Food('eggplant', 25, 1, 6, 0.2, pieceGrams: 250),
    _Food('egg', 155, 13, 1.1, 11, pieceGrams: 50),
    _Food('tofu', 76, 8, 1.9, 4.8, pieceGrams: 100),
    _Food('coconut milk', 230, 2.3, 5.5, 24, pieceGrams: 400),
    _Food('almond milk', 17, 0.6, 0.6, 1.2, density: 1.0),
    _Food('oat milk', 45, 1, 6.6, 1.5, density: 1.0),
    _Food('soy milk', 33, 3.3, 1.7, 1.8, density: 1.0),
    _Food('buttermilk', 40, 3.3, 4.8, 0.9, density: 1.03),
    _Food('milk', 42, 3.4, 5, 1, density: 1.03),
    _Food('greek yogurt', 97, 9, 3.6, 5),
    _Food('yogurt', 59, 10, 3.6, 0.4),
    _Food('yoghurt', 59, 10, 3.6, 0.4),
    _Food('cream cheese', 342, 6, 4.1, 34),
    _Food('sour cream', 198, 2.4, 4.6, 19.4),
    _Food('heavy cream', 340, 2.1, 2.8, 36, density: 1.0),
    _Food('whipping cream', 340, 2.1, 2.8, 36, density: 1.0),
    _Food('parmesan', 431, 38, 4.1, 29, pieceGrams: 10),
    _Food('mozzarella', 280, 28, 3.1, 17, pieceGrams: 28),
    _Food('cheese', 402, 25, 1.3, 33, density: 0.48, pieceGrams: 20),
    _Food('peanut butter', 588, 25, 20, 50, density: 1.08),
    _Food('butter', 717, 0.9, 0.1, 81, density: 0.91, pieceGrams: 14),
    _Food('olive oil', 884, 0, 0, 100, density: 0.92),
    _Food('sesame oil', 884, 0, 0, 100, density: 0.92),
    _Food('coconut oil', 892, 0, 0, 99, density: 0.92),
    _Food('oil', 884, 0, 0, 100, density: 0.92),
    _Food('flour', 364, 10, 76, 1, density: 0.53),
    _Food('bread crumbs', 395, 13, 72, 5, density: 0.45),
    _Food('breadcrumb', 395, 13, 72, 5, density: 0.45),
    _Food('sugar', 387, 0, 100, 0, density: 0.85),
    _Food('honey', 304, 0.3, 82, 0, density: 1.42),
    _Food('maple syrup', 260, 0, 67, 0, density: 1.37),
    _Food('syrup', 260, 0, 67, 0, density: 1.37),
    _Food('rice', 365, 7, 80, 0.7, density: 0.78),
    _Food('pasta', 371, 13, 75, 1.5, density: 0.42),
    _Food('spaghetti', 371, 13, 75, 1.5, density: 0.42),
    _Food('macaroni', 371, 13, 75, 1.5, density: 0.42),
    _Food('noodle', 384, 14, 71, 2, density: 0.45),
    _Food('couscous', 376, 13, 77, 0.6, density: 0.72),
    _Food('quinoa', 368, 14, 64, 6, density: 0.75),
    _Food('oats', 389, 17, 66, 7, density: 0.39),
    _Food('cereal', 379, 8, 84, 3),
    _Food('granola', 471, 10, 64, 20, density: 0.45),
    _Food('lentil', 352, 25, 63, 1.1, density: 0.85),
    _Food('chickpea', 364, 19, 61, 6, density: 0.8),
    _Food('canned bean', 82, 5, 14, 0.4),
    _Food('green bean', 31, 1.8, 7, 0.2),
    _Food('bean', 347, 21, 63, 1.2, density: 0.75),
    _Food('canned tomato', 32, 1.6, 7, 0.3, pieceGrams: 400),
    _Food('tomato paste', 82, 4.3, 19, 0.5, density: 1.1),
    _Food('tomato sauce', 24, 1.6, 4, 0.5, density: 1.05),
    _Food('pasta sauce', 24, 1.6, 4, 0.5, density: 1.05),
    _Food('tomato', 18, 0.9, 3.9, 0.2, pieceGrams: 120),
    _Food('sweet potato', 86, 1.6, 20, 0.1, pieceGrams: 200),
    _Food('potato', 77, 2, 17, 0.1, pieceGrams: 170),
    _Food('onion powder', 341, 10, 79, 1, density: 0.5),
    _Food('onion', 40, 1.1, 9, 0.1, pieceGrams: 150),
    _Food('shallot', 72, 2.5, 17, 0.1, pieceGrams: 40),
    _Food('garlic powder', 331, 16.6, 73, 0.7, density: 0.5),
    _Food('garlic', 149, 6.4, 33, 0.5, pieceGrams: 3),
    _Food('ginger', 80, 1.8, 18, 0.8, pieceGrams: 5),
    _Food('carrot', 41, 0.9, 10, 0.2, pieceGrams: 60),
    _Food('celery', 16, 0.7, 3, 0.2, pieceGrams: 40),
    _Food('cucumber', 15, 0.7, 3.6, 0.1, pieceGrams: 200),
    _Food('zucchini', 17, 1.2, 3.1, 0.3, pieceGrams: 200),
    _Food('broccoli', 34, 2.8, 7, 0.4),
    _Food('cauliflower', 25, 1.9, 5, 0.3),
    _Food('mushroom', 22, 3.1, 3.3, 0.3, pieceGrams: 15),
    _Food('spinach', 23, 2.9, 3.6, 0.4, density: 0.12, pieceGrams: 300),
    _Food('lettuce', 15, 1.4, 2.9, 0.2, density: 0.1),
    _Food('kale', 49, 4.3, 9, 0.9, density: 0.1),
    _Food('arugula', 25, 2.6, 3.7, 0.7, density: 0.1),
    _Food('cabbage', 25, 1.3, 6, 0.1),
    _Food('peas', 81, 5.4, 14, 0.4),
    _Food('asparagus', 20, 2.2, 3.9, 0.1),
    _Food('avocado', 160, 2, 9, 15, pieceGrams: 150),
    _Food('watermelon', 30, 0.6, 8, 0.2, density: 0.65),
    _Food('bell pepper', 31, 1, 6, 0.3, pieceGrams: 120),
    _Food('red pepper', 31, 1, 6, 0.3, pieceGrams: 120),
    _Food('green pepper', 20, 0.9, 4.6, 0.2, pieceGrams: 120),
    _Food('jalapeno', 29, 0.9, 6.5, 0.4, pieceGrams: 15),
    _Food('chili powder', 282, 13.5, 50, 14, density: 0.5),
    _Food('chili', 40, 1.9, 8.8, 0.4, pieceGrams: 45),
    _Food('lemon', 29, 1.1, 9, 0.3, pieceGrams: 100),
    _Food('lime', 30, 0.7, 11, 0.2, pieceGrams: 67),
    _Food('orange', 47, 0.9, 12, 0.1, pieceGrams: 131),
    _Food('apple', 52, 0.3, 14, 0.2, pieceGrams: 182),
    _Food('banana', 89, 1.1, 23, 0.3, pieceGrams: 118),
    _Food('blueberry', 57, 0.7, 14, 0.3, density: 0.65),
    _Food('strawberry', 32, 0.7, 7.7, 0.3, density: 0.6),
    _Food('raspberry', 52, 1.2, 12, 0.7, density: 0.55),
    _Food('berry', 57, 0.7, 14, 0.3, density: 0.6),
    _Food('grape', 69, 0.7, 18, 0.2, density: 0.65),
    _Food('mango', 60, 0.8, 15, 0.4, pieceGrams: 200),
    _Food('pineapple', 50, 0.5, 13, 0.1),
    _Food('bread', 265, 9, 49, 3.2, pieceGrams: 30),
    _Food('tortilla', 306, 8, 49, 8, pieceGrams: 45),
    _Food('bagel', 257, 10, 50, 1.6, pieceGrams: 100),
    _Food('soy sauce', 53, 8, 5, 0.6, density: 1.2),
    _Food('vinegar', 21, 0, 0.9, 0, density: 1.01),
    _Food('ketchup', 101, 1, 26, 0.1, density: 1.15),
    _Food('mustard', 66, 4, 5, 3.4, density: 1.05),
    _Food('mayonnaise', 680, 1, 0.6, 75, density: 0.95),
    _Food('mayo', 680, 1, 0.6, 75, density: 0.95),
    _Food('salsa', 36, 1.5, 7, 0.2, density: 1.05),
    _Food('stock', 4, 0.6, 0.4, 0.2, density: 1.0),
    _Food('broth', 4, 0.6, 0.4, 0.2, density: 1.0),
    _Food('chocolate', 546, 4.9, 61, 31),
    _Food('cocoa', 228, 19.6, 57.9, 13.7, density: 0.42),
    _Food('cornstarch', 381, 0.3, 91, 0.1, density: 0.6),
    _Food('corn', 86, 3.3, 19, 1.4),
    _Food('nutmeg', 525, 5.8, 49, 36, density: 0.5),
    _Food('almond', 579, 21, 22, 50, density: 0.6),
    _Food('walnut', 654, 15, 14, 65, density: 0.6),
    _Food('nut', 607, 20, 21, 54, density: 0.6),
    _Food('raisin', 299, 3.1, 79, 0.5, density: 0.6),
    _Food('salt', 0, 0, 0, 0, density: 1.2),
    _Food('black pepper', 251, 10, 64, 3.3, density: 0.5),
    _Food('white pepper', 296, 10, 69, 2.1, density: 0.5),
    _Food('pepper', 251, 10, 64, 3.3, density: 0.5),
    _Food('paprika', 282, 14, 54, 13, density: 0.5),
    _Food('cinnamon', 247, 4, 81, 1.2, density: 0.55),
    _Food('cumin', 375, 18, 44, 22, density: 0.45),
    _Food('turmeric', 312, 9.7, 67, 3.3, density: 0.55),
    _Food('oregano', 265, 9, 69, 4.3, density: 0.3),
    _Food('thyme', 101, 5.6, 24, 1.7, density: 0.3),
    _Food('rosemary', 131, 3.3, 21, 5.9, density: 0.3),
    _Food('basil', 23, 3.2, 2.7, 0.6, density: 0.1),
    _Food('parsley', 36, 3, 6.3, 0.8, density: 0.1),
    _Food('cilantro', 23, 2.1, 3.7, 0.5, density: 0.1),
    _Food('spice', 250, 10, 50, 10, density: 0.5),
    _Food('seasoning', 250, 10, 50, 10, density: 0.5),
    _Food('water', 0, 0, 0, 0, density: 1.0),
  ];

  NutritionEstimate estimateTotal(List<RecipeIngredient> ingredients) {
    var calories = 0.0;
    var protein = 0.0;
    var carbs = 0.0;
    var fat = 0.0;

    for (final ingredient in ingredients) {
      final food = _match(ingredient.name);
      if (food == null) continue;
      final grams = _grams(ingredient, food);
      if (grams == null) continue;
      final factor = grams / 100.0;
      calories += food.calories * factor;
      protein += food.protein * factor;
      carbs += food.carbs * factor;
      fat += food.fat * factor;
    }

    return NutritionEstimate(
      calories: calories,
      proteinGrams: protein,
      carbsGrams: carbs,
      fatGrams: fat,
    );
  }

  NutritionEstimate estimatePerServing(Recipe recipe) {
    final total = estimateTotal(recipe.ingredients);
    final servings = recipe.servings;
    if (servings != null && servings > 0) {
      return total.scaled(1 / servings);
    }
    return total;
  }

  _Food? _match(String name) {
    final normalized = name.toLowerCase();
    for (final food in _foods) {
      if (normalized.contains(food.keyword)) return food;
    }
    return null;
  }

  double? _grams(RecipeIngredient ingredient, _Food food) {
    final quantity = ingredient.quantity;
    if (quantity == null || quantity <= 0) return null;
    final unit = ingredient.unit?.toLowerCase().trim();

    if (unit == null || unit.isEmpty) {
      return quantity * (food.pieceGrams ?? 100);
    }

    final weight = _weightToGrams[unit];
    if (weight != null) return quantity * weight;

    final volume = _volumeToMl[unit];
    if (volume != null) {
      return quantity * volume * food.density;
    }

    switch (unit) {
      case 'clove':
      case 'cloves':
        return quantity * 3;
      case 'slice':
      case 'slices':
        return quantity * (food.pieceGrams ?? 30);
      case 'pinch':
        return quantity * 0.3;
      case 'dash':
        return quantity * 0.6;
      case 'piece':
      case 'pieces':
        return quantity * (food.pieceGrams ?? 100);
      default:
        return quantity * (food.pieceGrams ?? 100);
    }
  }
}

class _Food {
  final String keyword;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double density;
  final double? pieceGrams;

  const _Food(
    this.keyword,
    this.calories,
    this.protein,
    this.carbs,
    this.fat, {
    this.density = 1.0,
    this.pieceGrams,
  });
}
