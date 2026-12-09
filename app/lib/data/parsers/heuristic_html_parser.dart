import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../../domain/services/recipe_parser.dart';
import '../../domain/services/recipe_text_parser.dart';

class HeuristicHtmlParser implements RecipeParser {
  final RecipeTextParser _textParser = RecipeTextParser();

  @override
  bool canParse(String url, String html) {
    return html.isNotEmpty;
  }

  @override
  Future<ParsedRecipe> parse(String url, String html) async {
    final document = html_parser.parse(html);
    for (final element in document.querySelectorAll(
      'script, style, noscript, template, svg, iframe',
    )) {
      element.remove();
    }
    var title = _firstText(document, [
      'h1.recipe-title',
      '[itemprop="name"]',
      '.recipe-title',
      'h1',
      'meta[property="og:title"]',
      'title',
    ]);
    var ingredients = _collect(document, [
      '[itemprop="recipeIngredient"]',
      '[itemprop="ingredients"]',
      '[class*="recipe-ingredient"]',
      '[class*="ingredients"] li',
      '[class*="ingredient"] li',
      'ul.ingredients > li',
      'ol.ingredients > li',
      '.ingredients li',
      '.recipe-ingredients li',
    ]);
    var instructions = _collect(document, [
      '[itemprop="recipeInstructions"]',
      '[class*="recipe-instructions"] li',
      '[class*="instructions"] li',
      '[class*="directions"] li',
      '[class*="instruction"] li',
      '[class*="direction"] li',
      '[class*="method"] li',
      '.instructions li',
      '.directions li',
      '.method li',
    ]);

    if (ingredients.isEmpty && instructions.isEmpty) {
      final bodyText = _visibleText(document.body);
      if (bodyText.isNotEmpty) {
        final parsed = _textParser.parse(bodyText, sourceUrl: url);
        title = _firstNonEmpty([title, parsed.title]);
        ingredients = parsed.ingredients;
        instructions = parsed.instructions;
      }
    }

    if (ingredients.isEmpty && instructions.isEmpty) {
      return ParsedRecipe(sourceUrl: url);
    }

    final image =
        _meta(document, 'og:image') ?? _meta(document, 'twitter:image');
    return ParsedRecipe(
      title: title,
      sourceUrl: url,
      images: image == null ? const [] : [image],
      ingredients: ingredients,
      instructions: instructions,
    );
  }

  String _visibleText(Element? body) {
    if (body == null) return '';
    const blockTags = {
      'p',
      'div',
      'li',
      'ul',
      'ol',
      'h1',
      'h2',
      'h3',
      'h4',
      'h5',
      'h6',
      'section',
      'article',
      'tr',
    };
    final buffer = StringBuffer();
    void walk(Node node) {
      if (node is Text) {
        buffer.write(node.text);
        return;
      }
      if (node is! Element) return;
      final tag = node.localName;
      if (tag == 'br') {
        buffer.write('\n');
        return;
      }
      final isBlock = blockTags.contains(tag);
      if (isBlock && buffer.isNotEmpty) buffer.write('\n');
      for (final child in node.nodes) {
        walk(child);
      }
      if (isBlock) buffer.write('\n');
    }

    walk(body);
    return buffer.toString().trim();
  }

  String? _firstText(Document document, List<String> selectors) {
    for (final selector in selectors) {
      final element = document.querySelector(selector);
      if (element == null) continue;
      final text = _clean(element.attributes['content'] ?? element.text);
      if (text != null) return text;
    }
    return null;
  }

  List<String> _collect(Document document, List<String> selectors) {
    final seen = <String>{};
    final result = <String>[];
    for (final selector in selectors) {
      for (final element in document.querySelectorAll(selector)) {
        final listItems = element.querySelectorAll('li');
        if (listItems.isNotEmpty) {
          for (final item in listItems) {
            _add(item.text, seen, result);
          }
          continue;
        }
        final lines = element.text.split(RegExp(r'\r?\n'));
        for (final line in lines) {
          _add(line, seen, result);
        }
      }
    }
    return result;
  }

  void _add(String value, Set<String> seen, List<String> result) {
    final cleaned = _clean(value);
    if (cleaned == null || _isJunk(cleaned)) return;
    final key = cleaned.toLowerCase();
    if (!seen.add(key)) return;
    result.add(cleaned);
  }

  bool _isJunk(String value) {
    final lower = value.toLowerCase();
    if (value.length > 120 &&
        (lower.contains('__default_scope__') ||
            lower.contains('webapp.') ||
            lower.contains('for-rehydration'))) {
      return true;
    }
    if (value.length > 400 &&
        RegExp(r'"[A-Za-z0-9_ -]+"\s*:').hasMatch(value)) {
      return true;
    }
    return false;
  }

  String? _meta(Document document, String key) {
    for (final element in document.querySelectorAll('meta')) {
      final name =
          (element.attributes['property'] ?? element.attributes['name'] ?? '')
              .toLowerCase();
      if (name != key.toLowerCase()) continue;
      final content = _clean(element.attributes['content']);
      if (content != null) return content;
    }
    return null;
  }

  String? _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      final cleaned = _clean(value);
      if (cleaned != null) return cleaned;
    }
    return null;
  }

  String? _clean(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return html_parser.parseFragment(trimmed).text?.trim();
  }
}
