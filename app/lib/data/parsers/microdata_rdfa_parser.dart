import '../../domain/services/recipe_parser.dart';
import 'package:html/parser.dart' as html_parser;

class MicrodataRdfaParser implements RecipeParser {
  @override
  bool canParse(String url, String html) {
    return html.contains('itemtype') && html.contains('Recipe');
  }

  @override
  Future<ParsedRecipe> parse(String url, String html) async {
    // Basic fallback - full microdata parsing can be expanded
    final doc = html_parser.parse(html);
    String? title;
    final titleEl = doc.querySelector('[itemprop="name"]');
    if (titleEl != null) title = titleEl.text.trim();
    return ParsedRecipe(title: title, sourceUrl: url);
  }
}
