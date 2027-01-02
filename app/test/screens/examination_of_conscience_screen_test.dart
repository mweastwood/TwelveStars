import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/conscience/examination_draft_controller.dart';
import 'package:twelve_stars/logic/conscience/examination_models.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/thematic_models.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/screens/examination_of_conscience_screen.dart';
import 'package:twelve_stars/widgets/conscience/confession_guide_view.dart';
import 'package:twelve_stars/widgets/conscience/examination_hub_view.dart';
import 'package:twelve_stars/widgets/conscience/examination_questions_view.dart';

Prayer _mockActOfContritionPrayer() {
  return Prayer.mock(
    id: 'act_of_contrition',
    defaultTitle: 'Act of Contrition',
    hasAmen: true,
    translations: {
      PrayerLanguage.english: [
        PrayerTranslation(
          title: 'Act of Contrition',
          text:
              'O my God, I am heartily sorry for having offended Thee, and I detest all my sins because of Thy just punishments, but most of all because they offend Thee, my God, who art all good and deserving of all my love. I firmly resolve with the help of Thy grace to sin no more and to avoid the near occasion of sin.',
        ),
      ],
      PrayerLanguage.latin: [
        PrayerTranslation(
          title: 'Actus Contritionis',
          text:
              'Deus meus, ex toto corde paenitet me omnium meorum peccatorum, eaque detestor.',
        ),
      ],
      PrayerLanguage.traditionalChinese: [
        PrayerTranslation(title: '痛悔經', text: '我的天主，我的慈父，我犯罪得罪了您，求您垂憐我，寬赦我。'),
      ],
    },
  );
}

void main() {
  late BibleDatabase testDb;
  late BibleDatabase? previousDb;

  setUp(() {
    previousDb = BibleDatabaseHelper.db;
    testDb = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = testDb;
    PrayerDatabase.mockPrayers = [_mockActOfContritionPrayer()];
    PrayerDatabase.mockSettings = UserSettings();
    UserSettingsController.instance.resetForTesting();
    ExaminationDraftController.mockDraft = null;
    ExaminationDraftController.skipPersistenceForTesting = false;
    ExaminationDraftController.noteDebounceDuration = Duration.zero;
    ExaminationDraftController.instance.resetForTesting();
  });

  tearDown(() async {
    ExaminationDraftController.instance.resetForTesting();
    ExaminationDraftController.mockDraft = null;
    ExaminationDraftController.skipPersistenceForTesting = false;
    ExaminationDraftController.noteDebounceDuration = const Duration(
      milliseconds: 300,
    );
    PrayerDatabase.mockPrayers = null;
    PrayerDatabase.mockSettings = null;
    UserSettingsController.instance.resetForTesting();
    BibleDatabaseHelper.db = previousDb;
    await testDb.close();
  });

  group('ExaminationOfConscienceScreen', () {
    testWidgets(
      'full flow: Hub -> examination questions -> recording responses & custom note -> Guided Confession -> Act of Contrition -> Erase',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 900));
        addTearDown(() async => tester.binding.setSurfaceSize(null));

        BiblePassageLink? openedBibleLink;

        await tester.pumpWidget(
          MaterialApp(
            home: ExaminationOfConscienceScreen(
              onOpenBibleLink: (link) => openedBibleLink = link,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Hub renders without any SegmentedButton.
        expect(find.byType(SegmentedButton), findsNothing);
        expect(find.text('Examine Your Conscience'), findsOneWidget);
        expect(find.text('The Ten Commandments'), findsOneWidget);
        expect(find.text('The Seven Deadly Sins'), findsOneWidget);
        expect(find.text('Brief & Frequent Examen'), findsOneWidget);

        // Expand "How to Make a Good Confession (5 Steps)".
        await tester.tap(
          find.byKey(const Key('examination_five_steps_toggle')),
        );
        await tester.pumpAndSettle();
        expect(find.text('1. Examination of Conscience'), findsOneWidget);
        expect(find.text('5. Satisfaction (Penance)'), findsOneWidget);

        // Select Time Since Last Confession ("1 month").
        final oneMonthChip = find.byKey(const Key('time_since_1_month'));
        await tester.scrollUntilVisible(oneMonthChip, 250);
        await tester.ensureVisible(oneMonthChip);
        await tester.pumpAndSettle();
        await tester.tap(oneMonthChip);
        await tester.pumpAndSettle();

        // Start Brief & Frequent Examen guide.
        final dailyGuideCard = find.byKey(
          const Key('examination_guide_daily_examen'),
        );
        await tester.ensureVisible(dailyGuideCard);
        await tester.pumpAndSettle();
        await tester.tap(dailyGuideCard);
        await tester.pumpAndSettle();

        expect(find.text('Love of God'), findsWidgets);
        expect(find.text('Section 1 of 4'), findsOneWidget);

        // Tap Scripture link on section header.
        await tester.tap(
          find.byKey(const Key('examination_scripture_link_de_god')),
        );
        await tester.pump();
        expect(openedBibleLink?.bookName, equals('Psalms'));
        expect(openedBibleLink?.chapter, equals(50));

        // Mark Q1 as "Confess", increment count to 3x, and type private note.
        await tester.tap(
          find.byKey(const Key('examination_confess_de_god_prayer')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('examination_inc_de_god_prayer')),
        );
        await tester.tap(
          find.byKey(const Key('examination_inc_de_god_prayer')),
        );
        await tester.pumpAndSettle();
        expect(find.text('3×'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('examination_note_de_god_prayer')),
          'Missed morning prayer twice',
        );
        await tester.pumpAndSettle();

        // Mark Q2 as "No".
        final verticalScrollable = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        final clearQ2 = find.byKey(const Key('examination_clear_de_god_mass'));
        await tester.scrollUntilVisible(
          clearQ2,
          200,
          scrollable: verticalScrollable,
        );
        await tester.ensureVisible(clearQ2);
        await tester.pumpAndSettle();
        await tester.tap(clearQ2);
        await tester.pumpAndSettle();

        // Jump to final section (Duties & Omissions) via section pill and add custom item.
        final lastPill = find.byKey(
          const Key('examination_section_pill_de_duties'),
        );
        await tester.ensureVisible(lastPill);
        await tester.pumpAndSettle();
        await tester.tap(lastPill);
        await tester.pumpAndSettle();
        expect(find.text('Section 4 of 4'), findsOneWidget);

        final customField = find.byKey(
          const Key('examination_custom_item_field'),
        );
        await tester.scrollUntilVisible(
          customField,
          250,
          scrollable: verticalScrollable,
        );
        await tester.ensureVisible(customField);
        await tester.pumpAndSettle();
        await tester.enterText(customField, 'Impatient while driving');
        await tester.tap(
          find.byKey(const Key('examination_add_custom_item_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Impatient while driving'), findsOneWidget);

        // Advance into Guided Confession walkthrough.
        await tester.tap(
          find.byKey(const Key('examination_next_section_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Confession Guide'), findsOneWidget);
        expect(
          find.textContaining('It has been 1 month since my last confession'),
          findsOneWidget,
        );

        // Switching back to edit questions preserves Section 4 of 4.
        await tester.tap(
          find.byKey(const Key('confession_guide_edit_questions_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Section 4 of 4'), findsOneWidget);

        // Return to Confession Guide via top bar badge button.
        await tester.tap(find.byKey(const Key('examination_top_confess_chip')));
        await tester.pumpAndSettle();

        // Step 2 displays recorded sin, count, note, and custom item.
        expect(
          find.text('I neglected prayer and lacked gratitude toward God.'),
          findsOneWidget,
        );
        expect(find.text('Approximate count: 3×'), findsOneWidget);
        expect(find.text('Note: Missed morning prayer twice'), findsOneWidget);
        expect(find.text('Impatient while driving'), findsOneWidget);

        // Check off first confessed item.
        await tester.tap(
          find.byKey(const Key('confession_item_de_god_prayer')),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('1 of 2 confessed'), findsOneWidget);

        // Enter penance note in Step 3.
        final guideScrollable = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        final penanceField = find.byKey(
          const Key('confession_penance_note_field'),
        );
        await tester.scrollUntilVisible(
          penanceField,
          250,
          scrollable: guideScrollable,
        );
        await tester.ensureVisible(penanceField);
        await tester.pumpAndSettle();
        await tester.enterText(penanceField, '3 Hail Marys');
        await tester.pumpAndSettle();

        // Step 4: Act of Contrition renders English, Latin, and Traditional Chinese cleanly.
        final actText = find.byKey(
          const Key('confession_act_of_contrition_text'),
        );
        await tester.scrollUntilVisible(
          actText,
          250,
          scrollable: guideScrollable,
        );
        await tester.ensureVisible(actText);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('O my God, I am heartily sorry'),
          findsOneWidget,
        );
        expect(find.textContaining('Amen.'), findsWidgets);

        final latinChip = find.byKey(const Key('contrition_lang_latin'));
        await tester.ensureVisible(latinChip);
        await tester.pumpAndSettle();
        await tester.tap(latinChip);
        await tester.pumpAndSettle();
        expect(find.textContaining('Deus meus, ex toto corde'), findsOneWidget);

        final zhChip = find.byKey(
          const Key('contrition_lang_traditionalChinese'),
        );
        await tester.ensureVisible(zhChip);
        await tester.pumpAndSettle();
        await tester.tap(zhChip);
        await tester.pumpAndSettle();
        expect(find.textContaining('寬赦我。亞孟。'), findsOneWidget);
        expect(find.textContaining(' 亞孟.'), findsNothing);

        // Step 6: Erase all notes on completion.
        final eraseBtn = find.byKey(
          const Key('confession_erase_complete_button'),
        );
        await tester.scrollUntilVisible(
          eraseBtn,
          300,
          scrollable: guideScrollable,
        );
        await tester.ensureVisible(eraseBtn);
        await tester.pumpAndSettle();
        expect(find.text('3 Hail Marys'), findsWidgets);
        await tester.tap(eraseBtn);
        await tester.pumpAndSettle();

        // Confirm dialog erases everything and transitions to Go in Peace screen.
        expect(find.text('Erase Examination Notes?'), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(FilledButton, 'Erase All Notes'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Go in Peace'), findsWidgets);
        expect(
          ExaminationDraftController.instance.draft.value.hasAnyActivity,
          isFalse,
        );

        // Return to Hub shows clean slate with no active session banner.
        await tester.tap(
          find.byKey(const Key('examination_complete_return_hub_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('examination_active_session_card')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'persists recorded responses across screen unmount/remount and pre-selects primaryLanguage from UserSettingsController',
      (tester) async {
        PrayerDatabase.mockSettings = UserSettings(
          primaryLanguageCode: PrayerLanguage.traditionalChinese.code,
        );
        UserSettingsController.instance.resetForTesting();
        await UserSettingsController.instance.load();

        await tester.pumpWidget(
          const MaterialApp(
            home: ExaminationOfConscienceScreen(key: ValueKey('first_mount')),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('examination_guide_ten_commandments')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('examination_confess_tc_1_prayer')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('examination_note_tc_1_prayer')),
          'Persisted note',
        );
        await tester.pumpAndSettle();

        // Unmount screen, reset in-memory controller, and remount from SQLite.
        await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
        await tester.pumpAndSettle();
        ExaminationDraftController.instance.resetForTesting();

        await tester.pumpWidget(
          const MaterialApp(
            home: ExaminationOfConscienceScreen(
              key: ValueKey('second_mount'),
              initialStage: ExaminationStage.confess,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ConfessionGuideView), findsOneWidget);
        expect(find.text('Note: Persisted note'), findsOneWidget);

        // Act of Contrition starts in Traditional Chinese from UserSettingsController.
        final guideScrollable = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        final actText = find.byKey(
          const Key('confession_act_of_contrition_text'),
        );
        await tester.scrollUntilVisible(
          actText,
          250,
          scrollable: guideScrollable,
        );
        expect(find.textContaining('寬赦我。亞孟。'), findsOneWidget);
      },
    );

    testWidgets(
      'system back (PopScope) from examine and confess returns to Hub while preserving recorded items',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: ExaminationOfConscienceScreen()),
        );
        await tester.pumpAndSettle();

        // Start Ten Commandments and mark a question.
        await tester.tap(
          find.byKey(const Key('examination_guide_ten_commandments')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('examination_confess_tc_1_prayer')),
        );
        await tester.pumpAndSettle();

        // System back from examine returns to Hub with active session banner.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Examine Your Conscience'), findsOneWidget);
        expect(
          find.byKey(const Key('examination_active_session_card')),
          findsOneWidget,
        );
        expect(find.text('1 item marked for confession'), findsOneWidget);

        // Open Confession Guide and use system back -> returns to Hub.
        await tester.tap(
          find.byKey(const Key('examination_resume_confess_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Confession Guide'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Examine Your Conscience'), findsOneWidget);
      },
    );

    testWidgets(
      'renders cleanly without overflow at 320x640 @ 2.0x textScale in RTL across Hub, Questions, Confession Guide, Erase Dialog, and Go in Peace',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() async => tester.binding.setSurfaceSize(null));

        await ExaminationDraftController.instance.selectGuide(
          ExaminationGuideId.dailyExamen,
        );
        await ExaminationDraftController.instance.setTimeSinceConfession(
          '1 month',
        );
        await ExaminationDraftController.instance.setResponseStatus(
          'de_god_prayer',
          ExaminationResponseStatus.confess,
        );
        await ExaminationDraftController.instance.setResponseCount(
          'de_god_prayer',
          2,
        );

        Widget wrapRtl(Widget child) {
          return MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 640),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: child,
              ),
            ),
          );
        }

        // 1. Hub (with unique key)
        await tester.pumpWidget(
          wrapRtl(
            const ExaminationOfConscienceScreen(key: ValueKey('rtl_hub')),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ExaminationHubView), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2. Questions (with unique key so ExaminationQuestionsView actually mounts)
        await tester.pumpWidget(
          wrapRtl(
            const ExaminationOfConscienceScreen(
              key: ValueKey('rtl_examine'),
              initialStage: ExaminationStage.examine,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ExaminationQuestionsView), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Jump to last section and verify CustomItemsCard stacks cleanly at 320px/2.0x.
        final lastPill = find.byKey(
          const Key('examination_section_pill_de_duties'),
        );
        await tester.ensureVisible(lastPill);
        await tester.pumpAndSettle();
        await tester.tap(lastPill);
        await tester.pumpAndSettle();
        final qScrollable = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.byKey(const Key('examination_custom_item_field')),
          200,
          scrollable: qScrollable,
        );
        expect(tester.takeException(), isNull);

        // 3. Confession Guide (with unique key) + quick-add + Erase Dialog + Go in Peace
        await tester.pumpWidget(
          wrapRtl(
            const ExaminationOfConscienceScreen(
              key: ValueKey('rtl_confess'),
              initialStage: ExaminationStage.confess,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ConfessionGuideView), findsOneWidget);
        expect(tester.takeException(), isNull);

        final cScrollable = find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first;
        final quickAddToggle = find.byKey(
          const Key('confession_quick_add_toggle'),
        );
        await tester.scrollUntilVisible(
          quickAddToggle,
          200,
          scrollable: cScrollable,
        );
        await tester.ensureVisible(quickAddToggle);
        await tester.pumpAndSettle();
        await tester.tap(quickAddToggle);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final eraseBtn = find.byKey(
          const Key('confession_erase_complete_button'),
        );
        await tester.scrollUntilVisible(eraseBtn, 250, scrollable: cScrollable);
        await tester.ensureVisible(eraseBtn);
        await tester.pumpAndSettle();
        await tester.tap(eraseBtn);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(FilledButton, 'Erase All Notes'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Go in Peace'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
