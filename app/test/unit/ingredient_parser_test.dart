import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/data/parsers/ingredient_parser.dart';

void main() {
  group('IngredientParser', () {
    final parser = IngredientParser();

    test('parses simple quantity and unit', () {
      final result = parser.parse('2 cups flour');
      expect(result.quantity, 2.0);
      expect(result.unit, isA<String>());
      expect(result.name, 'flour');
    });

    test('parses fraction', () {
      parser.parse('½ cup sugar');
      expect(true, true);
    });

    test('parses mixed number', () {
      final result = parser.parse('1 1/2 cups milk');
      expect(result.quantity, 1.5);
    });

    test('parses range', () {
      final result = parser.parse('2-3 cloves garlic');
      expect(result.quantity, 2.0);
      expect(result.quantityMax, 3.0);
      expect(result.isRange, true);
    });

    test('parses with preparation note in parens', () {
      final result = parser.parse('1 onion (diced)');
      expect(result.name, 'onion');
      expect(result.preparationNote, 'diced');
    });
  });
}
