import '../../data/parsers/unit_converter.dart';
import '../../domain/entities/app_settings.dart';

class DisplayQuantity {
  final double? quantity;
  final String? unit;

  const DisplayQuantity({required this.quantity, required this.unit});
}

DisplayQuantity convertForDisplay(
  double? quantity,
  String? unit,
  UnitSystem system,
) {
  if (quantity == null || unit == null || unit.trim().isEmpty) {
    return DisplayQuantity(quantity: quantity, unit: unit);
  }

  const imperialVolume = {
    'cup',
    'cups',
    'tbsp',
    'tablespoon',
    'tablespoons',
    'tsp',
    'teaspoon',
    'teaspoons',
  };
  const imperialWeight = {
    'oz',
    'ounce',
    'ounces',
    'lb',
    'lbs',
    'pound',
    'pounds',
  };
  const metricVolume = {
    'ml',
    'milliliter',
    'milliliters',
    'l',
    'liter',
    'liters',
  };
  const metricWeight = {'g', 'gram', 'grams', 'kg', 'kilogram', 'kilograms'};

  final converter = UnitConverter();
  final normalized = unit.toLowerCase().trim();

  if (system == UnitSystem.metric) {
    if (imperialVolume.contains(normalized)) {
      final ml = converter.convert(quantity, normalized, 'ml');
      if (ml != null) {
        if (ml >= 1000) {
          return DisplayQuantity(quantity: ml / 1000, unit: 'l');
        }
        return DisplayQuantity(quantity: ml, unit: 'ml');
      }
    } else if (imperialWeight.contains(normalized)) {
      final grams = converter.convert(quantity, normalized, 'g');
      if (grams != null) {
        if (grams >= 1000) {
          return DisplayQuantity(quantity: grams / 1000, unit: 'kg');
        }
        return DisplayQuantity(quantity: grams, unit: 'g');
      }
    }
  } else {
    if (metricVolume.contains(normalized)) {
      final ml = converter.convert(quantity, normalized, 'ml');
      if (ml != null) {
        if (ml >= 60) {
          return DisplayQuantity(
            quantity: converter.convert(ml, 'ml', 'cup'),
            unit: 'cup',
          );
        }
        if (ml >= 15) {
          return DisplayQuantity(
            quantity: converter.convert(ml, 'ml', 'tbsp'),
            unit: 'tbsp',
          );
        }
        return DisplayQuantity(
          quantity: converter.convert(ml, 'ml', 'tsp'),
          unit: 'tsp',
        );
      }
    } else if (metricWeight.contains(normalized)) {
      final grams = converter.convert(quantity, normalized, 'g');
      if (grams != null) {
        if (grams >= 454) {
          return DisplayQuantity(
            quantity: converter.convert(grams, 'g', 'lb'),
            unit: 'lb',
          );
        }
        return DisplayQuantity(
          quantity: converter.convert(grams, 'g', 'oz'),
          unit: 'oz',
        );
      }
    }
  }

  return DisplayQuantity(quantity: quantity, unit: unit);
}
