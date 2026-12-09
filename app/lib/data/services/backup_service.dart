import 'dart:convert';

import '../../domain/entities/cookbook.dart';
import '../../domain/entities/grocery.dart';
import '../../domain/entities/health.dart';
import '../../domain/entities/meal_plan.dart';
import '../../domain/entities/recipe.dart';

class BackupPayload {
  final List<Recipe> recipes;
  final List<GroceryList> groceryLists;
  final List<MealPlanEntry> mealPlan;
  final List<Cookbook> cookbooks;
  final HealthData health;

  const BackupPayload({
    required this.recipes,
    required this.groceryLists,
    required this.mealPlan,
    this.cookbooks = const [],
    this.health = HealthData.empty,
  });
}

class BackupService {
  static const String appId = 'panfolio';
  static const List<String> legacyAppIds = ['papricka', 'paprika'];
  static const int formatVersion = 2;
  static const String lineFormat = 'jsonl';

  static bool _isSupportedApp(Object? value) {
    return value is String && (value == appId || legacyAppIds.contains(value));
  }

  String encode(BackupPayload payload) {
    final buffer = StringBuffer();
    _writeHeader(buffer);
    for (final recipe in payload.recipes) {
      _writeLine(buffer, 'recipe', recipe.toJson());
    }
    for (final list in payload.groceryLists) {
      _writeLine(buffer, 'groceryList', list.toJson());
    }
    for (final entry in payload.mealPlan) {
      _writeLine(buffer, 'mealPlan', entry.toJson());
    }
    for (final cookbook in payload.cookbooks) {
      _writeLine(buffer, 'cookbook', cookbook.toJson());
    }
    _writeLine(buffer, 'health', payload.health.toJson());
    return buffer.toString();
  }

  Stream<String> encodeLines(BackupPayload payload) async* {
    final header = StringBuffer();
    _writeHeader(header);
    yield header.toString();
    for (final recipe in payload.recipes) {
      yield _line('recipe', recipe.toJson());
    }
    for (final list in payload.groceryLists) {
      yield _line('groceryList', list.toJson());
    }
    for (final entry in payload.mealPlan) {
      yield _line('mealPlan', entry.toJson());
    }
    for (final cookbook in payload.cookbooks) {
      yield _line('cookbook', cookbook.toJson());
    }
    yield _line('health', payload.health.toJson());
  }

  BackupPayload decode(String source) {
    final lines = const LineSplitter().convert(source);
    final first = _firstContentLine(lines);
    if (first != null) {
      try {
        final decoded = jsonDecode(first);
        if (decoded is Map &&
            _isSupportedApp(decoded['app']) &&
            decoded['format'] == lineFormat) {
          return _decodeLines(lines);
        }
      } catch (_) {}
    }
    return _decodeLegacy(source);
  }

  Future<BackupPayload> decodeStream(Stream<List<int>> source) async {
    final lines = utf8.decoder.bind(source).transform(const LineSplitter());
    final legacy = StringBuffer();
    final accumulator = _BackupAccumulator();
    var detected = false;
    var lineFormatDetected = false;

    await for (final line in lines) {
      if (!detected) {
        if (line.trim().isEmpty) continue;
        detected = true;
        try {
          final decoded = jsonDecode(line);
          if (decoded is Map &&
              _isSupportedApp(decoded['app']) &&
              decoded['format'] == lineFormat) {
            lineFormatDetected = true;
            continue;
          }
        } catch (_) {}
        legacy.writeln(line);
        continue;
      }
      if (lineFormatDetected) {
        _applyLine(line, accumulator);
      } else {
        legacy.writeln(line);
      }
    }

    if (lineFormatDetected) {
      return accumulator.toPayload();
    }
    return _decodeLegacy(legacy.toString());
  }

  void _writeHeader(StringBuffer buffer) {
    buffer.writeln(
      jsonEncode({
        'app': appId,
        'version': formatVersion,
        'format': lineFormat,
        'exportedAt': DateTime.now().toIso8601String(),
      }),
    );
  }

  void _writeLine(StringBuffer buffer, String type, Map<String, dynamic> data) {
    buffer.writeln(_line(type, data));
  }

  String _line(String type, Map<String, dynamic> data) {
    return jsonEncode({'type': type, 'data': data});
  }

  String? _firstContentLine(List<String> lines) {
    for (final line in lines) {
      if (line.trim().isNotEmpty) return line;
    }
    return null;
  }

  BackupPayload _decodeLines(List<String> lines) {
    final accumulator = _BackupAccumulator();
    var headerSeen = false;
    for (final line in lines) {
      if (line.trim().isEmpty) continue;
      if (!headerSeen) {
        headerSeen = true;
        continue;
      }
      _applyLine(line, accumulator);
    }
    return accumulator.toPayload();
  }

  void _applyLine(String line, _BackupAccumulator accumulator) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return;
    final decoded = jsonDecode(trimmed);
    if (decoded is! Map) {
      throw const FormatException('Backup file is damaged.');
    }
    final type = decoded['type'];
    final data = decoded['data'];
    if (type is! String || data is! Map) return;
    final map = Map<String, dynamic>.from(data);
    switch (type) {
      case 'recipe':
        accumulator.recipes.add(Recipe.fromJson(map));
        break;
      case 'groceryList':
        accumulator.groceryLists.add(GroceryList.fromJson(map));
        break;
      case 'mealPlan':
        accumulator.mealPlan.add(MealPlanEntry.fromJson(map));
        break;
      case 'cookbook':
        accumulator.cookbooks.add(Cookbook.fromJson(map));
        break;
      case 'health':
        accumulator.health = HealthData.fromJson(map);
        break;
    }
  }

  BackupPayload _decodeLegacy(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw const FormatException('Backup file is not valid JSON.');
    }
    final data = Map<String, dynamic>.from(decoded);
    if (!_isSupportedApp(data['app'])) {
      throw const FormatException('This file is not a Panfolio backup.');
    }
    final recipes = (data['recipes'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Recipe.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final groceryLists = (data['groceryLists'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => GroceryList.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final mealPlan = (data['mealPlan'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => MealPlanEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final cookbooks = (data['cookbooks'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Cookbook.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final healthJson = data['health'];
    final health = healthJson is Map
        ? HealthData.fromJson(Map<String, dynamic>.from(healthJson))
        : HealthData.empty;
    return BackupPayload(
      recipes: recipes,
      groceryLists: groceryLists,
      mealPlan: mealPlan,
      cookbooks: cookbooks,
      health: health,
    );
  }
}

class _BackupAccumulator {
  final List<Recipe> recipes = [];
  final List<GroceryList> groceryLists = [];
  final List<MealPlanEntry> mealPlan = [];
  final List<Cookbook> cookbooks = [];
  HealthData health = HealthData.empty;

  BackupPayload toPayload() {
    return BackupPayload(
      recipes: recipes,
      groceryLists: groceryLists,
      mealPlan: mealPlan,
      cookbooks: cookbooks,
      health: health,
    );
  }
}
