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
      'all three guides have unique section & question IDs and valid copy',
      () {
        final seenSectionIds = <String>{};
        final seenQuestionIds = <String>{};

        expect(ExaminationGuideData.allGuides.length, equals(3));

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

  group('ExaminationDraftController SQLite persistence', () {
    late BibleDatabase testDb;
    late BibleDatabase? previousDb;

    setUp(() {
      previousDb = BibleDatabaseHelper.db;
      testDb = BibleDatabase(NativeDatabase.memory());
      BibleDatabaseHelper.db = testDb;
      ExaminationDraftController.mockDraft = null;
      ExaminationDraftController.skipPersistenceForTesting = false;
      ExaminationDraftController.instance.resetForTesting();
    });

    tearDown(() async {
      ExaminationDraftController.instance.resetForTesting();
      ExaminationDraftController.mockDraft = null;
      ExaminationDraftController.skipPersistenceForTesting = false;
      BibleDatabaseHelper.db = previousDb;
      await testDb.close();
    });

    test(
      'persists responses, custom items, penance, and atomically erases from SQLite',
      () async {
        final controller = ExaminationDraftController.instance;
        await controller.load();
        expect(controller.draft.value.hasAnyActivity, isFalse);

        await controller.selectGuide(ExaminationGuideId.sevenDeadlySins);
        await controller.setTimeSinceConfession('1 month');
        await controller.setResponseStatus(
          'sds_pride_superior',
          ExaminationResponseStatus.confess,
        );
        await controller.setResponseCount('sds_pride_superior', 3);
        await controller.setResponseNote(
          'sds_pride_superior',
          'With coworkers',
        );
        await controller.addCustomItem('Spoke impatiently at dinner');
        await controller.setPenanceNote('5 Hail Marys');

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
  });
}
