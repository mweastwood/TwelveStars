import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/conscience/examination_models.dart';

/// Persists the user's private Examination of Conscience draft strictly on this
/// device in [BibleDatabase] (`conscience_drafts`) and supports atomic one-tap
/// erasure upon completing confession.
class ExaminationDraftController {
  static final ExaminationDraftController instance =
      ExaminationDraftController._();

  ExaminationDraftController._();

  final ValueNotifier<ExaminationDraft> draft = ValueNotifier(
    ExaminationDraft.empty,
  );

  bool _loaded = false;
  Future<ExaminationDraft>? _inFlightLoad;
  Future<void>? _mutationQueue;
  Timer? _debounceTimer;
  Completer<void>? _debounceCompleter;
  int _mutationVersion = 0;
  int _resetVersion = 0;
  int _customIdCounter = 0;

  @visibleForTesting
  static ExaminationDraft? mockDraft;

  @visibleForTesting
  static bool skipPersistenceForTesting = false;

  /// Optional test hook overriding the debounce duration for note writes.
  @visibleForTesting
  static Duration noteDebounceDuration = const Duration(milliseconds: 300);

  @visibleForTesting
  void resetForTesting() {
    _resetVersion++;
    _debounceTimer?.cancel();
    _debounceTimer = null;
    if (_debounceCompleter != null && !_debounceCompleter!.isCompleted) {
      _debounceCompleter!.complete();
    }
    _debounceCompleter = null;
    _loaded = false;
    _inFlightLoad = null;
    _mutationQueue = null;
    _mutationVersion = 0;
    _customIdCounter = 0;
    draft.value = ExaminationDraft.empty;
  }

  Future<ExaminationDraft> load({bool force = false}) {
    if (mockDraft != null) {
      draft.value = mockDraft!;
      _loaded = true;
      return Future.value(mockDraft!);
    }
    if (skipPersistenceForTesting) {
      _loaded = true;
      return Future.value(draft.value);
    }
    if (_loaded && !force) {
      return Future.value(draft.value);
    }
    if (_inFlightLoad != null && !force) {
      return _inFlightLoad!;
    }

    final loadResetVersion = _resetVersion;
    final loadMutationVersion = _mutationVersion;
    final future = _loadFromDatabase(
      loadResetVersion: loadResetVersion,
      loadMutationVersion: loadMutationVersion,
    );
    _inFlightLoad = future;
    return future.whenComplete(() {
      if (identical(_inFlightLoad, future)) {
        _inFlightLoad = null;
      }
    });
  }

  Future<ExaminationDraft> _loadFromDatabase({
    required int loadResetVersion,
    required int loadMutationVersion,
  }) async {
    try {
      // Flush any pending debounced text writes and wait for queued DB
      // mutations before reading so reload never observes stale pre-write rows.
      if (_debounceTimer != null) {
        await flushPendingWrites();
      } else if (_mutationQueue != null) {
        await _mutationQueue!.catchError((_) {});
      }
      if (_resetVersion != loadResetVersion ||
          _mutationVersion != loadMutationVersion) {
        return draft.value;
      }
      final row = await BibleDatabaseHelper.db.getConscienceDraft();
      if (_resetVersion != loadResetVersion ||
          _mutationVersion != loadMutationVersion) {
        return draft.value;
      }
      final loaded = row == null
          ? ExaminationDraft.empty
          : ExaminationDraft(
              guideId: ExaminationGuideId.fromId(row.guideId),
              timeSinceConfession: row.timeSinceConfession,
              responses: ExaminationDraft.decodeResponsesJson(
                row.responsesJson,
              ),
              customItems: ExaminationDraft.decodeCustomItemsJson(
                row.customItemsJson,
              ),
              penanceNote: row.penanceNote,
              updatedAt: row.updatedAt,
            );
      draft.value = loaded;
      _loaded = true;
      return loaded;
    } catch (e) {
      // Do NOT mark _loaded = true on transient error so a subsequent load can
      // retry instead of silently overwriting a persisted draft with empty data.
      debugPrint('ExaminationDraftController.load failed: $e');
      return draft.value;
    }
  }

  Future<void> _persistDraftSnapshot(
    ExaminationDraft snapshot,
    int resetVersion,
  ) {
    return _enqueuePersistence(() async {
      if (_resetVersion != resetVersion) return;
      try {
        await BibleDatabaseHelper.db.upsertConscienceDraft(
          guideId: snapshot.guideId.id,
          timeSinceConfession: snapshot.timeSinceConfession,
          responsesJson: snapshot.encodeResponsesJson(),
          customItemsJson: snapshot.encodeCustomItemsJson(),
          penanceNote: snapshot.penanceNote,
          updatedAt: snapshot.updatedAt,
        );
      } catch (e) {
        debugPrint('ExaminationDraftController upsert failed: $e');
      }
    });
  }

  Future<void> _applyUpdate(
    ExaminationDraft Function(ExaminationDraft current) transform, {
    bool debounce = false,
    bool persistIfEmpty = true,
  }) {
    final before = draft.value;
    final transformed = transform(before);
    if (identical(transformed, before)) {
      return Future.value();
    }
    final next = transformed.copyWith(updatedAt: DateTime.now());
    _loaded = true;
    _mutationVersion++;
    draft.value = next;

    if (mockDraft != null) {
      mockDraft = next;
      return Future.value();
    }
    if (skipPersistenceForTesting) {
      return Future.value();
    }
    if (!persistIfEmpty && !next.hasAnyActivity) {
      return Future.value();
    }

    final resetVersion = _resetVersion;
    if (debounce && noteDebounceDuration > Duration.zero) {
      _debounceTimer?.cancel();
      final completer = _debounceCompleter ??= Completer<void>();
      _debounceTimer = Timer(noteDebounceDuration, () {
        _debounceTimer = null;
        final pendingCompleter = _debounceCompleter;
        _debounceCompleter = null;
        if (_resetVersion != resetVersion) {
          if (pendingCompleter != null && !pendingCompleter.isCompleted) {
            pendingCompleter.complete();
          }
          return;
        }
        _persistDraftSnapshot(draft.value, resetVersion).whenComplete(() {
          if (pendingCompleter != null && !pendingCompleter.isCompleted) {
            pendingCompleter.complete();
          }
        });
      });
      return completer.future;
    }

    // Cancel any pending debounced write since this snapshot supersedes it.
    _cancelDebounceAndComplete();
    return _persistDraftSnapshot(next, resetVersion);
  }

  void _cancelDebounceAndComplete() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    final completer = _debounceCompleter;
    _debounceCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  /// Flushes any pending debounced text-note write immediately to SQLite.
  Future<void> flushPendingWrites() {
    if (_debounceTimer == null) {
      return _mutationQueue?.catchError((_) {}) ?? Future.value();
    }
    final resetVersion = _resetVersion;
    _cancelDebounceAndComplete();
    if (mockDraft != null || skipPersistenceForTesting) {
      return Future.value();
    }
    return _persistDraftSnapshot(draft.value, resetVersion);
  }

  Future<void> _enqueuePersistence(Future<void> Function() action) {
    final prev = _mutationQueue ?? Future<void>.value();
    final next = prev.catchError((_) {}).then((_) => action());
    _mutationQueue = next;
    return next;
  }

  Future<void> selectGuide(ExaminationGuideId guideId) {
    if (draft.value.guideId == guideId) return Future.value();
    // Avoid creating an empty DB row if the user merely previews another guide
    // without recording any response, timeframe, note, or penance.
    return _applyUpdate(
      (current) => current.copyWith(guideId: guideId),
      persistIfEmpty: false,
    );
  }

  Future<void> setTimeSinceConfession(String value) {
    final normalized = value.trim();
    if (draft.value.timeSinceConfession == normalized) return Future.value();
    return _applyUpdate(
      (current) => current.copyWith(timeSinceConfession: normalized),
    );
  }

  Future<void> setResponseStatus(
    String questionId,
    ExaminationResponseStatus status,
  ) {
    return _applyUpdate((current) {
      final existing = current.responses[questionId];
      if (status == ExaminationResponseStatus.unanswered) {
        if (existing == null) return current;
        final updated = Map<String, ExaminationResponse>.from(current.responses)
          ..remove(questionId);
        return current.copyWith(responses: Map.unmodifiable(updated));
      }
      if (status == ExaminationResponseStatus.clear) {
        if (existing != null &&
            existing.status == ExaminationResponseStatus.clear &&
            existing.note.isEmpty &&
            existing.count == 1 &&
            !existing.confessed) {
          return current;
        }
        // Clear any previously typed private note and count when switching
        // from Confess -> No so sensitive text never lingers hidden on disk.
        final updated = Map<String, ExaminationResponse>.from(current.responses)
          ..[questionId] = const ExaminationResponse(
            status: ExaminationResponseStatus.clear,
          );
        return current.copyWith(responses: Map.unmodifiable(updated));
      }
      if (existing != null &&
          existing.status == ExaminationResponseStatus.confess) {
        return current;
      }
      final updated = Map<String, ExaminationResponse>.from(current.responses)
        ..[questionId] = const ExaminationResponse(
          status: ExaminationResponseStatus.confess,
        );
      return current.copyWith(responses: Map.unmodifiable(updated));
    });
  }

  Future<void> setResponseCount(String questionId, int count) {
    return _applyUpdate((current) {
      final existing = current.responses[questionId];
      if (existing == null || !existing.isMarkedToConfess) return current;
      final clamped = count < 1 ? 1 : (count > 99 ? 99 : count);
      if (existing.count == clamped) return current;
      final updated = Map<String, ExaminationResponse>.from(current.responses)
        ..[questionId] = existing.copyWith(count: clamped);
      return current.copyWith(responses: Map.unmodifiable(updated));
    });
  }

  Future<void> adjustResponseCount(String questionId, int delta) {
    return _applyUpdate((current) {
      final existing = current.responses[questionId];
      if (existing == null || !existing.isMarkedToConfess) return current;
      final nextCount = (existing.count + delta).clamp(1, 99);
      if (existing.count == nextCount) return current;
      final updated = Map<String, ExaminationResponse>.from(current.responses)
        ..[questionId] = existing.copyWith(count: nextCount);
      return current.copyWith(responses: Map.unmodifiable(updated));
    });
  }

  Future<void> setResponseNote(String questionId, String note) {
    return _applyUpdate((current) {
      final existing = current.responses[questionId];
      if (existing == null || !existing.isMarkedToConfess) return current;
      if (existing.note == note) return current;
      final updated = Map<String, ExaminationResponse>.from(current.responses)
        ..[questionId] = existing.copyWith(note: note);
      return current.copyWith(responses: Map.unmodifiable(updated));
    }, debounce: true);
  }

  Future<void> toggleQuestionConfessed(String questionId) {
    return _applyUpdate((current) {
      final existing = current.responses[questionId];
      if (existing == null || !existing.isMarkedToConfess) return current;
      final updated = Map<String, ExaminationResponse>.from(current.responses)
        ..[questionId] = existing.copyWith(confessed: !existing.confessed);
      return current.copyWith(responses: Map.unmodifiable(updated));
    });
  }

  Future<void> addCustomItem(String text, {int count = 1}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return Future.value();
    final id =
        'custom_${DateTime.now().microsecondsSinceEpoch}_${++_customIdCounter}';
    final clamped = count < 1 ? 1 : (count > 99 ? 99 : count);
    return _applyUpdate((current) {
      final updated = List<CustomConfessionItem>.from(current.customItems)
        ..add(CustomConfessionItem(id: id, text: trimmed, count: clamped));
      return current.copyWith(customItems: List.unmodifiable(updated));
    });
  }

  Future<void> toggleCustomItemConfessed(String itemId) {
    return _applyUpdate((current) {
      if (!current.customItems.any((item) => item.id == itemId)) {
        return current;
      }
      final updated = current.customItems
          .map(
            (item) => item.id == itemId
                ? item.copyWith(confessed: !item.confessed)
                : item,
          )
          .toList(growable: false);
      return current.copyWith(customItems: List.unmodifiable(updated));
    });
  }

  Future<void> removeCustomItem(String itemId) {
    return _applyUpdate((current) {
      if (!current.customItems.any((item) => item.id == itemId)) {
        return current;
      }
      final updated = current.customItems
          .where((item) => item.id != itemId)
          .toList(growable: false);
      return current.copyWith(customItems: List.unmodifiable(updated));
    });
  }

  Future<void> setPenanceNote(String note) {
    if (draft.value.penanceNote == note) return Future.value();
    return _applyUpdate(
      (current) => current.copyWith(penanceNote: note),
      debounce: true,
    );
  }

  /// Atomically deletes all recorded examination responses, custom notes,
  /// timeframe, and penance note from on-device SQLite storage and memory.
  ///
  /// Throws if SQLite deletion fails so the UI never falsely claims private
  /// notes were erased when data remains on disk.
  Future<void> eraseAll() async {
    _cancelDebounceAndComplete();
    if (mockDraft != null) {
      _loaded = true;
      _mutationVersion++;
      draft.value = ExaminationDraft.empty;
      mockDraft = ExaminationDraft.empty;
      return;
    }
    if (skipPersistenceForTesting) {
      _loaded = true;
      _mutationVersion++;
      draft.value = ExaminationDraft.empty;
      return;
    }

    final resetVersion = _resetVersion;
    final eraseMutationVersion = _mutationVersion;
    await _enqueuePersistence(() async {
      if (_resetVersion != resetVersion) return;
      await BibleDatabaseHelper.db.clearConscienceDraft();
    });
    if (_resetVersion != resetVersion ||
        _mutationVersion != eraseMutationVersion) {
      return;
    }
    _loaded = true;
    _mutationVersion++;
    draft.value = ExaminationDraft.empty;
  }
}
