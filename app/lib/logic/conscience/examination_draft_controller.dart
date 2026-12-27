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
  int _mutationVersion = 0;
  int _resetVersion = 0;
  int _customIdCounter = 0;

  @visibleForTesting
  static ExaminationDraft? mockDraft;

  @visibleForTesting
  static bool skipPersistenceForTesting = false;

  @visibleForTesting
  void resetForTesting() {
    _resetVersion++;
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
    } catch (_) {
      _loaded = true;
      return draft.value;
    }
  }

  Future<void> _applyUpdate(
    ExaminationDraft Function(ExaminationDraft current) transform,
  ) {
    final next = transform(draft.value).copyWith(updatedAt: DateTime.now());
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
    final resetVersion = _resetVersion;
    return _enqueuePersistence(() async {
      if (_resetVersion != resetVersion) return;
      await BibleDatabaseHelper.db.upsertConscienceDraft(
        guideId: next.guideId.id,
        timeSinceConfession: next.timeSinceConfession,
        responsesJson: next.encodeResponsesJson(),
        customItemsJson: next.encodeCustomItemsJson(),
        penanceNote: next.penanceNote,
        updatedAt: next.updatedAt,
      );
    });
  }

  Future<void> _enqueuePersistence(Future<void> Function() action) {
    final prev = _mutationQueue ?? Future<void>.value();
    final next = prev.catchError((_) {}).then((_) => action());
    _mutationQueue = next;
    return next;
  }

  Future<void> selectGuide(ExaminationGuideId guideId) {
    if (draft.value.guideId == guideId) return Future.value();
    return _applyUpdate((current) => current.copyWith(guideId: guideId));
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
      final updated = Map<String, ExaminationResponse>.from(current.responses);
      if (status == ExaminationResponseStatus.unanswered) {
        updated.remove(questionId);
      } else {
        final existing = updated[questionId];
        updated[questionId] = existing != null
            ? existing.copyWith(
                status: status,
                confessed: status == ExaminationResponseStatus.confess
                    ? existing.confessed
                    : false,
              )
            : ExaminationResponse(status: status);
      }
      return current.copyWith(responses: Map.unmodifiable(updated));
    });
  }

  Future<void> setResponseCount(String questionId, int count) {
    return _applyUpdate((current) {
      final existing = current.responses[questionId];
      if (existing == null || !existing.isMarkedToConfess) return current;
      final updated = Map<String, ExaminationResponse>.from(current.responses);
      updated[questionId] = existing.copyWith(count: count);
      return current.copyWith(responses: Map.unmodifiable(updated));
    });
  }

  Future<void> adjustResponseCount(String questionId, int delta) {
    return _applyUpdate((current) {
      final existing = current.responses[questionId];
      if (existing == null || !existing.isMarkedToConfess) return current;
      final updated = Map<String, ExaminationResponse>.from(current.responses);
      updated[questionId] = existing.copyWith(count: existing.count + delta);
      return current.copyWith(responses: Map.unmodifiable(updated));
    });
  }

  Future<void> setResponseNote(String questionId, String note) {
    return _applyUpdate((current) {
      final existing = current.responses[questionId];
      if (existing == null || !existing.isMarkedToConfess) return current;
      final updated = Map<String, ExaminationResponse>.from(current.responses);
      updated[questionId] = existing.copyWith(note: note);
      return current.copyWith(responses: Map.unmodifiable(updated));
    });
  }

  Future<void> toggleQuestionConfessed(String questionId) {
    return _applyUpdate((current) {
      final existing = current.responses[questionId];
      if (existing == null || !existing.isMarkedToConfess) return current;
      final updated = Map<String, ExaminationResponse>.from(current.responses);
      updated[questionId] = existing.copyWith(confessed: !existing.confessed);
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
      final updated = current.customItems
          .where((item) => item.id != itemId)
          .toList(growable: false);
      return current.copyWith(customItems: List.unmodifiable(updated));
    });
  }

  Future<void> setPenanceNote(String note) {
    if (draft.value.penanceNote == note) return Future.value();
    return _applyUpdate((current) => current.copyWith(penanceNote: note));
  }

  /// Atomically deletes all recorded examination responses, custom notes,
  /// timeframe, and penance note from memory and on-device SQLite storage.
  Future<void> eraseAll() {
    _loaded = true;
    _mutationVersion++;
    draft.value = ExaminationDraft.empty;
    if (mockDraft != null) {
      mockDraft = ExaminationDraft.empty;
      return Future.value();
    }
    if (skipPersistenceForTesting) {
      return Future.value();
    }
    final resetVersion = _resetVersion;
    return _enqueuePersistence(() async {
      if (_resetVersion != resetVersion) return;
      await BibleDatabaseHelper.db.clearConscienceDraft();
    });
  }
}
