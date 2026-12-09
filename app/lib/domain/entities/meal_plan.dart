enum MealType { breakfast, lunch, dinner, snack }

extension MealTypeLabel on MealType {
  String get label {
    switch (this) {
      case MealType.breakfast:
        return 'Breakfast';
      case MealType.lunch:
        return 'Lunch';
      case MealType.dinner:
        return 'Dinner';
      case MealType.snack:
        return 'Snack';
    }
  }
}

class MealPlanEntry {
  final String id;
  final DateTime date;
  final MealType mealType;
  final String recipeId;
  final int? servingsOverride;

  const MealPlanEntry({
    required this.id,
    required this.date,
    required this.mealType,
    required this.recipeId,
    this.servingsOverride,
  });

  factory MealPlanEntry.fromJson(Map<String, dynamic> json) {
    return MealPlanEntry(
      id: json['id'] as String,
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      mealType: MealType.values.firstWhere(
        (e) => e.name == json['mealType'],
        orElse: () => MealType.dinner,
      ),
      recipeId: json['recipeId'] as String? ?? '',
      servingsOverride: (json['servingsOverride'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': DateTime(date.year, date.month, date.day).toIso8601String(),
      'mealType': mealType.name,
      'recipeId': recipeId,
      'servingsOverride': servingsOverride,
    };
  }
}
