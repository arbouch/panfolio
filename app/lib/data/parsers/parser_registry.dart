import '../../domain/services/recipe_parser.dart';
import 'jsonld_recipe_parser.dart';
import 'microdata_rdfa_parser.dart';
import 'heuristic_html_parser.dart';

class ParserRegistry {
  final List<RecipeParser> _parsers = [
    JsonLdRecipeParser(),
    MicrodataRdfaParser(),
    HeuristicHtmlParser(),
  ];

  final List<RecipeParser> _structuredParsers = [
    JsonLdRecipeParser(),
    MicrodataRdfaParser(),
  ];

  Future<ParsedRecipe> parse(String url, String html) async {
    return _firstRecipe(_parsers, url, html);
  }

  Future<ParsedRecipe> parseStructured(String url, String html) async {
    return _firstRecipe(_structuredParsers, url, html);
  }

  Future<ParsedRecipe> _firstRecipe(
    List<RecipeParser> parsers,
    String url,
    String html,
  ) async {
    for (final parser in parsers) {
      try {
        final result = await parser.parse(url, html);
        if (result.title != null || result.ingredients.isNotEmpty) {
          return result;
        }
      } catch (e) {
        continue;
      }
    }
    return ParsedRecipe(sourceUrl: url);
  }
}
