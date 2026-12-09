import 'package:equatable/equatable.dart';

abstract class RecipeParser {
  bool canParse(String url, String html);
  Future<ParsedRecipe> parse(String url, String html);
}

class ParsedRecipe extends Equatable {
  final String? title;
  final String? description;
  final String? author;
  final String sourceUrl;
  final List<String> images;
  final List<String> ingredients;
  final List<String> instructions;
  final int? prepMinutes;
  final int? cookMinutes;
  final int? totalMinutes;
  final int? servings;
  final List<String> categories;
  final List<String> tags;
  final Map<String, String> nutrition;
  final String? rawJsonLd;

  const ParsedRecipe({
    this.title,
    this.description,
    this.author,
    required this.sourceUrl,
    this.images = const [],
    this.ingredients = const [],
    this.instructions = const [],
    this.prepMinutes,
    this.cookMinutes,
    this.totalMinutes,
    this.servings,
    this.categories = const [],
    this.tags = const [],
    this.nutrition = const {},
    this.rawJsonLd,
  });

  @override
  List<Object?> get props => [
    title,
    description,
    author,
    sourceUrl,
    images,
    ingredients,
    instructions,
  ];
}
