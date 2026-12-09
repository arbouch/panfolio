class GroceryItem {
  final String id;
  final String name;
  final double? quantity;
  final String? unit;
  final bool checked;
  final String? recipeId;
  final String? aisle;

  const GroceryItem({
    required this.id,
    required this.name,
    this.quantity,
    this.unit,
    this.checked = false,
    this.recipeId,
    this.aisle,
  });

  GroceryItem copyWith({
    String? name,
    double? quantity,
    String? unit,
    bool? checked,
    String? recipeId,
    String? aisle,
  }) {
    return GroceryItem(
      id: id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      checked: checked ?? this.checked,
      recipeId: recipeId ?? this.recipeId,
      aisle: aisle ?? this.aisle,
    );
  }

  factory GroceryItem.fromJson(Map<String, dynamic> json) {
    return GroceryItem(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toDouble(),
      unit: json['unit'] as String?,
      checked: json['checked'] as bool? ?? false,
      recipeId: json['recipeId'] as String?,
      aisle: json['aisle'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'quantity': quantity,
      'unit': unit,
      'checked': checked,
      'recipeId': recipeId,
      'aisle': aisle,
    };
  }
}

class GroceryList {
  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<GroceryItem> items;

  const GroceryList({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.items = const [],
  });

  GroceryList copyWith({
    String? name,
    DateTime? updatedAt,
    List<GroceryItem>? items,
  }) {
    return GroceryList(
      id: id,
      name: name ?? this.name,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      items: items ?? this.items,
    );
  }

  int get uncheckedCount => items.where((e) => !e.checked).length;

  factory GroceryList.fromJson(Map<String, dynamic> json) {
    return GroceryList(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Groceries',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => GroceryItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'items': items.map((e) => e.toJson()).toList(),
    };
  }
}
