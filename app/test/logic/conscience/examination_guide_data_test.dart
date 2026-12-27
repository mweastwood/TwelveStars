import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/conscience/examination_draft_controller.dart';
import 'package:twelve_stars/logic/conscience/examination_guide_data.dart';
import 'package:twelve_stars/logic/conscience/examination_models.dart';
import 'package:twelve_stars/routing/app_router.dart';

void main() {
  group('ExaminationGuideData integrity', () {
    test(
      'all three guides have unique section & question IDs, 10 Commandments 1..10, and valid copy',
      () {
        final seenSectionIds = <String>{};
        final seenQuestionIds = <String>{};

        expect(ExaminationGuideData.allGuides.length, equals(3));
        expect(
          ExaminationGuideData.tenCommandmentsGuide.sections.length,
          equals(10),
        );
        for (int i = 0; i < 10; i++) {
          expect(
            ExaminationGuideData.tenCommandmentsGuide.sections[i].order,
            equals(i + 1),
          );
        }
        expect(
          ExaminationGuideData.sevenDeadlySinsGuide.sections.length,
          equals(7),
        );
        expect(
          ExaminationGuideData.dailyExamenGuide.sections.length,
          equals(4),
        );

        for (final guide in ExaminationGuideData.allGuides) {
          expect(guide.sections, isNotEmpty);
          expect(guide.totalQuestions, greaterThanOrEqualTo(12));

          for (final section in guide.sections) {
            expect(seenSectionIds.add(section.id), isTrue, reason: section.id);
            expect(section.title.trim(), isNotEmpty);
            expect(section.subtitle.trim(), isNotEmpty);
            expect(section.questions, isNotEmpty);

            if (section.bibleLink != null) {
              final path = AppRoutes.biblePathForLink(section.bibleLink!);
              expect(
                path,
                isNotNull,
                reason:
                    'Section ${section.id} Bible link ${section.bibleLink!.citation} must resolve',
              );
            }

            for (final q in section.questions) {
              expect(seenQuestionIds.add(q.id), isTrue, reason: q.id);
              expect(q.prompt.trim(), isNotEmpty);
              expect(q.prompt.trim().endsWith('?'), isTrue, reason: q.id);
              expect(q.confessionPhrase.trim(), isNotEmpty);
            }
          }
        }
      },
    );

    test(
      'buildOpeningGreeting handles empty, timeframe, and first confession',
      () {
        expect(
          ExaminationGuideData.buildOpeningGreeting(''),
          contains('[time] since my last confession'),
        );
        expect(
          ExaminationGuideData.buildOpeningGreeting('1 month'),
          contains('It has been 1 month since my last confession'),
        );
        expect(
          ExaminationGuideData.buildOpeningGreeting('First confession'),
          contains('This is my first confession'),
        );
      },
    );

    test(
      'ExaminationDraft JSON encoding/decoding round-trips and tolerates corruption',
      () {
        final draft = ExaminationDraft(
          guideId: ExaminationGuideId.sevenDeadlySins,
          timeSinceConfession: '2 weeks',
          responses: const {
            'sds_pride_superior': ExaminationResponse(
              status: ExaminationResponseStatus.confess,
              count: 3,
              note: 'At work',
              confessed: true,
            ),
            'sds_pride_stubborn': ExaminationResponse(
              status: ExaminationResponseStatus.clear,
            ),
            'ignored_unanswered': ExaminationResponse(
              status: ExaminationResponseStatus.unanswered,
            ),
          },
          customItems: const [
            CustomConfessionItem(
              id: 'c1',
              text: 'Spoke harshly to my brother',
              count: 2,
              confessed: true,
            ),
          ],
          penanceNote: '3 Hail Marys',
        );

        final decodedResponses = ExaminationDraft.decodeResponsesJson(
          draft.encodeResponsesJson(),
        );
        expect(decodedResponses.length, equals(2));
        expect(decodedResponses['sds_pride_superior']!.count, equals(3));
        expect(decodedResponses['sds_pride_superior']!.note, equals('At work'));
        expect(decodedResponses['sds_pride_superior']!.confessed, isTrue);
        expect(
          decodedResponses['sds_pride_stubborn']!.status,
          equals(ExaminationResponseStatus.clear),
        );
        expect(decodedResponses.containsKey('ignored_unanswered'), isFalse);

        final decodedCustom = ExaminationDraft.decodeCustomItemsJson(
          draft.encodeCustomItemsJson(),
        );
        expect(decodedCustom.length, equals(1));
        expect(decodedCustom.first.text, equals('Spoke harshly to my brother'));
        expect(decodedCustom.first.count, equals(2));
        expect(decodedCustom.first.confessed, isTrue);

        // Corrupt JSON falls back safely without throwing.
        expect(ExaminationDraft.decodeResponsesJson('{not-json'), isEmpty);
        expect(ExaminationDraft.decodeCustomItemsJson('not-a-list'), isEmpty);

        // Count clamping protects against out-of-range persisted values.
        final clamped = ExaminationResponse.fromJson({
          'status': 'confess',
          'count': 500,
        });
        expect(clamped.count, equals(99));
        final clampedLow = ExaminationResponse.fromJson({
          'status': 'confess',
          'count': -4,
        });
        expect(clampedLow.count, equals(1));
      },
    );

    test(
      'resolveMarkedItems orders active guide items first, then other guides, then custom items',
      () {
        final draft = ExaminationDraft(
          guideId: ExaminationGuideId.dailyExamen,
          responses: const {
            'tc_3_mass': ExaminationResponse(
              status: ExaminationResponseStatus.confess,
              count: 1,
            ),
            'de_god_prayer': ExaminationResponse(
              status: ExaminationResponseStatus.confess,
              count: 4,
              note: 'Rushed night prayer',
            ),
            'de_neighbor_patience': ExaminationResponse(
              status: ExaminationResponseStatus.clear,
            ),
          },
          customItems: const [
            CustomConfessionItem(id: 'custom_1', text: 'Custom reflection'),
          ],
        );

        final resolved = ExaminationGuideData.resolveMarkedItems(draft);
        expect(resolved.length, equals(3));
        expect(resolved[0].id, equals('de_god_prayer'));
        expect(resolved[0].count, equals(4));
        expect(resolved[0].note, equals('Rushed night prayer'));
        expect(resolved[1].id, equals('tc_3_mass'));
        expect(resolved[2].isCustom, isTrue);
        expect(resolved[2].statement, equals('Custom reflection'));
      },
    );
  });

  group('ExaminationDraftController SQLite persistence & error resilience', () {
    late BibleDatabase testDb;
    late BibleDatabase? previousDb;

    setUp(() {
      previousDb = BibleDatabaseHelper.db;
      testDb = BibleDatabase(NativeDatabase.memory());
      BibleDatabaseHelper.db = testDb;
      ExaminationDraftController.mockDraft = null;
      ExaminationDraftController.skipPersistenceForTesting = false;
      ExaminationDraftController.noteDebounceDuration = const Duration(
        milliseconds: 20,
      );
      ExaminationDraftController.instance.resetForTesting();
    });

    tearDown(() async {
      ExaminationDraftController.instance.resetForTesting();
      ExaminationDraftController.mockDraft = null;
      ExaminationDraftController.skipPersistenceForTesting = false;
      ExaminationDraftController.noteDebounceDuration = const Duration(
        milliseconds: 300,
      );
      BibleDatabaseHelper.db = previousDb;
      await testDb.close();
    });

    test(
      'persists responses, debounced notes, custom items, penance, and atomically erases from SQLite',
      () async {
        final controller = ExaminationDraftController.instance;
        await controller.load();
        expect(controller.draft.value.hasAnyActivity, isFalse);

        // Selecting a guide alone must NOT create an empty SQLite row.
        await controller.selectGuide(ExaminationGuideId.sevenDeadlySins);
        expect(await testDb.getConscienceDraft(), isNull);

        await controller.setTimeSinceConfession('1 month');
        await controller.setResponseStatus(
          'sds_pride_superior',
          ExaminationResponseStatus.confess,
        );
        await controller.setResponseCount('sds_pride_superior', 3);
        // Debounced text writes flush cleanly on flushPendingWrites / reload.
        final noteFuture = controller.setResponseNote(
          'sds_pride_superior',
          'With coworkers',
        );
        await controller.addCustomItem('Spoke impatiently at dinner');
        await noteFuture;
        controller.setPenanceNote('5 Hail Marys');
        await controller.flushPendingWrites();

        // Reload fresh from SQLite to confirm round-trip durability.
        controller.resetForTesting();
        final reloaded = await controller.load(force: true);
        expect(reloaded.guideId, equals(ExaminationGuideId.sevenDeadlySins));
        expect(reloaded.timeSinceConfession, equals('1 month'));
        expect(reloaded.responses['sds_pride_superior']?.count, equals(3));
        expect(
          reloaded.responses['sds_pride_superior']?.note,
          equals('With coworkers'),
        );
        expect(reloaded.customItems.length, equals(1));
        expect(
          reloaded.customItems.first.text,
          equals('Spoke impatiently at dinner'),
        );
        expect(reloaded.penanceNote, equals('5 Hail Marys'));

        // Atomic erase removes everything from memory and SQLite.
        await controller.eraseAll();
        expect(controller.draft.value.hasAnyActivity, isFalse);
        expect(await testDb.getConscienceDraft(), isNull);
      },
    );

    test(
      'switching Confess -> No -> Confess clears sensitive private note and count in memory and SQLite',
      () async {
        final controller = ExaminationDraftController.instance;
        await controller.load();
        await controller.setResponseStatus(
          'tc_1_prayer',
          ExaminationResponseStatus.confess,
        );
        await controller.setResponseCount('tc_1_prayer', 4);
        await controller.setResponseNote('tc_1_prayer', 'Very private note');
        await controller.flushPendingWrites();

        // Switch to No (clear) -> note and count must be erased immediately.
        await controller.setResponseStatus(
          'tc_1_prayer',
          ExaminationResponseStatus.clear,
        );
        final clearEntry = controller.draft.value.responses['tc_1_prayer'];
        expect(clearEntry?.status, equals(ExaminationResponseStatus.clear));
        expect(clearEntry?.note, isEmpty);
        expect(clearEntry?.count, equals(1));

        final persistedRow = await testDb.getConscienceDraft();
        expect(
          persistedRow?.responsesJson,
          isNot(contains('Very private note')),
        );

        // Switching back to Confess starts cleanly at 1x with empty note.
        await controller.setResponseStatus(
          'tc_1_prayer',
          ExaminationResponseStatus.confess,
        );
        final reMarked = controller.draft.value.responses['tc_1_prayer'];
        expect(reMarked?.status, equals(ExaminationResponseStatus.confess));
        expect(reMarked?.count, equals(1));
        expect(reMarked?.note, isEmpty);
      },
    );

    test(
      'transient load failure does not mark loaded and allows retry, and eraseAll failure keeps UI state intact',
      () async {
        final controller = ExaminationDraftController.instance;
        await testDb.upsertConscienceDraft(
          guideId: 'daily_examen',
          timeSinceConfession: '2 weeks',
          responsesJson:
              '{"de_god_prayer":{"status":"confess","count":2,"note":"Keep me"}}',
          customItemsJson: '[]',
          penanceNote: '',
        );

        // Simulate transient DB failure on first load using an opened-then-closed DB.
        final brokenDb = BibleDatabase(NativeDatabase.memory());
        await brokenDb.getConscienceDraft();
        await brokenDb.close();
        BibleDatabaseHelper.db = brokenDb;

        final failedLoad = await controller.load();
        expect(failedLoad.hasAnyActivity, isFalse);

        // Restoring the valid DB allows load() (even without force) to retry.
        BibleDatabaseHelper.db = testDb;
        final recovered = await controller.load();
        expect(recovered.timeSinceConfession, equals('2 weeks'));
        expect(recovered.responses['de_god_prayer']?.note, equals('Keep me'));

        // Simulate DB failure during eraseAll -> throws and keeps UI state.
        BibleDatabaseHelper.db = brokenDb;
        await expectLater(controller.eraseAll(), throwsA(anything));
        expect(controller.draft.value.timeSinceConfession, equals('2 weeks'));
        expect(
          controller.draft.value.responses['de_god_prayer']?.note,
          equals('Keep me'),
        );

        // Restore valid DB -> eraseAll succeeds cleanly.
        BibleDatabaseHelper.db = testDb;
        await controller.eraseAll();
        expect(controller.draft.value.hasAnyActivity, isFalse);
        expect(await testDb.getConscienceDraft(), isNull);
      },
    );

    test(
      'load(force: true) awaits in-flight queued writes and skips no-op updates',
      () async {
        final controller = ExaminationDraftController.instance;
        await controller.load();
        await controller.setResponseStatus(
          'tc_1_prayer',
          ExaminationResponseStatus.confess,
        );

        // No-op count decrement at 1 does not mutate updatedAt.
        final tsBefore = controller.draft.value.updatedAt;
        await controller.adjustResponseCount('tc_1_prayer', -1);
        expect(controller.draft.value.updatedAt, equals(tsBefore));

        // Queue a write then immediately force-reload; reload waits for queue.
        final writeFuture = controller.setTimeSinceConfession('6 months');
        final reloaded = await controller.load(force: true);
        await writeFuture;
        expect(reloaded.timeSinceConfession, equals('6 months'));
      },
    );

    test(
      'flushPendingWrites persists cleared penance note even when hasAnyActivity becomes false',
      () async {
        final controller = ExaminationDraftController.instance;
        await controller.load();

        // Persist only a penance note with no other activity.
        controller.setPenanceNote('3 Hail Marys');
        await controller.flushPendingWrites();
        expect(
          (await testDb.getConscienceDraft())?.penanceNote,
          '3 Hail Marys',
        );

        // Clear the penance note (making hasAnyActivity == false) and flush
        // immediately before the debounce timer fires.
        controller.setPenanceNote('');
        expect(controller.draft.value.hasAnyActivity, isFalse);
        await controller.flushPendingWrites();

        // Reload fresh from SQLite — cleared penance note must NOT resurrect.
        controller.resetForTesting();
        final reloaded = await controller.load(force: true);
        expect(reloaded.penanceNote, isEmpty);
        expect(reloaded.hasAnyActivity, isFalse);
      },
    );
  });
}
