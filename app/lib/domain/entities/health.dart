enum FitnessGoal { lose, maintain, gain }

extension FitnessGoalInfo on FitnessGoal {
  String get label {
    switch (this) {
      case FitnessGoal.lose:
        return 'Lose weight';
      case FitnessGoal.maintain:
        return 'Maintain';
      case FitnessGoal.gain:
        return 'Gain weight';
    }
  }
}

enum BiologicalSex { female, male, unspecified }

extension BiologicalSexInfo on BiologicalSex {
  String get label {
    switch (this) {
      case BiologicalSex.female:
        return 'Female';
      case BiologicalSex.male:
        return 'Male';
      case BiologicalSex.unspecified:
        return 'Prefer not to say';
    }
  }
}

enum ActivityLevel { sedentary, light, moderate, active, veryActive }

extension ActivityLevelInfo on ActivityLevel {
  String get label {
    switch (this) {
      case ActivityLevel.sedentary:
        return 'Sedentary';
      case ActivityLevel.light:
        return 'Lightly active';
      case ActivityLevel.moderate:
        return 'Moderately active';
      case ActivityLevel.active:
        return 'Very active';
      case ActivityLevel.veryActive:
        return 'Athlete';
    }
  }

  String get description {
    switch (this) {
      case ActivityLevel.sedentary:
        return 'Desk job, little exercise';
      case ActivityLevel.light:
        return 'Light exercise 1–3 days a week';
      case ActivityLevel.moderate:
        return 'Exercise 3–5 days a week';
      case ActivityLevel.active:
        return 'Hard exercise 6–7 days a week';
      case ActivityLevel.veryActive:
        return 'Training twice a day or physical job';
    }
  }

  double get factor {
    switch (this) {
      case ActivityLevel.sedentary:
        return 1.2;
      case ActivityLevel.light:
        return 1.375;
      case ActivityLevel.moderate:
        return 1.55;
      case ActivityLevel.active:
        return 1.725;
      case ActivityLevel.veryActive:
        return 1.9;
    }
  }
}

class HealthProfile {
  final FitnessGoal goal;
  final BiologicalSex sex;
  final int age;
  final double heightCm;
  final double weightKg;
  final double targetWeightKg;
  final ActivityLevel activityLevel;
  final double weeklyChangeKg;
  final double? manualCalorieTarget;
  final DateTime updatedAt;

  const HealthProfile({
    required this.goal,
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.targetWeightKg,
    required this.activityLevel,
    this.weeklyChangeKg = 0.5,
    this.manualCalorieTarget,
    required this.updatedAt,
  });

  double get bmr {
    final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
    switch (sex) {
      case BiologicalSex.male:
        return base + 5;
      case BiologicalSex.female:
        return base - 161;
      case BiologicalSex.unspecified:
        return base - 78;
    }
  }

  double get maintenanceCalories => bmr * activityLevel.factor;

  double get calorieTarget {
    final floor = sex == BiologicalSex.male ? 1500.0 : 1200.0;
    final manual = manualCalorieTarget;
    if (manual != null && manual > 0) {
      return manual.clamp(floor, 6000).roundToDouble();
    }
    final adjustment = switch (goal) {
      FitnessGoal.lose => -weeklyChangeKg * 7700 / 7,
      FitnessGoal.gain => weeklyChangeKg * 7700 / 7,
      FitnessGoal.maintain => 0.0,
    };
    return (maintenanceCalories + adjustment)
        .clamp(floor, 6000)
        .roundToDouble();
  }

  double get proteinTargetGrams => calorieTarget * 0.30 / 4;
  double get carbsTargetGrams => calorieTarget * 0.40 / 4;
  double get fatTargetGrams => calorieTarget * 0.30 / 9;

  HealthProfile copyWith({
    FitnessGoal? goal,
    BiologicalSex? sex,
    int? age,
    double? heightCm,
    double? weightKg,
    double? targetWeightKg,
    ActivityLevel? activityLevel,
    double? weeklyChangeKg,
    double? manualCalorieTarget,
    DateTime? updatedAt,
  }) {
    return HealthProfile(
      goal: goal ?? this.goal,
      sex: sex ?? this.sex,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      weeklyChangeKg: weeklyChangeKg ?? this.weeklyChangeKg,
      manualCalorieTarget: manualCalorieTarget ?? this.manualCalorieTarget,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory HealthProfile.fromJson(Map<String, dynamic> json) {
    return HealthProfile(
      goal: FitnessGoal.values.firstWhere(
        (e) => e.name == json['goal'],
        orElse: () => FitnessGoal.maintain,
      ),
      sex: BiologicalSex.values.firstWhere(
        (e) => e.name == json['sex'],
        orElse: () => BiologicalSex.unspecified,
      ),
      age: (json['age'] as num?)?.toInt() ?? 30,
      heightCm: (json['heightCm'] as num?)?.toDouble() ?? 170,
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 70,
      targetWeightKg:
          (json['targetWeightKg'] as num?)?.toDouble() ??
          (json['weightKg'] as num?)?.toDouble() ??
          70,
      activityLevel: ActivityLevel.values.firstWhere(
        (e) => e.name == json['activityLevel'],
        orElse: () => ActivityLevel.moderate,
      ),
      weeklyChangeKg: (json['weeklyChangeKg'] as num?)?.toDouble() ?? 0.5,
      manualCalorieTarget: (json['manualCalorieTarget'] as num?)?.toDouble(),
      updatedAt: _parseDate(json['updatedAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'goal': goal.name,
      'sex': sex.name,
      'age': age,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'targetWeightKg': targetWeightKg,
      'activityLevel': activityLevel.name,
      'weeklyChangeKg': weeklyChangeKg,
      'manualCalorieTarget': manualCalorieTarget,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

class WaterLog {
  final DateTime date;
  final int milliliters;

  const WaterLog({required this.date, required this.milliliters});

  factory WaterLog.fromJson(Map<String, dynamic> json) {
    return WaterLog(
      date: _parseDate(json['date']) ?? DateTime.now(),
      milliliters: (json['milliliters'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': _dateOnly(date).toIso8601String(),
      'milliliters': milliliters,
    };
  }
}

class WeightEntry {
  final String id;
  final DateTime date;
  final double weightKg;

  const WeightEntry({
    required this.id,
    required this.date,
    required this.weightKg,
  });

  factory WeightEntry.fromJson(Map<String, dynamic> json) {
    return WeightEntry(
      id: json['id'] as String? ?? '',
      date: _parseDate(json['date']) ?? DateTime.now(),
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': _dateOnly(date).toIso8601String(),
      'weightKg': weightKg,
    };
  }
}

class HealthData {
  final HealthProfile? profile;
  final List<WaterLog> waterLogs;
  final List<WeightEntry> weightEntries;
  final int waterGoalMl;

  const HealthData({
    this.profile,
    this.waterLogs = const [],
    this.weightEntries = const [],
    this.waterGoalMl = 2000,
  });

  static const HealthData empty = HealthData();

  int waterFor(DateTime date) {
    final day = _dateOnly(date);
    return waterLogs
        .where((log) => _isSameDay(log.date, day))
        .fold(0, (total, log) => total + log.milliliters);
  }

  WeightEntry? get latestWeight {
    if (weightEntries.isEmpty) return null;
    final sorted = [...weightEntries]..sort((a, b) => b.date.compareTo(a.date));
    return sorted.first;
  }

  WeightEntry? get firstWeight {
    if (weightEntries.isEmpty) return null;
    final sorted = [...weightEntries]..sort((a, b) => a.date.compareTo(b.date));
    return sorted.first;
  }

  double? get currentWeightKg => latestWeight?.weightKg ?? profile?.weightKg;

  double? get startingWeightKg => firstWeight?.weightKg ?? profile?.weightKg;

  HealthData copyWith({
    HealthProfile? profile,
    bool clearProfile = false,
    List<WaterLog>? waterLogs,
    List<WeightEntry>? weightEntries,
    int? waterGoalMl,
  }) {
    return HealthData(
      profile: clearProfile ? null : profile ?? this.profile,
      waterLogs: waterLogs ?? this.waterLogs,
      weightEntries: weightEntries ?? this.weightEntries,
      waterGoalMl: waterGoalMl ?? this.waterGoalMl,
    );
  }

  factory HealthData.fromJson(Map<String, dynamic> json) {
    final profileJson = json['profile'];
    return HealthData(
      profile: profileJson is Map
          ? HealthProfile.fromJson(Map<String, dynamic>.from(profileJson))
          : null,
      waterLogs: (json['waterLogs'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => WaterLog.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      weightEntries: (json['weightEntries'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => WeightEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      waterGoalMl: (json['waterGoalMl'] as num?)?.toInt() ?? 2000,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'profile': profile?.toJson(),
      'waterLogs': waterLogs.map((e) => e.toJson()).toList(),
      'weightEntries': weightEntries.map((e) => e.toJson()).toList(),
      'waterGoalMl': waterGoalMl,
    };
  }
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

bool isSameDay(DateTime a, DateTime b) => _isSameDay(a, b);

DateTime dateOnly(DateTime date) => _dateOnly(date);
