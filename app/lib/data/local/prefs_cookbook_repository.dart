import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/cookbook.dart';
import '../../domain/repositories/cookbook_repository.dart';

class PrefsCookbookRepository implements CookbookRepository {
  static const String storageKey = 'cookbooks_v1';

  final SharedPreferences prefs;

  PrefsCookbookRepository(this.prefs);

  @override
  List<Cookbook> getAll() {
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final cookbooks = decoded
          .whereType<Map>()
          .map((e) => Cookbook.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      cookbooks.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return cookbooks;
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> save(Cookbook cookbook) async {
    final cookbooks = getAll();
    final index = cookbooks.indexWhere((e) => e.id == cookbook.id);
    if (index >= 0) {
      cookbooks[index] = cookbook;
    } else {
      cookbooks.add(cookbook);
    }
    await _write(cookbooks);
  }

  @override
  Future<void> delete(String id) async {
    final cookbooks = getAll()..removeWhere((e) => e.id == id);
    await _write(cookbooks);
  }

  @override
  Future<void> replaceAll(List<Cookbook> cookbooks) async {
    await _write(cookbooks);
  }

  Future<void> _write(List<Cookbook> cookbooks) async {
    final encoded = jsonEncode(cookbooks.map((e) => e.toJson()).toList());
    await prefs.setString(storageKey, encoded);
  }
}
