import 'package:drift/drift.dart' show Variable;
import 'package:flutter/foundation.dart';

import '../bible_database.dart';

/// Persists up to [maxEntries] recent search queries inside the user's SQLite
/// database (`BibleDatabaseHelper.db`) via a lazily created `recent_searches`
/// table—working across Native and Web without requiring a Drift schema bump.
class RecentSearchesStore {
  static const int maxEntries = 10;

  static List<String>? _testOverride;
  static bool _tableEnsured = false;

  @visibleForTesting
  static void setTestOverride(List<String>? queries) {
    _testOverride = queries == null ? null : List<String>.from(queries);
  }

  @visibleForTesting
  static void resetTableFlag() {
    _tableEnsured = false;
  }

  static Future<void> _ensureTable() async {
    if (_tableEnsured) return;
    final db = BibleDatabaseHelper.db;
    await db.customStatement('''
      CREATE TABLE IF NOT EXISTS recent_searches (
        query TEXT PRIMARY KEY,
        updated_at INTEGER NOT NULL
      )
    ''');
    _tableEnsured = true;
  }

  static Future<List<String>> load() async {
    if (_testOverride != null) {
      return List<String>.from(_testOverride!);
    }
    try {
      await _ensureTable();
      final rows = await BibleDatabaseHelper.db
          .customSelect(
            'SELECT query FROM recent_searches ORDER BY updated_at DESC LIMIT ?',
            variables: [Variable.withInt(maxEntries)],
          )
          .get();
      return rows.map((r) => r.read<String>('query')).toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<List<String>> record(String rawQuery) async {
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return load();

    if (_testOverride != null) {
      _testOverride!.removeWhere(
        (q) => q.toLowerCase() == trimmed.toLowerCase(),
      );
      _testOverride!.insert(0, trimmed);
      if (_testOverride!.length > maxEntries) {
        _testOverride!.removeRange(maxEntries, _testOverride!.length);
      }
      return List<String>.from(_testOverride!);
    }

    try {
      await _ensureTable();
      final db = BibleDatabaseHelper.db;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await db.customStatement(
        'DELETE FROM recent_searches WHERE LOWER(query) = LOWER(?)',
        [trimmed],
      );
      await db.customStatement(
        'INSERT OR REPLACE INTO recent_searches(query, updated_at) VALUES (?, ?)',
        [trimmed, nowMs],
      );
      await db.customStatement('''
        DELETE FROM recent_searches
        WHERE query NOT IN (
          SELECT query FROM recent_searches
          ORDER BY updated_at DESC
          LIMIT $maxEntries
        )
      ''');
      return await load();
    } catch (_) {
      return const [];
    }
  }

  static Future<List<String>> remove(String query) async {
    if (_testOverride != null) {
      _testOverride!.removeWhere((q) => q == query);
      return List<String>.from(_testOverride!);
    }
    try {
      await _ensureTable();
      await BibleDatabaseHelper.db.customStatement(
        'DELETE FROM recent_searches WHERE query = ?',
        [query],
      );
      return await load();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> clear() async {
    if (_testOverride != null) {
      _testOverride!.clear();
      return;
    }
    try {
      await _ensureTable();
      await BibleDatabaseHelper.db.customStatement(
        'DELETE FROM recent_searches',
      );
    } catch (_) {}
  }
}
