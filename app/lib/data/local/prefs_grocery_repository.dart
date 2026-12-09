import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/grocery_repository.dart';

class PrefsGroceryRepository implements GroceryRepository {
  static const String storageKey = 'grocery_lists_v1';

  final SharedPreferences prefs;

  PrefsGroceryRepository(this.prefs);

  @override
  List<GroceryList> getAll() {
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final lists = decoded
          .whereType<Map>()
          .map((e) => GroceryList.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      lists.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return lists;
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> save(GroceryList list) async {
    final lists = getAll();
    final index = lists.indexWhere((e) => e.id == list.id);
    if (index >= 0) {
      lists[index] = list;
    } else {
      lists.add(list);
    }
    await _write(lists);
  }

  @override
  Future<void> delete(String id) async {
    final lists = getAll()..removeWhere((e) => e.id == id);
    await _write(lists);
  }

  @override
  Future<void> replaceAll(List<GroceryList> lists) async {
    await _write(lists);
  }

  Future<void> _write(List<GroceryList> lists) async {
    final encoded = jsonEncode(lists.map((e) => e.toJson()).toList());
    await prefs.setString(storageKey, encoded);
  }
}
