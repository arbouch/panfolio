import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/data/parsers/jsonld_recipe_parser.dart';
import 'dart:io';

void main() {
  group('JsonLdRecipeParser', () {
    final parser = JsonLdRecipeParser();

    test('parses basic JSON-LD recipe', () async {
      final html = await File(
        'test/fixtures/parsers/jsonld_basic.html',
      ).readAsString();
      final result = await parser.parse('https://example.com/recipe', html);
      expect(result.title, 'Classic Chocolate Chip Cookies');
      expect(result.author, 'Jane Baker');
      expect(result.ingredients.length, 3);
      expect(result.prepMinutes, 15);
      expect(result.cookMinutes, 10);
    });
  });
}
