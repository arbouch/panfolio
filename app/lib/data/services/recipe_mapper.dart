import 'package:uuid/uuid.dart';

import '../../domain/entities/recipe.dart';
import '../../domain/services/recipe_parser.dart';
import '../parsers/ingredient_parser.dart';

class RecipeMapper {
  final IngredientParser _ingredientParser;
  final Uuid _uuid;

  RecipeMapper({IngredientParser? ingredientParser, Uuid? uuid})
    : _ingredientParser = ingredientParser ?? IngredientParser(),
      _uuid = uuid ?? const Uuid();

  Recipe fromParsed(ParsedRecipe parsed) {
    final now = DateTime.now();
    final title = parsed.title?.trim();
    final total =
        parsed.totalMinutes ??
        ((parsed.prepMinutes ?? 0) + (parsed.cookMinutes ?? 0) == 0
            ? null
            : (parsed.prepMinutes ?? 0) + (parsed.cookMinutes ?? 0));
    return Recipe(
      id: _uuid.v4(),
      title: (title == null || title.isEmpty) ? 'Untitled recipe' : title,
      description: _clean(parsed.description),
      author: _clean(parsed.author),
      sourceUrl: _clean(parsed.sourceUrl),
      imageUrl: parsed.images.isEmpty ? null : parsed.images.first,
      servings: parsed.servings,
      prepMinutes: parsed.prepMinutes,
      cookMinutes: parsed.cookMinutes,
      totalMinutes: total,
      calories: _parseNutrient(parsed.nutrition['calories']),
      proteinGrams: _parseNutrient(parsed.nutrition['protein']),
      carbsGrams: _parseNutrient(parsed.nutrition['carbs']),
      fatGrams: _parseNutrient(parsed.nutrition['fat']),
      ingredients: parsed.ingredients
          .where((e) => e.trim().isNotEmpty)
          .map(parseIngredientLine)
          .toList(),
      instructions: parsed.instructions
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      categories: parsed.categories
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      tags: parsed.tags
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      createdAt: now,
      updatedAt: now,
    );
  }

  RecipeIngredient parseIngredientLine(String line) {
    final parsed = _ingredientParser.parse(line);
    return RecipeIngredient(
      rawLine: line,
      name: parsed.name.isEmpty ? line.trim() : parsed.name,
      quantity: parsed.quantity,
      quantityMax: parsed.quantityMax,
      unit: parsed.unit,
      note: parsed.preparationNote,
    );
  }

  String? _clean(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  double? _parseNutrient(String? value) {
    if (value == null) return null;
    final match = RegExp(r'(\d+(?:[.,]\d+)?)').firstMatch(value);
    if (match == null) return null;
    return double.tryParse(match.group(1)!.replaceAll(',', '.'));
  }
}
