class RecipeIngredient {
  final String rawLine;
  final String name;
  final double? quantity;
  final double? quantityMax;
  final String? unit;
  final String? note;

  const RecipeIngredient({
    required this.rawLine,
    required this.name,
    this.quantity,
    this.quantityMax,
    this.unit,
    this.note,
  });

  RecipeIngredient copyWith({
    String? rawLine,
    String? name,
    double? quantity,
    double? quantityMax,
    String? unit,
    String? note,
  }) {
    return RecipeIngredient(
      rawLine: rawLine ?? this.rawLine,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      quantityMax: quantityMax ?? this.quantityMax,
      unit: unit ?? this.unit,
      note: note ?? this.note,
    );
  }

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    return RecipeIngredient(
      rawLine: json['rawLine'] as String? ?? '',
      name: json['name'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toDouble(),
      quantityMax: (json['quantityMax'] as num?)?.toDouble(),
      unit: json['unit'] as String?,
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'rawLine': rawLine,
      'name': name,
      'quantity': quantity,
      'quantityMax': quantityMax,
      'unit': unit,
      'note': note,
    };
  }
}

class Recipe {
  final String id;
  final String title;
  final String? description;
  final String? author;
  final String? sourceUrl;
  final String? imageUrl;
  final int? servings;
  final int? prepMinutes;
  final int? cookMinutes;
  final int? totalMinutes;
  final bool isFavorite;
  final int cookedCount;
  final DateTime? lastCookedAt;
  final String? notes;
  final double? calories;
  final double? proteinGrams;
  final double? carbsGrams;
  final double? fatGrams;
  final List<RecipeIngredient> ingredients;
  final List<String> instructions;
  final List<String> categories;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Recipe({
    required this.id,
    required this.title,
    this.description,
    this.author,
    this.sourceUrl,
    this.imageUrl,
    this.servings,
    this.prepMinutes,
    this.cookMinutes,
    this.totalMinutes,
    this.isFavorite = false,
    this.cookedCount = 0,
    this.lastCookedAt,
    this.notes,
    this.calories,
    this.proteinGrams,
    this.carbsGrams,
    this.fatGrams,
    this.ingredients = const [],
    this.instructions = const [],
    this.categories = const [],
    this.tags = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  Recipe copyWith({
    String? title,
    String? description,
    String? author,
    String? sourceUrl,
    String? imageUrl,
    int? servings,
    int? prepMinutes,
    int? cookMinutes,
    int? totalMinutes,
    bool? isFavorite,
    int? cookedCount,
    DateTime? lastCookedAt,
    String? notes,
    double? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatGrams,
    List<RecipeIngredient>? ingredients,
    List<String>? instructions,
    List<String>? categories,
    List<String>? tags,
    DateTime? updatedAt,
  }) {
    return Recipe(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      author: author ?? this.author,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      imageUrl: imageUrl ?? this.imageUrl,
      servings: servings ?? this.servings,
      prepMinutes: prepMinutes ?? this.prepMinutes,
      cookMinutes: cookMinutes ?? this.cookMinutes,
      totalMinutes: totalMinutes ?? this.totalMinutes,
      isFavorite: isFavorite ?? this.isFavorite,
      cookedCount: cookedCount ?? this.cookedCount,
      lastCookedAt: lastCookedAt ?? this.lastCookedAt,
      notes: notes ?? this.notes,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      ingredients: ingredients ?? this.ingredients,
      instructions: instructions ?? this.instructions,
      categories: categories ?? this.categories,
      tags: tags ?? this.tags,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Recipe withNutrition({
    double? calories,
    double? proteinGrams,
    double? carbsGrams,
    double? fatGrams,
  }) {
    return Recipe(
      id: id,
      title: title,
      description: description,
      author: author,
      sourceUrl: sourceUrl,
      imageUrl: imageUrl,
      servings: servings,
      prepMinutes: prepMinutes,
      cookMinutes: cookMinutes,
      totalMinutes: totalMinutes,
      isFavorite: isFavorite,
      cookedCount: cookedCount,
      lastCookedAt: lastCookedAt,
      notes: notes,
      calories: calories,
      proteinGrams: proteinGrams,
      carbsGrams: carbsGrams,
      fatGrams: fatGrams,
      ingredients: ingredients,
      instructions: instructions,
      categories: categories,
      tags: tags,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  bool get hasCustomNutrition =>
      calories != null ||
      proteinGrams != null ||
      carbsGrams != null ||
      fatGrams != null;

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Untitled',
      description: json['description'] as String?,
      author: json['author'] as String?,
      sourceUrl: json['sourceUrl'] as String?,
      imageUrl: json['imageUrl'] as String?,
      servings: (json['servings'] as num?)?.toInt(),
      prepMinutes: (json['prepMinutes'] as num?)?.toInt(),
      cookMinutes: (json['cookMinutes'] as num?)?.toInt(),
      totalMinutes: (json['totalMinutes'] as num?)?.toInt(),
      isFavorite: json['isFavorite'] as bool? ?? false,
      cookedCount: (json['cookedCount'] as num?)?.toInt() ?? 0,
      lastCookedAt: _parseDate(json['lastCookedAt']),
      notes: json['notes'] as String?,
      calories: (json['calories'] as num?)?.toDouble(),
      proteinGrams: (json['proteinGrams'] as num?)?.toDouble(),
      carbsGrams: (json['carbsGrams'] as num?)?.toDouble(),
      fatGrams: (json['fatGrams'] as num?)?.toDouble(),
      ingredients: (json['ingredients'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => RecipeIngredient.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      instructions: (json['instructions'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      categories: (json['categories'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      tags: (json['tags'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDate(json['updatedAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'author': author,
      'sourceUrl': sourceUrl,
      'imageUrl': imageUrl,
      'servings': servings,
      'prepMinutes': prepMinutes,
      'cookMinutes': cookMinutes,
      'totalMinutes': totalMinutes,
      'isFavorite': isFavorite,
      'cookedCount': cookedCount,
      'lastCookedAt': lastCookedAt?.toIso8601String(),
      'notes': notes,
      'calories': calories,
      'proteinGrams': proteinGrams,
      'carbsGrams': carbsGrams,
      'fatGrams': fatGrams,
      'ingredients': ingredients.map((e) => e.toJson()).toList(),
      'instructions': instructions,
      'categories': categories,
      'tags': tags,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
