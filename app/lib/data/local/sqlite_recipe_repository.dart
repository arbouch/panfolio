import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../domain/repositories/recipe_repository.dart';

class SqliteRecipeRepository implements RecipeRepository {
  static const String databaseName = 'recipes.db';
  static const String legacyStorageKey = 'recipes_v1';

  final Database _db;
  late final PreparedStatement _upsert;
  bool _ftsAvailable = false;

  SqliteRecipeRepository(this._db) {
    _db.execute('PRAGMA journal_mode = WAL');
    _db.execute('PRAGMA synchronous = NORMAL');
    _db.execute('PRAGMA foreign_keys = ON');
    _createSchema();
    _upsert = _db.prepare(_upsertSql);
  }

  bool get hasFullTextSearch => _ftsAvailable;

  void _createSchema() {
    _db.execute('''
      CREATE TABLE IF NOT EXISTS recipes (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT,
        author TEXT,
        source_url TEXT,
        image_url TEXT,
        servings INTEGER,
        prep_minutes INTEGER,
        cook_minutes INTEGER,
        total_minutes INTEGER,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        cooked_count INTEGER NOT NULL DEFAULT 0,
        last_cooked_at INTEGER,
        notes TEXT,
        calories REAL,
        protein_grams REAL,
        carbs_grams REAL,
        fat_grams REAL,
        categories TEXT NOT NULL DEFAULT '[]',
        tags TEXT NOT NULL DEFAULT '[]',
        ingredients_text TEXT NOT NULL DEFAULT '',
        search_text TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        data TEXT NOT NULL
      )
    ''');
    _db.execute(
      'CREATE INDEX IF NOT EXISTS idx_recipes_updated '
      'ON recipes(updated_at DESC)',
    );
    _db.execute(
      'CREATE INDEX IF NOT EXISTS idx_recipes_title '
      'ON recipes(title COLLATE NOCASE)',
    );
    _db.execute(
      'CREATE INDEX IF NOT EXISTS idx_recipes_favorite '
      'ON recipes(is_favorite)',
    );
    _db.execute(
      'CREATE INDEX IF NOT EXISTS idx_recipes_last_cooked '
      'ON recipes(last_cooked_at DESC)',
    );
    _db.execute(
      'CREATE INDEX IF NOT EXISTS idx_recipes_servings '
      'ON recipes(servings)',
    );
    try {
      _db.execute('''
        CREATE VIRTUAL TABLE IF NOT EXISTS recipes_fts USING fts5(
          id UNINDEXED,
          title,
          description,
          ingredients,
          tags,
          categories,
          tokenize = 'unicode61 remove_diacritics 2'
        )
      ''');
      _db.execute('''
        CREATE TRIGGER IF NOT EXISTS recipes_ai AFTER INSERT ON recipes BEGIN
          INSERT INTO recipes_fts(id, title, description, ingredients, tags, categories)
          VALUES (new.id, new.title, new.description, new.ingredients_text, new.tags, new.categories);
        END
      ''');
      _db.execute('''
        CREATE TRIGGER IF NOT EXISTS recipes_ad AFTER DELETE ON recipes BEGIN
          DELETE FROM recipes_fts WHERE id = old.id;
        END
      ''');
      _db.execute('''
        CREATE TRIGGER IF NOT EXISTS recipes_au AFTER UPDATE ON recipes BEGIN
          DELETE FROM recipes_fts WHERE id = old.id;
          INSERT INTO recipes_fts(id, title, description, ingredients, tags, categories)
          VALUES (new.id, new.title, new.description, new.ingredients_text, new.tags, new.categories);
        END
      ''');
      _ftsAvailable = true;
    } catch (_) {
      try {
        _db.execute('DROP TRIGGER IF EXISTS recipes_ai');
        _db.execute('DROP TRIGGER IF EXISTS recipes_ad');
        _db.execute('DROP TRIGGER IF EXISTS recipes_au');
        _db.execute('DROP TABLE IF EXISTS recipes_fts');
      } catch (_) {}
      _ftsAvailable = false;
    }
  }

  static const String _upsertSql = '''
    INSERT INTO recipes (
      id, title, description, author, source_url, image_url, servings,
      prep_minutes, cook_minutes, total_minutes, is_favorite, cooked_count,
      last_cooked_at, notes, calories, protein_grams, carbs_grams, fat_grams,
      categories, tags, ingredients_text, search_text, created_at, updated_at,
      data
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ON CONFLICT(id) DO UPDATE SET
      title = excluded.title,
      description = excluded.description,
      author = excluded.author,
      source_url = excluded.source_url,
      image_url = excluded.image_url,
      servings = excluded.servings,
      prep_minutes = excluded.prep_minutes,
      cook_minutes = excluded.cook_minutes,
      total_minutes = excluded.total_minutes,
      is_favorite = excluded.is_favorite,
      cooked_count = excluded.cooked_count,
      last_cooked_at = excluded.last_cooked_at,
      notes = excluded.notes,
      calories = excluded.calories,
      protein_grams = excluded.protein_grams,
      carbs_grams = excluded.carbs_grams,
      fat_grams = excluded.fat_grams,
      categories = excluded.categories,
      tags = excluded.tags,
      ingredients_text = excluded.ingredients_text,
      search_text = excluded.search_text,
      created_at = excluded.created_at,
      updated_at = excluded.updated_at,
      data = excluded.data
  ''';

  @override
  List<Recipe> getAll() {
    final rows = _db.select(
      'SELECT data FROM recipes ORDER BY updated_at DESC',
    );
    return rows.map(_recipeFromRow).toList();
  }

  @override
  Recipe? getById(String id) {
    final rows = _db.select('SELECT data FROM recipes WHERE id = ? LIMIT 1', [
      id,
    ]);
    if (rows.isEmpty) return null;
    return _recipeFromRow(rows.first);
  }

  @override
  List<RecipeSummary> getSummaries({
    int offset = 0,
    int limit = 60,
    String query = '',
    bool favoritesOnly = false,
    RecipeSortMode sort = RecipeSortMode.newest,
  }) {
    final needle = query.trim();
    if (needle.isNotEmpty && _ftsAvailable) {
      try {
        return _summariesWithFts(
          needle: needle,
          offset: offset,
          limit: limit,
          favoritesOnly: favoritesOnly,
          sort: sort,
        );
      } on SqliteException {
        return _summariesWithLike(
          needle: needle,
          offset: offset,
          limit: limit,
          favoritesOnly: favoritesOnly,
          sort: sort,
        );
      }
    }
    return _summariesWithLike(
      needle: needle,
      offset: offset,
      limit: limit,
      favoritesOnly: favoritesOnly,
      sort: sort,
    );
  }

  List<RecipeSummary> _summariesWithFts({
    required String needle,
    required int offset,
    required int limit,
    required bool favoritesOnly,
    required RecipeSortMode sort,
  }) {
    final favorites = favoritesOnly ? 'AND r.is_favorite = 1' : '';
    final rows = _db.select(
      'SELECT $_summaryColumns FROM recipes r '
      'WHERE r.id IN ('
      'SELECT id FROM recipes_fts WHERE recipes_fts MATCH ?'
      ') $favorites '
      'ORDER BY ${_orderBy(sort)} LIMIT ? OFFSET ?',
      [_ftsQuery(needle), limit, offset],
    );
    return rows.map(_summaryFromRow).toList();
  }

  List<RecipeSummary> _summariesWithLike({
    required String needle,
    required int offset,
    required int limit,
    required bool favoritesOnly,
    required RecipeSortMode sort,
  }) {
    final favorites = favoritesOnly ? 'AND is_favorite = 1' : '';
    if (needle.isEmpty) {
      final rows = _db.select(
        'SELECT $_summaryColumns FROM recipes r '
        'WHERE 1 = 1 $favorites '
        'ORDER BY ${_orderBy(sort)} LIMIT ? OFFSET ?',
        [limit, offset],
      );
      return rows.map(_summaryFromRow).toList();
    }
    final rows = _db.select(
      'SELECT $_summaryColumns FROM recipes r '
      'WHERE r.search_text LIKE ? $favorites '
      'ORDER BY ${_orderBy(sort)} LIMIT ? OFFSET ?',
      ['%${needle.toLowerCase()}%', limit, offset],
    );
    return rows.map(_summaryFromRow).toList();
  }

  @override
  int count({String query = '', bool favoritesOnly = false}) {
    final needle = query.trim();
    final favorites = favoritesOnly ? 'AND is_favorite = 1' : '';
    if (needle.isNotEmpty && _ftsAvailable) {
      try {
        final rows = _db.select(
          'SELECT COUNT(*) AS total FROM recipes r '
          'WHERE r.id IN ('
          'SELECT id FROM recipes_fts WHERE recipes_fts MATCH ?'
          ') $favorites',
          [_ftsQuery(needle)],
        );
        return (rows.first['total'] as num).toInt();
      } on SqliteException {
        return _countWithLike(needle, favoritesOnly);
      }
    }
    return _countWithLike(needle, favoritesOnly);
  }

  int _countWithLike(String needle, bool favoritesOnly) {
    final favorites = favoritesOnly ? 'AND is_favorite = 1' : '';
    if (needle.isEmpty) {
      final rows = _db.select(
        'SELECT COUNT(*) AS total FROM recipes WHERE 1 = 1 $favorites',
      );
      return (rows.first['total'] as num).toInt();
    }
    final rows = _db.select(
      'SELECT COUNT(*) AS total FROM recipes '
      'WHERE search_text LIKE ? $favorites',
      ['%${needle.toLowerCase()}%'],
    );
    return (rows.first['total'] as num).toInt();
  }

  static const String _summaryColumns =
      'r.id, r.title, r.description, r.image_url, r.total_minutes, '
      'r.cook_minutes, r.prep_minutes, r.servings, r.calories, '
      'r.is_favorite, r.cooked_count, r.last_cooked_at, r.updated_at, '
      'r.categories, r.tags';

  String _orderBy(RecipeSortMode sort) {
    switch (sort) {
      case RecipeSortMode.newest:
        return 'r.updated_at DESC';
      case RecipeSortMode.title:
        return 'r.title COLLATE NOCASE ASC';
      case RecipeSortMode.recentlyCooked:
        return 'CASE WHEN r.last_cooked_at IS NULL THEN 1 ELSE 0 END, '
            'r.last_cooked_at DESC, r.updated_at DESC';
    }
  }

  String _ftsQuery(String needle) {
    final terms = needle
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .map((term) => '"${term.replaceAll('"', '""')}"*');
    return terms.isEmpty ? '""' : terms.join(' AND ');
  }

  @override
  Future<void> save(Recipe recipe) async {
    _upsert.execute(_values(recipe));
  }

  @override
  Future<void> delete(String id) async {
    _db.execute('DELETE FROM recipes WHERE id = ?', [id]);
  }

  @override
  Future<void> toggleFavorite(String id) async {
    final recipe = getById(id);
    if (recipe == null) return;
    await save(
      recipe.copyWith(
        isFavorite: !recipe.isFavorite,
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> markCooked(String id) async {
    final recipe = getById(id);
    if (recipe == null) return;
    await save(
      recipe.copyWith(
        cookedCount: recipe.cookedCount + 1,
        lastCookedAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> replaceAll(List<Recipe> recipes) async {
    _db.execute('BEGIN');
    try {
      _db.execute('DELETE FROM recipes');
      for (final recipe in recipes) {
        _upsert.execute(_values(recipe));
      }
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  Future<void> migrateFromPrefs(SharedPreferences prefs) async {
    if (count() > 0) return;
    final raw = prefs.getString(legacyStorageKey);
    if (raw == null || raw.isEmpty) return;
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Legacy recipe data is not a list.');
    }
    final recipes = decoded.map((entry) {
      if (entry is! Map) {
        throw const FormatException('Legacy recipe entry is not an object.');
      }
      return Recipe.fromJson(Map<String, dynamic>.from(entry));
    }).toList();
    if (recipes.isEmpty) return;
    await replaceAll(recipes);
    await prefs.remove(legacyStorageKey);
  }

  void close() {
    _upsert.dispose();
    _db.dispose();
  }

  List<Object?> _values(Recipe recipe) {
    final categories = jsonEncode(recipe.categories);
    final tags = jsonEncode(recipe.tags);
    final ingredients = recipe.ingredients
        .map((ingredient) => '${ingredient.name} ${ingredient.rawLine}')
        .join(' ');
    final search = [
      recipe.title,
      recipe.description ?? '',
      recipe.author ?? '',
      ingredients,
      recipe.tags.join(' '),
      recipe.categories.join(' '),
      recipe.notes ?? '',
    ].join(' ').toLowerCase();
    return [
      recipe.id,
      recipe.title,
      recipe.description,
      recipe.author,
      recipe.sourceUrl,
      recipe.imageUrl,
      recipe.servings,
      recipe.prepMinutes,
      recipe.cookMinutes,
      recipe.totalMinutes,
      recipe.isFavorite ? 1 : 0,
      recipe.cookedCount,
      recipe.lastCookedAt?.millisecondsSinceEpoch,
      recipe.notes,
      recipe.calories,
      recipe.proteinGrams,
      recipe.carbsGrams,
      recipe.fatGrams,
      categories,
      tags,
      ingredients,
      search,
      recipe.createdAt.millisecondsSinceEpoch,
      recipe.updatedAt.millisecondsSinceEpoch,
      jsonEncode(recipe.toJson()),
    ];
  }

  Recipe _recipeFromRow(Row row) {
    final decoded = jsonDecode(row['data'] as String);
    return Recipe.fromJson(Map<String, dynamic>.from(decoded as Map));
  }

  RecipeSummary _summaryFromRow(Row row) {
    return RecipeSummary(
      id: row['id'] as String,
      title: row['title'] as String,
      description: row['description'] as String?,
      imageUrl: row['image_url'] as String?,
      totalMinutes: (row['total_minutes'] as num?)?.toInt(),
      cookMinutes: (row['cook_minutes'] as num?)?.toInt(),
      prepMinutes: (row['prep_minutes'] as num?)?.toInt(),
      servings: (row['servings'] as num?)?.toInt(),
      calories: (row['calories'] as num?)?.toDouble(),
      isFavorite: (row['is_favorite'] as num).toInt() == 1,
      cookedCount: (row['cooked_count'] as num).toInt(),
      lastCookedAt: _dateFromEpoch(row['last_cooked_at']),
      updatedAt: _dateFromEpoch(row['updated_at']) ?? DateTime.now(),
      categories: _decodeList(row['categories']),
      tags: _decodeList(row['tags']),
    );
  }

  DateTime? _dateFromEpoch(Object? value) {
    if (value == null) return null;
    return DateTime.fromMillisecondsSinceEpoch((value as num).toInt());
  }

  List<String> _decodeList(Object? value) {
    if (value is! String || value.isEmpty) return const [];
    try {
      final decoded = jsonDecode(value);
      if (decoded is List) {
        return decoded.map((entry) => entry.toString()).toList();
      }
    } catch (_) {}
    return const [];
  }
}
