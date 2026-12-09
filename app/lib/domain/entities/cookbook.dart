class Cookbook {
  final String id;
  final String name;
  final String? description;
  final List<String> recipeIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Cookbook({
    required this.id,
    required this.name,
    this.description,
    this.recipeIds = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  int get recipeCount => recipeIds.length;

  bool contains(String recipeId) => recipeIds.contains(recipeId);

  Cookbook copyWith({
    String? name,
    String? description,
    List<String>? recipeIds,
    DateTime? updatedAt,
  }) {
    return Cookbook(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      recipeIds: recipeIds ?? this.recipeIds,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory Cookbook.fromJson(Map<String, dynamic> json) {
    return Cookbook(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Cookbook',
      description: json['description'] as String?,
      recipeIds: (json['recipeIds'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDate(json['updatedAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'recipeIds': recipeIds,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
