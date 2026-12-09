import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/meal_plan_repository.dart';

class PrefsMealPlanRepository implements MealPlanRepository {
  static const String storageKey = 'meal_plan_v1';

  final SharedPreferences prefs;

  PrefsMealPlanRepository(this.prefs);

  @override
  List<MealPlanEntry> getAll() {
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => MealPlanEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> save(MealPlanEntry entry) async {
    final entries = getAll();
    final index = entries.indexWhere((e) => e.id == entry.id);
    if (index >= 0) {
      entries[index] = entry;
    } else {
      entries.add(entry);
    }
    await _write(entries);
  }

  @override
  Future<void> delete(String id) async {
    final entries = getAll()..removeWhere((e) => e.id == id);
    await _write(entries);
  }

  @override
  Future<void> replaceAll(List<MealPlanEntry> entries) async {
    await _write(entries);
  }

  Future<void> _write(List<MealPlanEntry> entries) async {
    final encoded = jsonEncode(entries.map((e) => e.toJson()).toList());
    await prefs.setString(storageKey, encoded);
  }
}
