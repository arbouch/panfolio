import 'package:flutter_test/flutter_test.dart';
import 'package:panfolio/data/parsers/heuristic_html_parser.dart';
import 'package:panfolio/domain/services/recipe_text_parser.dart';

void main() {
  group('RecipeTextParser section boundaries', () {
    final parser = RecipeTextParser();

    test('separates an inline preparation method from ingredients', () {
      final parsed = parser.parse(
        'Creamy potatoes\n'
        '400 g potatoes\n'
        '500 ml milk\n'
        'Preparation Method: 1/ Slice the potatoes. 2/ Mix in the milk.',
      );

      expect(parsed.title, 'Creamy potatoes');
      expect(parsed.ingredients, ['400 g potatoes', '500 ml milk']);
      expect(parsed.instructions, ['Slice the potatoes.', 'Mix in the milk.']);
    });

    test('treats method paragraphs after ingredients as instructions', () {
      final parsed = parser.parse(
        'Salmon rillettes\n'
        'Ingredients:\n'
        '200g salmon\n'
        '1/2 cup mayonnaise\n'
        'Start by slowly poaching your salmon in stock until cooked. '
        'Set aside to cool.\n'
        'Using a spoon, mix everything in a large bowl. Check the seasoning.',
      );

      expect(parsed.ingredients, ['200g salmon', '1/2 cup mayonnaise']);
      expect(parsed.instructions, hasLength(2));
    });

    test('drops embedded page JSON from recipe fields', () {
      final json =
          '{"webapp":{"props":{"pageProps":{"DEFAULT_SCOPE__":'
          '{"payload":"${'a' * 500}"}}}}';
      final parsed = parser.parse(
        'Creamy potatoes\n'
        'Ingredients: potatoes 400 g milk 500 ml\n'
        'Instructions: boil and serve.\n'
        '$json',
      );

      expect(parsed.instructions, ['boil and serve.']);
      expect(parsed.instructions.join(' '), isNot(contains('webapp')));
    });
  });

  group('HeuristicHtmlParser', () {
    final parser = HeuristicHtmlParser();

    test('ignores script payloads and parses visible recipe text', () async {
      final html =
          '<html><head><title>Creamy potatoes</title></head><body>'
          '<h1>Creamy potatoes</h1>'
          '<p>Ingredients</p>'
          '<ul><li>400 g potatoes</li><li>500 ml milk</li></ul>'
          '<p>Preparation Method: 1/ Slice the potatoes. '
          '2/ Mix in the milk.</p>'
          '<script type="application/json" '
          'id="__UNIVERSAL_DATA_FOR_REHYDRATION__">'
          '{"webapp":{"props":{"DEFAULT_SCOPE__":'
          '{"payload":"${'a' * 500}"}}}}'
          '</script>'
          '</body></html>';

      final parsed = await parser.parse('https://example.com/post', html);

      expect(parsed.title, 'Creamy potatoes');
      expect(parsed.ingredients, ['400 g potatoes', '500 ml milk']);
      expect(parsed.instructions, ['Slice the potatoes.', 'Mix in the milk.']);
      expect(parsed.instructions.join(' '), isNot(contains('webapp')));
    });
  });
}
