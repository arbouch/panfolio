import 'recipe_parser.dart';

abstract class RecipeCleanupService {
  Future<ParsedRecipe> cleanup(ParsedRecipe recipe);
}
