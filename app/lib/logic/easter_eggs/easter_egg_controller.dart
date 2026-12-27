import 'package:flutter/foundation.dart';

import '../bible_database.dart';
import 'easter_egg_models.dart';

/// Persists and broadcasts discovered Catholic Easter eggs locally on-device
/// via a lazily created `discovered_easter_eggs` table inside
/// `BibleDatabaseHelper.db` (matching [RecentSearchesStore] — works across
/// Native and Web with zero Drift schema migration required).
class EasterEggController extends ChangeNotifier {
  EasterEggController._();

  static final EasterEggController instance = EasterEggController._();

  final Set<EasterEggId> _discovered = <EasterEggId>{};
  BibleDatabase? _ensuredDb;
  bool _loaded = false;
  Future<Set<EasterEggId>>? _pendingLoad;
  bool _skipPersistenceForTesting = false;

  /// Unmodifiable snapshot of currently discovered Easter egg IDs.
  Set<EasterEggId> get discovered => Set<EasterEggId>.unmodifiable(_discovered);

  /// Total number of Easter eggs discovered so far.
  int get discoveredCount => _discovered.length;

  /// Total number of Easter eggs hidden in the app.
  int get totalCount => EasterEggCatalog.all.length;

  /// Whether [id] has been discovered.
  bool isDiscovered(EasterEggId id) => _discovered.contains(id);

  /// Whether all Easter eggs have been discovered.
  bool get allDiscovered => _discovered.length >= totalCount;

  @visibleForTesting
  void resetForTesting({
    Set<EasterEggId>? initialDiscovered,
    bool skipPersistence = false,
  }) {
    _discovered
      ..clear()
      ..addAll(initialDiscovered ?? const <EasterEggId>{});
    _ensuredDb = null;
    _loaded = initialDiscovered != null || skipPersistence;
    _pendingLoad = null;
    _skipPersistenceForTesting = skipPersistence;
    notifyListeners();
  }

  Future<void> _ensureTable() async {
    final db = BibleDatabaseHelper.db;
    if (identical(_ensuredDb, db)) return;
    await db.customStatement('''
      CREATE TABLE IF NOT EXISTS discovered_easter_eggs (
        egg_id TEXT PRIMARY KEY,
        discovered_at INTEGER NOT NULL
      )
    ''');
    _ensuredDb = db;
  }

  /// Loads discovered Easter egg IDs from SQLite once (idempotent).
  Future<Set<EasterEggId>> ensureLoaded() {
    if (_loaded || _skipPersistenceForTesting) {
      return Future<Set<EasterEggId>>.value(discovered);
    }
    return _pendingLoad ??= _loadFromDb();
  }

  Future<Set<EasterEggId>> _loadFromDb() async {
    try {
      await _ensureTable();
      final rows = await BibleDatabaseHelper.db
          .customSelect('SELECT egg_id FROM discovered_easter_eggs')
          .get();
      var changed = false;
      for (final row in rows) {
        final raw = row.read<String>('egg_id');
        final id = EasterEggId.fromStorageKey(raw);
        if (id != null && _discovered.add(id)) {
          changed = true;
        }
      }
      _loaded = true;
      if (changed) {
        notifyListeners();
      }
    } catch (_) {
      // Gracefully keep in-memory state if DB is unavailable in isolated tests.
    } finally {
      _pendingLoad = null;
    }
    return discovered;
  }

  /// Records [id] as discovered. Returns `true` if this is the first time the
  /// user discovered [id], or `false` if it was already discovered.
  Future<bool> discover(EasterEggId id) async {
    if (!_loaded && !_skipPersistenceForTesting) {
      await ensureLoaded();
    }
    final isNew = _discovered.add(id);
    if (isNew) {
      notifyListeners();
    }
    if (!_skipPersistenceForTesting) {
      try {
        await _ensureTable();
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        await BibleDatabaseHelper.db.customStatement(
          'INSERT OR IGNORE INTO discovered_easter_eggs(egg_id, discovered_at) '
          'VALUES (?, ?)',
          [id.storageKey, nowMs],
        );
      } catch (_) {
        // Keep in-memory state even if persistence fails in isolated tests.
      }
    }
    return isNew;
  }
}
