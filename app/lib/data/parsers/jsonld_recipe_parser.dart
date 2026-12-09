import 'dart:convert';
import 'package:html/parser.dart' as html_parser;
import '../../domain/services/recipe_parser.dart';

class JsonLdRecipeParser implements RecipeParser {
  @override
  bool canParse(String url, String html) {
    return html.contains('ld+json');
  }

  @override
  Future<ParsedRecipe> parse(String url, String html) async {
    final document = html_parser.parse(html);
    final scripts = document.getElementsByTagName('script');
    for (final script in scripts) {
      try {
        final type = (script.attributes['type'] ?? '').toString();
        if (!type.contains('ld+json')) continue;
        String content = script.innerHtml;
        if (content.trim().isEmpty) {
          content = script.text;
        }
        content = content.trim();
        if (content.isEmpty) continue;
        // Try direct parse
        dynamic data;
        try {
          data = jsonDecode(content);
        } catch (e) {
          // try to extract JSON object
          final start = content.indexOf('{');
          final end = content.lastIndexOf('}');
          if (start >= 0 && end > start) {
            data = jsonDecode(content.substring(start, end + 1));
          } else {
            continue;
          }
        }
        Map<String, dynamic>? recipe;
        if (data is Map) {
          if (_isRecipe(data)) {
            recipe = Map<String, dynamic>.from(data);
          } else if (data['@graph'] is List) {
            for (final item in data['@graph']) {
              if (item is Map && _isRecipe(item)) {
                recipe = Map<String, dynamic>.from(item);
                break;
              }
            }
          } else if (data['mainEntity'] is Map &&
              _isRecipe(data['mainEntity'])) {
            recipe = Map<String, dynamic>.from(data['mainEntity']);
          }
        } else if (data is List) {
          for (final item in data) {
            if (item is Map && _isRecipe(item)) {
              recipe = Map<String, dynamic>.from(item);
              break;
            }
          }
        }
        if (recipe != null) {
          return ParsedRecipe(
            title: recipe['name']?.toString(),
            description: recipe['description']?.toString(),
            author: _extractAuthor(recipe['author']),
            sourceUrl: url,
            images: _extractImages(recipe['image']),
            ingredients: _extractList(recipe['recipeIngredient']),
            instructions: _extractInstructions(recipe['recipeInstructions']),
            prepMinutes: _parseTime(recipe['prepTime']),
            cookMinutes: _parseTime(recipe['cookTime']),
            totalMinutes: _parseTime(recipe['totalTime']),
            servings: _parseServings(recipe['recipeYield']),
            categories: _extractList(recipe['recipeCategory']),
            nutrition: _extractNutrition(recipe['nutrition']),
          );
        }
      } catch (e) {
        continue;
      }
    }
    return ParsedRecipe(sourceUrl: url);
  }

  bool _isRecipe(Map data) {
    final t = data['@type'];
    if (t == 'Recipe') return true;
    if (t is String && t.contains('Recipe')) return true;
    if (t is List) {
      for (final x in t) {
        if (x == 'Recipe' || x.toString().contains('Recipe')) return true;
      }
    }
    return false;
  }

  String? _extractAuthor(dynamic author) {
    if (author == null) return null;
    if (author is String) return author;
    if (author is Map) return author['name']?.toString();
    if (author is List && author.isNotEmpty) {
      return _extractAuthor(author.first);
    }
    return null;
  }

  List<String> _extractImages(dynamic image) {
    if (image == null) return [];
    if (image is String) return [image];
    if (image is List) {
      final res = <String>[];
      for (final e in image) {
        if (e is String && e.isNotEmpty) {
          res.add(e);
        } else if (e is Map) {
          final u = e['url'] ?? e['contentUrl'];
          if (u != null && u.toString().isNotEmpty) res.add(u.toString());
        }
      }
      return res;
    }
    if (image is Map) {
      final u = image['url'] ?? image['contentUrl'];
      if (u != null && u.toString().isNotEmpty) return [u.toString()];
    }
    return [];
  }

  List<String> _extractList(dynamic list) {
    if (list == null) return [];
    if (list is String) return [list];
    if (list is List) {
      return list
          .map((e) => e?.toString() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [];
  }

  List<String> _extractInstructions(dynamic instructions) {
    if (instructions == null) return [];
    if (instructions is String) return [instructions];
    if (instructions is List) {
      final result = <String>[];
      for (final item in instructions) {
        if (item is String) {
          result.add(item);
        } else if (item is Map) {
          if (item['text'] != null) {
            result.add(item['text'].toString());
          } else if (item['name'] != null && item['itemListElement'] == null) {
            result.add(item['name'].toString());
          } else if (item['itemListElement'] is List) {
            for (final el in item['itemListElement']) {
              if (el is Map && el['text'] != null) {
                result.add(el['text'].toString());
              } else if (el is String) {
                result.add(el);
              }
            }
          }
        }
      }
      return result;
    }
    if (instructions is Map && instructions['itemListElement'] is List) {
      final result = <String>[];
      for (final el in instructions['itemListElement']) {
        if (el is Map && el['text'] != null) {
          result.add(el['text'].toString());
        } else if (el is String) {
          result.add(el);
        }
      }
      return result;
    }
    return [];
  }

  int? _parseTime(dynamic time) {
    if (time == null) return null;
    final str = time.toString();
    if (str.startsWith('PT')) {
      final hourMatch = RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?').firstMatch(str);
      final hours = int.tryParse(hourMatch?.group(1) ?? '0') ?? 0;
      final mins = int.tryParse(hourMatch?.group(2) ?? '0') ?? 0;
      if (hours > 0 || mins > 0) return hours * 60 + mins;
      return null;
    }
    final m = RegExp(r'(\d+)').firstMatch(str);
    if (m != null) return int.tryParse(m.group(1)!);
    return null;
  }

  Map<String, String> _extractNutrition(dynamic nutrition) {
    if (nutrition == null) return const {};
    dynamic value = nutrition;
    if (value is List && value.isNotEmpty) value = value.first;
    if (value is! Map) return const {};

    String? read(List<String> keys) {
      for (final key in keys) {
        final field = value[key];
        if (field != null && field.toString().trim().isNotEmpty) {
          return field.toString().trim();
        }
      }
      return null;
    }

    final calories = read(['calories', 'energy']);
    final protein = read(['proteinContent', 'protein']);
    final carbs = read(['carbohydrateContent', 'carbohydrates', 'carbs']);
    final fat = read(['fatContent', 'fat']);
    return {
      if (calories != null) 'calories': calories,
      if (protein != null) 'protein': protein,
      if (carbs != null) 'carbs': carbs,
      if (fat != null) 'fat': fat,
    };
  }

  int? _parseServings(dynamic yield) {
    if (yield == null) return null;
    if (yield is int) return yield;
    if (yield is String) {
      final match = RegExp(r'(\d+)').firstMatch(yield);
      if (match != null) return int.tryParse(match.group(1)!);
    }
    if (yield is List && yield.isNotEmpty) return _parseServings(yield.first);
    return null;
  }
}
