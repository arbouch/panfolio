import 'package:panfolio/domain/services/recipe_parser.dart';
import 'package:panfolio/domain/services/recipe_cleanup_service.dart';

class NoCleanupService implements RecipeCleanupService {
  @override
  Future<ParsedRecipe> cleanup(ParsedRecipe recipe) async => recipe;
}
