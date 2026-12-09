import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/data/parsers/unit_converter.dart';

void main() {
  group('UnitConverter', () {
    final converter = UnitConverter();

    test('scales quantities', () {
      final result = converter.scale(2.0, 4, 8);
      expect(result, 4.0);
    });

    test('converts volume units', () {
      final result = converter.convert(1.0, 'cup', 'tbsp');
      expect(result, closeTo(16.0, 0.1));
    });

    test('converts weight units', () {
      final result = converter.convert(1.0, 'lb', 'oz');
      expect(result, closeTo(16.0, 0.1));
    });

    test('converts volume to weight using ingredient density', () {
      final grams = converter.convert(
        1.0,
        'cup',
        'g',
        ingredientName: 'all-purpose flour',
      );
      expect(grams, closeTo(125.4, 1.0));
    });

    test('converts weight to volume using ingredient density', () {
      final cups = converter.convert(
        125.4,
        'g',
        'cup',
        ingredientName: 'flour',
      );
      expect(cups, closeTo(1.0, 0.02));
    });
  });
}
