import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/settings_repository.dart';

class PrefsSettingsRepository implements SettingsRepository {
  static const String storageKey = 'settings_v1';

  final SharedPreferences prefs;

  PrefsSettingsRepository(this.prefs);

  @override
  AppSettings get() {
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const AppSettings();
      return AppSettings.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return const AppSettings();
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    await prefs.setString(storageKey, jsonEncode(settings.toJson()));
  }
}
