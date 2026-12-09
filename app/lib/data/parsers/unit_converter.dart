class UnitConverter {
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

  static const Map<String, double> _density = {
    'flour': 0.53, // g/ml approx
    'all-purpose flour': 0.53,
    'sugar': 0.85,
    'granulated sugar': 0.85,
    'butter': 0.911,
    'oil': 0.92,
    'olive oil': 0.92,
    'water': 1.0,
    'milk': 1.03,
  };

  double? convert(
    double quantity,
    String fromUnit,
    String toUnit, {
    String? ingredientName,
  }) {
    fromUnit = fromUnit.toLowerCase();
    toUnit = toUnit.toLowerCase();

    if (fromUnit == toUnit) return quantity;

    // Volume to volume
    if (_volumeToMl.containsKey(fromUnit) && _volumeToMl.containsKey(toUnit)) {
      final ml = quantity * _volumeToMl[fromUnit]!;
      return ml / _volumeToMl[toUnit]!;
    }

    // Weight to weight
    if (_weightToGrams.containsKey(fromUnit) &&
        _weightToGrams.containsKey(toUnit)) {
      final g = quantity * _weightToGrams[fromUnit]!;
      return g / _weightToGrams[toUnit]!;
    }

    // Volume to weight or vice versa using density
    if (ingredientName != null) {
      final key = ingredientName.toLowerCase();
      double? density;
      for (final entry in _density.entries) {
        if (key.contains(entry.key)) {
          density = entry.value;
          break;
        }
      }
      if (density != null) {
        if (_volumeToMl.containsKey(fromUnit) &&
            _weightToGrams.containsKey(toUnit)) {
          final ml = quantity * _volumeToMl[fromUnit]!;
          final g = ml * density;
          return g / _weightToGrams[toUnit]!;
        } else if (_weightToGrams.containsKey(fromUnit) &&
            _volumeToMl.containsKey(toUnit)) {
          final g = quantity * _weightToGrams[fromUnit]!;
          final ml = g / density;
          return ml / _volumeToMl[toUnit]!;
        }
      }
    }

    return null;
  }

  double scale(double quantity, int originalServings, int targetServings) {
    if (originalServings <= 0) return quantity;
    return quantity * (targetServings / originalServings);
  }
}
