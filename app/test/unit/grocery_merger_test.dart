import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/data/services/grocery_merger.dart';

void main() {
  group('GroceryMerger', () {
    final merger = GroceryMerger();

    test('merges duplicate items', () {
      final items = [
        GroceryInput(
          name: 'Olive Oil',
          unit: 'tbsp',
          quantity: 2,
          source: 'r1',
        ),
        GroceryInput(
          name: 'olive oil',
          unit: 'tbsp',
          quantity: 1,
          source: 'r2',
        ),
      ];
      final merged = merger.merge(items);
      expect(merged.length, 1);
      expect(merged.first.quantity, 3.0);
      expect(merged.first.sources.length, 2);
    });

    test('normalizes scallions to green onions', () {
      expect(merger.normalize('Scallions'), 'green onions');
    });
  });
}
