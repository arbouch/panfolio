import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/health.dart';
import '../../domain/repositories/health_repository.dart';

class PrefsHealthRepository implements HealthRepository {
  static const String storageKey = 'health_v1';

  final SharedPreferences prefs;

  PrefsHealthRepository(this.prefs);

  @override
  HealthData load() {
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return HealthData.empty;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return HealthData.empty;
      return HealthData.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return HealthData.empty;
    }
  }

  @override
  Future<void> save(HealthData data) async {
    await prefs.setString(storageKey, jsonEncode(data.toJson()));
  }
}
