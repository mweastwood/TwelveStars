import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/notification_service.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';
import 'package:twelve_stars/logic/time_helper.dart';

/// Loads and indexes the bundled Catholic Novenas catalog (`assets/novenas.json`).
class NovenaDatabase {
  static const String kAssetPath = 'assets/novenas.json';

  static List<Novena>? _cachedNovenas;
  static Map<String, Novena>? _byId;
  static Map<String, Novena>? _bySaintId;

  /// Loads all novenas from [kAssetPath] (cached in memory after first load).
  static Future<List<Novena>> loadNovenas() async {
    if (_cachedNovenas != null) return _cachedNovenas!;
    final raw = await rootBundle.loadString(kAssetPath);
    final decoded = json.decode(raw) as Map<String, dynamic>;
    final list = (decoded['novenas'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Novena.fromJson)
        .where((n) => n.id.isNotEmpty)
        .toList(growable: false);
    _setCache(list);
    return list;
  }

  /// Synchronously returns cached novenas if already loaded, else null.
  static List<Novena>? get cachedNovenas => _cachedNovenas;

  static void _setCache(List<Novena> list) {
    _cachedNovenas = list;
    final byId = <String, Novena>{};
    final bySaint = <String, Novena>{};
    for (final novena in list) {
      byId[novena.id] = novena;
      final sid = novena.saintId;
      if (sid != null && sid.isNotEmpty) {
        // Prefer built-in classic if a saint has multiple novenas (e.g. Mary).
        final existing = bySaint[sid];
        if (existing == null || (!existing.isClassic && novena.isClassic)) {
          bySaint[sid] = novena;
        }
      }
    }
    _byId = byId;
    _bySaintId = bySaint;
  }

  /// Returns the novena matching [id], loading the catalog if needed.
  static Future<Novena?> findById(String id) async {
    if (_byId == null) await loadNovenas();
    return _byId?[id];
  }

  /// Returns the primary novena linked to [saintId] from `saints.json`, if any.
  static Future<Novena?> findForSaint(String saintId) async {
    if (_bySaintId == null) await loadNovenas();
    return _bySaintId?[saintId];
  }

  /// Synchronous lookup for [saintId] when catalog is already warm.
  static Novena? findForSaintSync(String saintId) => _bySaintId?[saintId];

  @visibleForTesting
  static void setMockNovenas(List<Novena> novenas) {
    _setCache(novenas);
  }

  @visibleForTesting
  static void resetCache() {
    _cachedNovenas = null;
    _byId = null;
    _bySaintId = null;
  }
}

/// Manages active and completed user novena progress in [BibleDatabase] and
/// broadcasts updates reactively to the Prayers FAB, Novenas Hub, and Reader.
class NovenaTrackerController {
  static final NovenaTrackerController instance = NovenaTrackerController._();

  NovenaTrackerController._();

  final ValueNotifier<Map<String, NovenaProgress>> trackers = ValueNotifier(
    const <String, NovenaProgress>{},
  );

  bool _loaded = false;
  Future<Map<String, NovenaProgress>>? _inFlightLoad;
  Future<void>? _mutationQueue;
  int _mutationVersion = 0;
  int _resetVersion = 0;

  /// Number of currently active (incomplete) novenas.
  int get activeCount => trackers.value.values.where((p) => p.isActive).length;

  /// Active novenas sorted by most recently updated first.
  List<NovenaProgress> get activeTrackers {
    final list = trackers.value.values.where((p) => p.isActive).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  /// Completed novenas sorted by most recently completed first.
  List<NovenaProgress> get completedTrackers {
    final list = trackers.value.values.where((p) => p.isComplete).toList()
      ..sort(
        (a, b) => (b.completedAt ?? b.updatedAt).compareTo(
          a.completedAt ?? a.updatedAt,
        ),
      );
    return list;
  }

  NovenaProgress? progressFor(String novenaId) => trackers.value[novenaId];

  /// Loads all saved trackers from Drift SQLite (idempotent unless [force] is true).
  /// Deduplicates concurrent loads and ignores stale results if a mutation or
  /// reset occurred while reading from SQLite.
  Future<Map<String, NovenaProgress>> load({bool force = false}) {
    if (_loaded && !force) return Future.value(trackers.value);
    if (!force && _inFlightLoad != null) return _inFlightLoad!;

    final startMutationVersion = _mutationVersion;
    final startResetVersion = _resetVersion;
    final future = () async {
      final rows = await BibleDatabaseHelper.db.getAllNovenaTrackers();
      if (_resetVersion != startResetVersion) {
        return trackers.value;
      }
      if (_mutationVersion != startMutationVersion) {
        _loaded = true;
        return trackers.value;
      }
      final map = <String, NovenaProgress>{};
      for (final row in rows) {
        map[row.novenaId] = _fromRow(row);
      }
      _loaded = true;
      trackers.value = Map.unmodifiable(map);
      return trackers.value;
    }();

    _inFlightLoad = future;
    future.whenComplete(() {
      if (identical(_inFlightLoad, future)) {
        _inFlightLoad = null;
      }
    });
    return future;
  }

  /// Serializes write operations so overlapping mutations never read stale
  /// in-memory state or overwrite each other in SQLite.
  Future<T> _enqueueMutation<T>(Future<T> Function() action) {
    final prev = _mutationQueue;
    final Future<T> run = prev == null
        ? action()
        : prev.catchError((_) {}).then((_) => action());
    final done = run.then((_) {}, onError: (_) {});
    _mutationQueue = done;
    done.whenComplete(() {
      if (identical(_mutationQueue, done)) {
        _mutationQueue = null;
      }
    });
    return run;
  }

  /// Starts tracking [novenaId] if not already tracked, or updates its intention.
  Future<NovenaProgress> startOrUpdateIntention(
    String novenaId, {
    String? intention,
    int? initialDay,
  }) {
    return _enqueueMutation(() async {
      await load();
      final now = TimeHelper.now();
      final existing = trackers.value[novenaId];
      final normalizedIntention = intention?.trim();
      final next = existing != null
          ? existing.copyWith(
              intention: normalizedIntention ?? existing.intention,
              currentDay: initialDay != null
                  ? initialDay.clamp(1, Novena.kTotalDays)
                  : existing.currentDay,
              updatedAt: now,
            )
          : NovenaProgress(
              novenaId: novenaId,
              intention: normalizedIntention ?? '',
              completedDays: const <int>{},
              currentDay: (initialDay ?? 1).clamp(1, Novena.kTotalDays),
              startedAt: now,
              updatedAt: now,
            );
      await _persist(next);
      return next;
    });
  }

  /// Toggles completion status of [day] (1..9) for [novenaId].
  ///
  /// When marking [day] complete, automatically advances `currentDay` to the
  /// next incomplete day so returning users land seamlessly on their next day.
  Future<NovenaProgress> toggleDayComplete(String novenaId, int day) {
    return _enqueueMutation(() async {
      await load();
      final clamped = day.clamp(1, Novena.kTotalDays);
      final now = TimeHelper.now();
      final existing =
          trackers.value[novenaId] ??
          NovenaProgress(
            novenaId: novenaId,
            intention: '',
            completedDays: const <int>{},
            currentDay: clamped,
            startedAt: now,
            updatedAt: now,
          );

      final updatedDays = Set<int>.from(existing.completedDays);
      final wasDone = updatedDays.contains(clamped);
      if (wasDone) {
        updatedDays.remove(clamped);
      } else {
        updatedDays.add(clamped);
      }

      final isNowComplete = updatedDays.length >= Novena.kTotalDays;
      int nextDay = clamped;
      if (!wasDone) {
        // Advance to the next incomplete day after [clamped], wrapping if earlier days remain.
        nextDay = clamped;
        for (int d = clamped + 1; d <= Novena.kTotalDays; d++) {
          if (!updatedDays.contains(d)) {
            nextDay = d;
            break;
          }
        }
        if (nextDay == clamped && !isNowComplete) {
          for (int d = 1; d < clamped; d++) {
            if (!updatedDays.contains(d)) {
              nextDay = d;
              break;
            }
          }
        }
      }

      final next = NovenaProgress(
        novenaId: novenaId,
        intention: existing.intention,
        completedDays: Set.unmodifiable(updatedDays),
        currentDay: nextDay,
        startedAt: existing.startedAt,
        updatedAt: now,
        completedAt: isNowComplete ? (existing.completedAt ?? now) : null,
      );
      await _persist(next);
      return next;
    });
  }

  /// Resets progress for [novenaId] back to Day 1, optionally preserving [intention].
  Future<NovenaProgress> restart(String novenaId, {bool keepIntention = true}) {
    return _enqueueMutation(() async {
      await load();
      final now = TimeHelper.now();
      final existing = trackers.value[novenaId];
      final next = NovenaProgress(
        novenaId: novenaId,
        intention: keepIntention ? (existing?.intention ?? '') : '',
        completedDays: const <int>{},
        currentDay: 1,
        startedAt: now,
        updatedAt: now,
        completedAt: null,
      );
      await _persist(next);
      return next;
    });
  }

  /// Stops tracking [novenaId] and deletes its tracker row from SQLite.
  Future<void> remove(String novenaId) {
    return _enqueueMutation(() async {
      await load();
      final startResetVersion = _resetVersion;
      _mutationVersion++;
      await BibleDatabaseHelper.db.deleteNovenaTracker(novenaId);
      if (_resetVersion != startResetVersion) return;
      final updated = Map<String, NovenaProgress>.from(trackers.value)
        ..remove(novenaId);
      trackers.value = Map.unmodifiable(updated);
      await _syncNotificationSafely();
    });
  }

  Future<void> _persist(NovenaProgress progress) async {
    final startResetVersion = _resetVersion;
    _mutationVersion++;
    await BibleDatabaseHelper.db.upsertNovenaTracker(
      novenaId: progress.novenaId,
      intention: progress.intention,
      completedDays: NovenaProgress.serializeCompletedDays(
        progress.completedDays,
      ),
      currentDay: progress.currentDay,
      startedAt: progress.startedAt,
      updatedAt: progress.updatedAt,
      completedAt: progress.completedAt,
    );
    if (_resetVersion != startResetVersion) return;
    final updated = Map<String, NovenaProgress>.from(trackers.value)
      ..[progress.novenaId] = progress;
    trackers.value = Map.unmodifiable(updated);
    await _syncNotificationSafely();
  }

  Future<void> _syncNotificationSafely() async {
    try {
      await NotificationService.syncNovenaNotification();
    } catch (e) {
      debugPrint('NovenaTrackerController notification sync failed: $e');
    }
  }

  static NovenaProgress _fromRow(NovenaTracker row) {
    return NovenaProgress(
      novenaId: row.novenaId,
      intention: row.intention,
      completedDays: Set.unmodifiable(
        NovenaProgress.parseCompletedDays(row.completedDays),
      ),
      currentDay: row.currentDay.clamp(1, Novena.kTotalDays),
      startedAt: row.startedAt,
      updatedAt: row.updatedAt,
      completedAt: row.completedAt,
    );
  }

  @visibleForTesting
  void resetForTesting() {
    _resetVersion++;
    _mutationVersion = 0;
    _loaded = false;
    _inFlightLoad = null;
    _mutationQueue = null;
    trackers.value = const <String, NovenaProgress>{};
  }
}
