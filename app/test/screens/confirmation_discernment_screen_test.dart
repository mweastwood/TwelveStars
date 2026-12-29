import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/confirmation_discernment.dart';
import 'package:twelve_stars/logic/discernment/confirmation_guide_data.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/screens/confirmation_discernment_screen.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/thematic_quote_browser_screen.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';
import 'package:twelve_stars/widgets/confirmation_bracket_view.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_hub_view.dart';
import 'package:twelve_stars/widgets/saint_details_sheet.dart';

Widget buildTestableWidget({required Widget child}) {
  return MaterialApp(
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E3A8A)),
      useMaterial3: true,
    ),
    home: child,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibleDatabase testDb;

  final samplePatristicQuotes = [
    ThematicPassage(
      bookId: 'on_the_mysteries',
      bookTitle: 'On the Mysteries',
      author: 'St. Ambrose of Milan',
      sectionId: 'ch_7',
      sectionTitle: 'The Spiritual Seal',
      itemIndex: 42,
      primaryTheme: 'sacraments.confirmation',
      keyExcerpt:
          'Recollect that thou hast received the spiritual seal, the spirit '
          'of wisdom and understanding, the spirit of counsel and strength.',
      oneSentenceSummary:
          'St. Ambrose reminds newly confirmed Christians of the sevenfold seal.',
      fullText:
          'Recollect that thou hast received the spiritual seal, the spirit '
          'of wisdom and understanding, the spirit of counsel and strength.',
    ),
    ThematicPassage(
      bookId: 'summa_theologiae_iii',
      bookTitle: 'Summa Theologiae (Tertia Pars)',
      author: 'St. Thomas Aquinas',
      sectionId: 'q_72',
      sectionTitle: 'On the Sacrament of Confirmation',
      itemIndex: 1,
      primaryTheme: 'sacraments.confirmation',
      secondaryThemes: const ['theology.holy_spirit_grace'],
      keyExcerpt:
          'In Confirmation man receives the power to do those things which '
          'pertain to the spiritual combat with the enemies of the Faith.',
      oneSentenceSummary:
          'St. Thomas teaches that Confirmation brings spiritual maturity.',
      fullText:
          'In Confirmation man receives the power to do those things which '
          'pertain to the spiritual combat with the enemies of the Faith.',
    ),
  ];

  setUp(() {
    testDb = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = testDb;
    ThematicHelper.mockPassages = samplePatristicQuotes;
  });

  tearDown(() async {
    ThematicHelper.mockPassages = null;
    SaintDatabase.mockSaints = null;
    await testDb.close();
  });

  Finder hubScrollable() => find
      .descendant(
        of: find.byKey(const Key('confirmation_hub_scroll')),
        matching: find.byType(Scrollable),
      )
      .first;

  Finder thinkerBarScrollable() => find.descendant(
    of: find.byKey(const Key('confirmation_god_thinker_bar')),
    matching: find.byType(Scrollable),
  );

  group('ConfirmationDiscernmentScreen Widget Tests', () {
    testWidgets(
      'lands on 5-part Confirmation Hub, launches quiz & tournament, crowns champion, and preserves champion on return to Hub',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const ConfirmationDiscernmentScreen()),
        );
        await tester.pumpAndSettle();

        // Verify all 5 chapters and quick-jump bar exist in order
        expect(find.text('Confirmation Discernment'), findsOneWidget);
        expect(find.text(ConfirmationGuideData.heroTitle), findsOneWidget);
        expect(find.text('What Is Confirmation?'), findsOneWidget);
        expect(
          find.text('Prayer for Confirmation Discernment'),
          findsOneWidget,
        );
        expect(
          find.text('Why Believe? (God, Christ & Church)'),
          findsOneWidget,
        );
        expect(find.text('The Gifts of Confirmation'), findsOneWidget);
        expect(find.text('Selecting a Patron Saint'), findsOneWidget);

        // Tap Begin Patron Saint Quiz from Part 5 of the Hub
        final startBtn = find.byKey(
          const Key('confirmation_start_quiz_button'),
        );
        await tester.scrollUntilVisible(
          startBtn,
          300,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(startBtn);
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        // Verify Quiz stage loaded
        expect(find.textContaining('QUESTION 1 OF 14'), findsOneWidget);

        // Answer all 14 questions
        for (int q = 0; q < 14; q++) {
          final optionFinder = find.byKey(const Key('discernment_option_0'));
          expect(optionFinder, findsOneWidget);
          await tester.tap(optionFinder);
          await tester.pumpAndSettle();

          final nextBtn = find.byKey(const Key('discernment_next_button'));
          expect(nextBtn, findsOneWidget);
          await tester.tap(nextBtn);
          await tester.pumpAndSettle();
        }

        // Verify Tournament Arena loaded
        expect(find.text('Saint Showdown'), findsOneWidget);
        expect(find.textContaining('MATCH 1 OF 15'), findsOneWidget);
        expect(find.text('VS'), findsWidgets);

        // Open Bracket View modal
        final bracketBtn = find.byKey(const Key('view_bracket_button'));
        expect(bracketBtn, findsOneWidget);
        await tester.tap(bracketBtn);
        await tester.pumpAndSettle();

        expect(find.byType(ConfirmationBracketView), findsOneWidget);
        expect(find.text('Tournament Bracket'), findsOneWidget);
        expect(find.text('Round of 16'), findsOneWidget);
        expect(find.text('Quarterfinals'), findsOneWidget);
        expect(find.text('Semifinals'), findsOneWidget);
        expect(find.text('Championship'), findsOneWidget);

        // Close Bracket modal
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();
        expect(find.byType(ConfirmationBracketView), findsNothing);

        // Play through all 15 matches
        for (int m = 0; m < 15; m++) {
          expect(
            find.byKey(const Key('entrant_1_select_button')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('entrant_2_select_button')),
            findsOneWidget,
          );

          await tester.tap(find.byKey(const Key('entrant_1_select_button')));
          await tester.pumpAndSettle();
        }

        // Verify Champion stage reached
        expect(find.text('Confirmation Patron Chosen'), findsOneWidget);
        expect(find.text('YOUR CONFIRMATION PATRON SAINT'), findsOneWidget);
        expect(find.text('Confirmation Intercessory Prayer'), findsOneWidget);

        // Scroll and tap Copy Dossier
        final copyBtn = find.byKey(const Key('copy_dossier_button'));
        await tester.scrollUntilVisible(copyBtn, 300);
        await tester.tap(copyBtn);
        await tester.pumpAndSettle();
        expect(
          find.text('Confirmation dossier copied to clipboard!'),
          findsOneWidget,
        );

        // Navigate back to Hub and verify Chosen Patron banner persists
        await tester.tap(
          find.byKey(const Key('discernment_back_to_hub_button')),
        );
        await tester.pumpAndSettle();
        final championBanner = find.byKey(
          const Key('confirmation_hub_champion_banner'),
        );
        await tester.scrollUntilVisible(
          championBanner,
          300,
          scrollable: hubScrollable(),
        );
        expect(championBanner, findsOneWidget);
      },
    );

    testWidgets(
      'Hub supports Mass walkthrough, Sacrament links, Prayers, God-existence arguments, Seven Gifts, and Bible/Library deep links',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        BiblePassageLink? openedBibleLink;
        ConfirmationLibraryLink? openedLibraryLink;
        await tester.pumpWidget(
          buildTestableWidget(
            child: ConfirmationDiscernmentScreen(
              onOpenBibleLink: (link) => openedBibleLink = link,
              onOpenLibraryLink: (link) => openedLibraryLink = link,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Walk through Confirmation Mass mechanics (Step 1 -> Step 4 Chrism dialogue)
        expect(find.text('Presentation of Candidates'), findsOneWidget);
        final step4Chip = find.byKey(const Key('confirmation_mass_step_4'));
        await tester.scrollUntilVisible(
          step4Chip,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(step4Chip);
        await tester.tap(step4Chip);
        await tester.pumpAndSettle();
        expect(find.text('Anointing with Sacred Chrism'), findsOneWidget);
        expect(
          find.textContaining('be sealed with the Gift of the Holy Spirit'),
          findsOneWidget,
        );

        // Verify Sacrament Bible & Library links fire cleanly
        final actsChip = find.byKey(
          const Key('confirmation_sacrament_bible_acts_8'),
        );
        await tester.scrollUntilVisible(
          actsChip,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(actsChip);
        await tester.tap(actsChip);
        await tester.pumpAndSettle();
        expect(openedBibleLink?.bookName, equals('Acts'));
        expect(openedBibleLink?.chapter, equals(8));

        final cyrilChip = find.byKey(
          const Key('confirmation_sacrament_book_cyril_chrism'),
        );
        await tester.ensureVisible(cyrilChip);
        await tester.tap(cyrilChip);
        await tester.pumpAndSettle();
        expect(
          openedLibraryLink?.bookId,
          equals('cyril_catechetical_lectures'),
        );
        expect(openedLibraryLink?.volumeKey, equals('vol4'));
        expect(
          openedLibraryLink?.sectionId,
          equals('sec_cyril_lectures_vol4_3'),
        );

        final cccChip = find.byKey(
          const Key('confirmation_sacrament_book_ccc_confirmation'),
        );
        await tester.ensureVisible(cccChip);
        await tester.tap(cccChip);
        await tester.pumpAndSettle();
        expect(openedLibraryLink?.bookId, equals('ccc_usccb'));

        // 2. Prayer section: Discernment Prayer default -> switch to Veni Creator & copy
        final veniBtn = find.byKey(
          const Key('confirmation_veni_creator_toggle'),
        );
        await tester.scrollUntilVisible(
          veniBtn,
          250,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(veniBtn);
        expect(find.textContaining('quiet my doubts'), findsOneWidget);
        await tester.tap(veniBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('Creator come'), findsOneWidget);

        String? copiedText;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'Clipboard.setData') {
              copiedText = (call.arguments as Map)['text'] as String?;
            }
            return null;
          },
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          );
        });

        final copyPrayerBtn = find.byKey(
          const Key('confirmation_copy_prayer_button'),
        );
        await tester.ensureVisible(copyPrayerBtn);
        await tester.pumpAndSettle();
        await tester.tap(copyPrayerBtn);
        await tester.pumpAndSettle();
        expect(copiedText, contains('Veni Creator Spiritus'));
        expect(find.text('Prayer copied to clipboard'), findsOneWidget);

        // 3. Arguments for the Existence of God: Aquinas Way 3 + Anselm + Romans 1:20
        final way3Chip = find.byKey(
          const Key('confirmation_god_way_aquinas_contingency'),
        );
        await tester.scrollUntilVisible(
          way3Chip,
          250,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(way3Chip);
        await tester.tap(way3Chip);
        await tester.pumpAndSettle();
        expect(
          find.text('The Third Way: Contingency & Necessity'),
          findsOneWidget,
        );
        expect(find.text('WHAT WE LEARN ABOUT GOD'), findsOneWidget);

        final readSummaBtn = find.byKey(
          const Key('confirmation_god_read_aquinas_contingency'),
        );
        await tester.scrollUntilVisible(
          readSummaBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(readSummaBtn);
        await tester.tap(readSummaBtn);
        await tester.pumpAndSettle();
        expect(openedLibraryLink?.bookId, equals('summa_theologiae'));
        expect(openedLibraryLink?.volumeKey, equals('prima_pars'));
        expect(openedLibraryLink?.sectionId, equals('q_2'));
        expect(openedLibraryLink?.itemIndex, equals(32));

        // Switch thinker to St. Bonaventure (Stage I & Stage V)
        final thinkerBar = find.byKey(
          const Key('confirmation_god_thinker_bar'),
        );
        await tester.scrollUntilVisible(
          thinkerBar,
          -200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(thinkerBar);

        final bonaventureChip = find.byKey(
          const Key('confirmation_god_thinker_bonaventure'),
        );
        await tester.scrollUntilVisible(
          bonaventureChip,
          150,
          scrollable: thinkerBarScrollable(),
        );
        await tester.ensureVisible(bonaventureChip);
        await tester.tap(bonaventureChip);
        await tester.pumpAndSettle();
        expect(find.text('TWO STEPS UP THE LADDER'), findsOneWidget);
        expect(find.text('Footprints of God in Creation'), findsOneWidget);
        expect(
          find.textContaining('The Mind’s Road to God — Stage I'),
          findsOneWidget,
        );

        final readVestigesBtn = find.byKey(
          const Key('confirmation_god_read_bonaventure_vestiges'),
        );
        await tester.scrollUntilVisible(
          readVestigesBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(readVestigesBtn);
        await tester.tap(readVestigesBtn);
        await tester.pumpAndSettle();
        expect(
          openedLibraryLink?.bookId,
          equals('bonaventure_minds_road_to_god'),
        );
        expect(
          openedLibraryLink?.sectionId,
          equals('sec_bonaventure_minds_road_2'),
        );
        expect(openedLibraryLink?.itemIndex, equals(7));

        final pureBeingChip = find.byKey(
          const Key('confirmation_god_way_bonaventure_being'),
        );
        await tester.scrollUntilVisible(
          pureBeingChip,
          -200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(pureBeingChip);
        await tester.tap(pureBeingChip);
        await tester.pumpAndSettle();
        expect(
          find.text('The Light of Pure Being (“I AM WHO AM”)'),
          findsOneWidget,
        );
        final readBonaventureBtn = find.byKey(
          const Key('confirmation_god_read_bonaventure_being'),
        );
        await tester.scrollUntilVisible(
          readBonaventureBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(readBonaventureBtn);
        await tester.tap(readBonaventureBtn);
        await tester.pumpAndSettle();
        expect(
          openedLibraryLink?.bookId,
          equals('bonaventure_minds_road_to_god'),
        );
        expect(
          openedLibraryLink?.sectionId,
          equals('sec_bonaventure_minds_road_6'),
        );
        expect(openedLibraryLink?.itemIndex, equals(2));

        // Switch thinker to St. Gregory of Nazianzus
        await tester.scrollUntilVisible(
          thinkerBar,
          -200,
          scrollable: hubScrollable(),
        );
        final gregoryChip = find.byKey(
          const Key('confirmation_god_thinker_gregory_nazianzus'),
        );
        await tester.scrollUntilVisible(
          gregoryChip,
          150,
          scrollable: thinkerBarScrollable(),
        );
        await tester.ensureVisible(gregoryChip);
        await tester.tap(gregoryChip);
        await tester.pumpAndSettle();
        expect(find.text('The Lute & the Lutemaker'), findsOneWidget);

        final readGregoryBtn = find.byKey(
          const Key('confirmation_god_read_gregory_lute'),
        );
        await tester.scrollUntilVisible(
          readGregoryBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(readGregoryBtn);
        await tester.tap(readGregoryBtn);
        await tester.pumpAndSettle();
        expect(
          openedLibraryLink?.bookId,
          equals('gregory_theological_orations'),
        );
        expect(openedLibraryLink?.volumeKey, equals('oration2'));
        expect(
          openedLibraryLink?.sectionId,
          equals('sec_gregory_theological_orations_oration2_6'),
        );
        expect(openedLibraryLink?.itemIndex, equals(0));

        // Switch thinker to Vatican I (Dei Filius)
        await tester.scrollUntilVisible(
          thinkerBar,
          -200,
          scrollable: hubScrollable(),
        );
        final vaticanChip = find.byKey(
          const Key('confirmation_god_thinker_vatican_i'),
        );
        await tester.scrollUntilVisible(
          vaticanChip,
          150,
          scrollable: thinkerBarScrollable(),
        );
        await tester.ensureVisible(vaticanChip);
        await tester.tap(vaticanChip);
        await tester.pumpAndSettle();
        expect(
          find.text('Knowing God by the Natural Light of Reason'),
          findsOneWidget,
        );

        final readVaticanBtn = find.byKey(
          const Key('confirmation_god_read_vatican_i_natural_reason'),
        );
        await tester.scrollUntilVisible(
          readVaticanBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(readVaticanBtn);
        await tester.tap(readVaticanBtn);
        await tester.pumpAndSettle();
        expect(openedLibraryLink?.bookId, equals('vatican_i_constitutions'));
        expect(
          openedLibraryLink?.sectionId,
          equals('sec_vatican_i_dei_filius'),
        );
        expect(openedLibraryLink?.itemIndex, equals(17));

        // Switch thinker to G. K. Chesterton (Orthodoxy Ch. III-IV & Everlasting Man I.1)
        await tester.scrollUntilVisible(
          thinkerBar,
          -200,
          scrollable: hubScrollable(),
        );
        final chestertonChip = find.byKey(
          const Key('confirmation_god_thinker_chesterton'),
        );
        await tester.scrollUntilVisible(
          chestertonChip,
          150,
          scrollable: thinkerBarScrollable(),
        );
        await tester.ensureVisible(chestertonChip);
        await tester.tap(chestertonChip);
        await tester.pumpAndSettle();
        expect(find.text('THREE ARGUMENTS FROM CHESTERTON'), findsOneWidget);
        expect(
          find.text('The Argument from Reason (The Suicide of Thought)'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Orthodoxy (1908), Ch. III'),
          findsOneWidget,
        );

        final readChestertonBtn = find.byKey(
          const Key('confirmation_god_read_chesterton_reason'),
        );
        await tester.scrollUntilVisible(
          readChestertonBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(readChestertonBtn);
        await tester.tap(readChestertonBtn);
        await tester.pumpAndSettle();
        expect(openedLibraryLink?.bookId, equals('chesterton_orthodoxy'));
        expect(openedLibraryLink?.sectionId, equals('ch_3'));

        final wonderChip = find.byKey(
          const Key('confirmation_god_way_chesterton_gratitude'),
        );
        await tester.scrollUntilVisible(
          wonderChip,
          -200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(wonderChip);
        await tester.tap(wonderChip);
        await tester.pumpAndSettle();
        expect(
          find.text('The Argument from Wonder & Gratitude'),
          findsOneWidget,
        );
        final readCh4Btn = find.byKey(
          const Key('confirmation_god_read_chesterton_gratitude'),
        );
        await tester.scrollUntilVisible(
          readCh4Btn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(readCh4Btn);
        await tester.tap(readCh4Btn);
        await tester.pumpAndSettle();
        expect(openedLibraryLink?.bookId, equals('chesterton_orthodoxy'));
        expect(openedLibraryLink?.sectionId, equals('ch_4'));

        final humanityChip = find.byKey(
          const Key('confirmation_god_way_chesterton_humanity'),
        );
        await tester.scrollUntilVisible(
          humanityChip,
          -200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(humanityChip);
        await tester.tap(humanityChip);
        await tester.pumpAndSettle();
        expect(
          find.text('The Man in the Cave (“Art Is the Signature of Man”)'),
          findsOneWidget,
        );
        expect(
          find.textContaining('The Everlasting Man (1925), Part I, Ch. I'),
          findsOneWidget,
        );
        final readEverlastingBtn = find.byKey(
          const Key('confirmation_god_read_chesterton_humanity'),
        );
        await tester.scrollUntilVisible(
          readEverlastingBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(readEverlastingBtn);
        await tester.tap(readEverlastingBtn);
        await tester.pumpAndSettle();
        expect(openedLibraryLink?.bookId, equals('chesterton_everlasting_man'));
        expect(openedLibraryLink?.sectionId, equals('sec_3'));
        expect(openedLibraryLink?.itemIndex, equals(13));

        // Creation's Witness Bible chip (Romans 1:20)
        final romansChip = find.byKey(
          const Key('confirmation_god_bible_rom_1_20'),
        );
        await tester.scrollUntilVisible(
          romansChip,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(romansChip);
        await tester.tap(romansChip);
        await tester.pumpAndSettle();
        expect(openedBibleLink?.bookName, equals('Romans'));
        expect(openedBibleLink?.chapter, equals(1));
        expect(openedBibleLink?.startVerse, equals(20));

        // 4. Select Fortitude gift chip and verify detail panel + Isaiah link
        final fortitudeChip = find.byKey(
          const Key('confirmation_gift_fortitude'),
        );
        await tester.scrollUntilVisible(
          fortitudeChip,
          250,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(fortitudeChip);
        await tester.tap(fortitudeChip);
        await tester.pumpAndSettle();
        expect(find.text('Fortitude (Fortitudo)'), findsOneWidget);

        final isaiahBtn = find.byKey(
          const Key('confirmation_read_isaiah_button'),
        );
        await tester.scrollUntilVisible(
          isaiahBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(isaiahBtn);
        await tester.tap(isaiahBtn);
        await tester.pumpAndSettle();
        expect(
          openedBibleLink,
          equals(ConfirmationGuideData.sevenGiftsScriptureLink),
        );
      },
    );

    testWidgets(
      'tapping Featured Quote card opens vertical TikTok-style reader with interleaved Scripture & Patristic quotes and working Read in Bible',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        BiblePassageLink? openedBibleLink;
        await tester.pumpWidget(
          buildTestableWidget(
            child: ConfirmationDiscernmentScreen(
              onOpenBibleLink: (link) => openedBibleLink = link,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final quoteCard = find.byKey(
          const Key('confirmation_featured_quote_card'),
        );
        await tester.scrollUntilVisible(
          quoteCard,
          250,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(quoteCard);
        await tester.tap(quoteCard);
        await tester.pumpAndSettle();

        // Reader opens on interleaved Confirmation Scripture & Fathers stream
        expect(find.byType(ThematicQuoteBrowserScreen), findsOneWidget);
        expect(find.text('Confirmation: Scripture & Fathers'), findsOneWidget);
        // Card 0 is Isaiah 11:1–3 Scripture passage with Read in Bible CTA
        expect(find.text('Read in Bible'), findsOneWidget);
        expect(
          find.byKey(const Key('folio_rail_bible_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('folio_rail_star_button')), findsNothing);

        // Tapping Read in Bible resolves Isaiah 11:1-3
        await tester.tap(find.byKey(const Key('folio_read_context_button')));
        await tester.pumpAndSettle();
        expect(openedBibleLink?.bookName, equals('Isaiah'));
        expect(openedBibleLink?.chapter, equals(11));
        expect(openedBibleLink?.startVerse, equals(1));
        expect(openedBibleLink?.endVerse, equals(3));

        // Swipe vertically to card 1 -> patristic quote from Confirmation stream!
        await tester.drag(find.byType(PageView), const Offset(0, -500));
        await tester.pumpAndSettle();
        final foundAmbrose = find
            .text('On the Mysteries')
            .evaluate()
            .isNotEmpty;
        final foundAquinas = find
            .text('Summa Theologiae (Tertia Pars)')
            .evaluate()
            .isNotEmpty;
        expect(foundAmbrose || foundAquinas, isTrue);
        expect(find.text('Read in Context'), findsOneWidget);
        expect(find.byKey(const Key('folio_rail_star_button')), findsOneWidget);
      },
    );

    testWidgets(
      'Hub renders cleanly without overflow at 320px/2.0x textScale in RTL and on 1024px widescreen',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        for (final cfg in const [
          (size: Size(320, 720), scale: 2.0, dir: TextDirection.rtl),
          (size: Size(1024, 768), scale: 1.0, dir: TextDirection.ltr),
        ]) {
          await tester.binding.setSurfaceSize(cfg.size);
          await tester.pumpWidget(
            MaterialApp(
              home: Directionality(
                textDirection: cfg.dir,
                child: MediaQuery(
                  data: MediaQueryData(
                    size: cfg.size,
                    textScaler: TextScaler.linear(cfg.scale),
                  ),
                  child: const ConfirmationDiscernmentScreen(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow at ${cfg.size} scale=${cfg.scale} dir=${cfg.dir}',
          );
        }
        await tester.binding.setSurfaceSize(null);
      },
    );

    testWidgets('does not display axis badge in quiz screen', (tester) async {
      await tester.runAsync(() async {
        await SaintDatabase.loadSaints();
      });

      await tester.pumpWidget(
        buildTestableWidget(
          child: const ConfirmationDiscernmentScreen(
            initialStage: DiscernmentStage.quiz,
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final axis in DiscernmentAxis.values) {
        expect(find.text(axis.name), findsNothing);
      }
    });

    testWidgets('navigates back and forth between questions in quiz', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await SaintDatabase.loadSaints();
      });

      await tester.pumpWidget(
        buildTestableWidget(
          child: const ConfirmationDiscernmentScreen(
            initialStage: DiscernmentStage.quiz,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('QUESTION 1 OF'), findsOneWidget);

      await tester.tap(find.byKey(const Key('discernment_option_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('discernment_next_button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('QUESTION 2 OF'), findsOneWidget);

      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();

      expect(find.textContaining('QUESTION 1 OF'), findsOneWidget);
    });

    testWidgets('opens read bio details sheet during tournament match', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await SaintDatabase.loadSaints();
      });

      await tester.pumpWidget(
        buildTestableWidget(
          child: const ConfirmationDiscernmentScreen(
            initialStage: DiscernmentStage.quiz,
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (int q = 0; q < 14; q++) {
        await tester.tap(find.byKey(const Key('discernment_option_0')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('discernment_next_button')));
        await tester.pumpAndSettle();
      }

      final readBioBtn = find.text('Read Bio').first;
      await tester.tap(readBioBtn);
      await tester.pumpAndSettle();

      expect(find.byType(SaintDetailsSheet), findsOneWidget);
    });

    testWidgets(
      'handles Old Testament saints in intercessory prayer and dossier without improper St. prefix',
      (tester) async {
        final mockOtSaint = const Saint(
          id: 'moses-the-prophet',
          name: 'Moses the Prophet',
          birthDate: 'c. 1527 BC',
          deathDate: 'c. 1407 BC',
          nationality: 'Israelite',
          profession: 'Prophet',
        );

        final List<Saint> testSaints = [
          mockOtSaint,
          for (int i = 2; i <= 16; i++)
            Saint(
              id: 'saint-$i',
              name: 'St. Saint $i',
              nationality: 'Roman',
              profession: 'Martyr',
            ),
        ];

        SaintDatabase.mockSaints = testSaints;

        await tester.pumpWidget(
          buildTestableWidget(
            child: const ConfirmationDiscernmentScreen(
              initialStage: DiscernmentStage.quiz,
            ),
          ),
        );
        await tester.pumpAndSettle();

        for (int q = 0; q < 14; q++) {
          await tester.tap(find.byKey(const Key('discernment_option_0')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('discernment_next_button')));
          await tester.pumpAndSettle();
        }

        for (int m = 0; m < 15; m++) {
          await tester.tap(find.byKey(const Key('entrant_1_select_button')));
          await tester.pumpAndSettle();
        }

        expect(find.text('Confirmation Patron Chosen'), findsOneWidget);
        expect(find.text('Moses the Prophet'), findsWidgets);
        expect(find.textContaining('St. Moses the Prophet'), findsNothing);
        expect(
          find.textContaining('Moses the Prophet, you lived a life'),
          findsOneWidget,
        );

        final copyBtn = find.byKey(const Key('copy_dossier_button'));
        await tester.scrollUntilVisible(copyBtn, 300);
        await tester.tap(copyBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Confirmation dossier copied to clipboard!'),
          findsOneWidget,
        );
      },
    );

    testWidgets('renders custom initialQuestions when provided', (
      tester,
    ) async {
      final customQuestions = [
        const DiscernmentQuestion(
          id: 'custom_q1',
          title: 'Custom Title for Discernment Test',
          options: [
            DiscernmentOption(
              text: 'Custom Option A',
              weights: {DiscernmentAxis.contemplativeVsActive: 1.0},
            ),
            DiscernmentOption(
              text: 'Custom Option B',
              weights: {DiscernmentAxis.contemplativeVsActive: -1.0},
            ),
          ],
        ),
      ];

      await tester.pumpWidget(
        buildTestableWidget(
          child: ConfirmationDiscernmentScreen(
            initialQuestions: customQuestions,
            initialStage: DiscernmentStage.quiz,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Custom Title for Discernment Test'), findsOneWidget);
      expect(find.text('Custom Option A'), findsOneWidget);
      expect(find.text('Custom Option B'), findsOneWidget);
    });

    testWidgets(
      'backing out of a fresh quiz preserves an in-progress tournament and Resume returns to the exact match',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const ConfirmationDiscernmentScreen()),
        );
        await tester.pumpAndSettle();

        // Enter quiz and complete all 14 questions to start tournament
        final startBtn = find.byKey(
          const Key('confirmation_start_quiz_button'),
        );
        await tester.scrollUntilVisible(
          startBtn,
          300,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(startBtn);
        await tester.tap(startBtn);
        await tester.pumpAndSettle();

        for (int q = 0; q < 14; q++) {
          await tester.tap(find.byKey(const Key('discernment_option_0')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('discernment_next_button')));
          await tester.pumpAndSettle();
        }

        // Play 2 matches (now on Match 3 of 15)
        for (int m = 0; m < 2; m++) {
          await tester.tap(find.byKey(const Key('entrant_1_select_button')));
          await tester.pumpAndSettle();
        }
        expect(find.textContaining('MATCH 3 OF 15'), findsOneWidget);

        // Return to Hub -> Resume button shows Match 3 of 15
        await tester.tap(
          find.byKey(const Key('discernment_back_to_hub_button')),
        );
        await tester.pumpAndSettle();
        final resumeBtnBefore = find.byKey(
          const Key('confirmation_resume_tournament_button'),
        );
        await tester.scrollUntilVisible(
          resumeBtnBefore,
          300,
          scrollable: hubScrollable(),
        );
        expect(find.text('Resume Tournament (Match 3 of 15)'), findsOneWidget);

        // Tap "Start New Patron Saint Quiz", then immediately back out via
        // system back (PopScope) without finishing the new quiz!
        final newQuizBtn = find.byKey(
          const Key('confirmation_start_quiz_button'),
        );
        await tester.scrollUntilVisible(
          newQuizBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(newQuizBtn);
        await tester.tap(newQuizBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('QUESTION 1 OF 14'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        // Tournament progress MUST still be intact and resumable!
        final resumeBtn = find.byKey(
          const Key('confirmation_resume_tournament_button'),
        );
        await tester.scrollUntilVisible(
          resumeBtn,
          300,
          scrollable: hubScrollable(),
        );
        expect(resumeBtn, findsOneWidget);
        await tester.ensureVisible(resumeBtn);
        await tester.tap(resumeBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('MATCH 3 OF 15'), findsOneWidget);
      },
    );

    testWidgets(
      'all 4 Scripture & Church Fathers stream tiles open the expected vertical quote stream',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const ConfirmationDiscernmentScreen()),
        );
        await tester.pumpAndSettle();

        final moreStreamsToggle = find.byKey(
          const Key('confirmation_more_streams_toggle'),
        );
        await tester.scrollUntilVisible(
          moreStreamsToggle,
          250,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(moreStreamsToggle);
        await tester.tap(moreStreamsToggle);
        await tester.pumpAndSettle();

        for (final entry in const [
          (
            key: Key('confirmation_open_all_quotes'),
            expectedTitle: 'Confirmation: Scripture & Fathers',
          ),
          (
            key: Key('confirmation_open_scripture_quotes'),
            expectedTitle: 'Confirmation Scripture',
          ),
          (
            key: Key('confirmation_open_patristic_quotes'),
            expectedTitle: 'Confirmation & Holy Chrism',
          ),
          (
            key: Key('confirmation_open_spirit_quotes'),
            expectedTitle: 'Holy Spirit & Sanctifying Grace',
          ),
        ]) {
          final tile = find.byKey(entry.key);
          await tester.scrollUntilVisible(
            tile,
            250,
            scrollable: hubScrollable(),
          );
          await tester.ensureVisible(tile);
          await tester.tap(tile);
          await tester.pumpAndSettle();

          expect(find.byType(ThematicQuoteBrowserScreen), findsOneWidget);
          expect(find.text(entry.expectedTitle), findsOneWidget);

          await tester.pageBack();
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      'expanded 5-part Hub with Chrism dialogue, God arguments, Champion Banner, and Veni Creator renders cleanly at 320px/2.0x in RTL',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        await tester.binding.setSurfaceSize(const Size(320, 720));
        addTearDown(() async => tester.binding.setSurfaceSize(null));

        // Build a completed 16-saint tournament directly to exercise Champion Banner
        final saints = await SaintDatabase.loadSaints();
        final seeds = ConfirmationDiscernmentEngine.generateTournamentSeeds(
          allSaints: saints,
          userVector: List.filled(DiscernmentAxis.values.length, 0.0),
          noiseMagnitude: 0.0,
        );
        final tournament = ConfirmationDiscernmentEngine.createTournament(
          seeds,
        );
        while (!tournament.isComplete) {
          tournament.recordWinner(tournament.currentMatch!.entrant1!);
        }

        bool viewedChampion = false;
        await tester.pumpWidget(
          MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 720),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: ConfirmationHubView(
                  saintCount: saints.length,
                  confirmationPatristicCount: 168,
                  holySpiritPassageCount: 2504,
                  activeTournament: tournament,
                  onStartQuiz: () {},
                  onViewChampion: () => viewedChampion = true,
                  onOpenQuoteReader: (_) {},
                  onOpenBibleLink: (_) {},
                  onOpenLibraryLink: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final chrismChip = find.byKey(const Key('confirmation_mass_step_4'));
        await tester.scrollUntilVisible(
          chrismChip,
          250,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(chrismChip);
        await tester.tap(chrismChip);
        await tester.pumpAndSettle();

        final veniToggle = find.byKey(
          const Key('confirmation_veni_creator_toggle'),
        );
        await tester.scrollUntilVisible(
          veniToggle,
          300,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(veniToggle);
        await tester.tap(veniToggle);
        await tester.pumpAndSettle();

        final thinkerBar = find.byKey(
          const Key('confirmation_god_thinker_bar'),
        );
        await tester.scrollUntilVisible(
          thinkerBar,
          300,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(thinkerBar);

        for (final thinkerId in const [
          'anselm',
          'bonaventure',
          'gregory_nazianzus',
          'vatican_i',
          'chesterton',
        ]) {
          final chip = find.byKey(Key('confirmation_god_thinker_$thinkerId'));
          await tester.scrollUntilVisible(
            chip,
            150,
            scrollable: thinkerBarScrollable(),
          );
          await tester.ensureVisible(chip);
          await tester.tap(chip);
          await tester.pumpAndSettle();
        }
        final chestertonHumanity = find.byKey(
          const Key('confirmation_god_way_chesterton_humanity'),
        );
        await tester.ensureVisible(chestertonHumanity);
        await tester.tap(chestertonHumanity);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        // Verify View Champion button works cleanly from stacked narrow banner
        final viewBtn = find.byKey(
          const Key('confirmation_view_champion_button'),
        );
        await tester.scrollUntilVisible(
          viewBtn,
          300,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(viewBtn);
        await tester.tap(viewBtn);
        await tester.pumpAndSettle();
        expect(viewedChampion, isTrue);
      },
    );

    testWidgets(
      'sticky quick-jump bar jumps cleanly, syncs active pill on manual scroll, and respects disableAnimations',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: const MediaQuery(
              data: MediaQueryData(
                size: Size(412, 915),
                disableAnimations: true,
              ),
              child: ConfirmationDiscernmentScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final scrollState = tester.state<ScrollableState>(hubScrollable());
        expect(scrollState.position.pixels, equals(0.0));
        expect(
          tester
              .widget<ChoiceChip>(
                find.byKey(const Key('confirmation_jump_sacrament')),
              )
              .selected,
          isTrue,
        );

        // Jump to Part 3: God Exists?
        final jumpGod = find.byKey(const Key('confirmation_jump_god'));
        expect(jumpGod, findsOneWidget);
        await tester.tap(jumpGod);
        await tester.pumpAndSettle();
        expect(scrollState.position.pixels, greaterThan(0.0));
        expect(tester.widget<ChoiceChip>(jumpGod).selected, isTrue);

        // Manual scroll all the way to the bottom -> Part 5 pill activates automatically
        scrollState.position.jumpTo(scrollState.position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<ChoiceChip>(
                find.byKey(const Key('confirmation_jump_patron')),
              )
              .selected,
          isTrue,
        );

        // Manual scroll back to top -> Part 1 pill activates automatically
        scrollState.position.jumpTo(0.0);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<ChoiceChip>(
                find.byKey(const Key('confirmation_jump_sacrament')),
              )
              .selected,
          isTrue,
        );
      },
    );

    testWidgets(
      'rapid animated quick-jump taps cancel prior animations without generation collision or chip flicker',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: const MediaQuery(
              data: MediaQueryData(
                size: Size(412, 915),
                disableAnimations: false,
              ),
              child: ConfirmationDiscernmentScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final scrollState = tester.state<ScrollableState>(hubScrollable());
        final jumpSacrament = find.byKey(
          const Key('confirmation_jump_sacrament'),
        );
        final jumpGod = find.byKey(const Key('confirmation_jump_god'));

        // Rapid tap: jump down to Part 3 (starts 320ms animation), then
        // immediately tap Part 1 before the first frame moves pixels off 0.0.
        await tester.tap(jumpGod);
        await tester.tap(jumpSacrament);
        await tester.pump(const Duration(milliseconds: 160));
        expect(tester.widget<ChoiceChip>(jumpSacrament).selected, isTrue);
        await tester.pumpAndSettle();
        expect(tester.widget<ChoiceChip>(jumpSacrament).selected, isTrue);
        expect(scrollState.position.pixels, equals(0.0));

        // Second rapid pair mid-animation: Part 3 -> Part 2 mid-flight -> Part 3
        final jumpPrayer = find.byKey(const Key('confirmation_jump_prayer'));
        await tester.tap(jumpGod);
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tap(jumpPrayer);
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tap(jumpGod);
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.widget<ChoiceChip>(jumpGod).selected, isTrue);
        await tester.pumpAndSettle();
        expect(tester.widget<ChoiceChip>(jumpGod).selected, isTrue);
        expect(scrollState.position.pixels, greaterThan(0.0));

        // Tapping a thinker chip inside Part 3's horizontal carousel must NOT
        // yank the outer vertical Hub scroll or flip the active jump pill.
        final pixelsBeforeThinkerTap = scrollState.position.pixels;
        await tester.tap(
          find.byKey(const Key('confirmation_god_thinker_anselm')),
        );
        await tester.pumpAndSettle();
        expect(scrollState.position.pixels, equals(pixelsBeforeThinkerTap));
        expect(tester.widget<ChoiceChip>(jumpGod).selected, isTrue);
      },
    );

    testWidgets(
      'Hub Library links push offline LibraryReaderScreen and Vatican.va CCC WebsiteViewerScreen via Navigator fallback',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const ConfirmationDiscernmentScreen()),
        );
        await tester.pumpAndSettle();

        // 1. Offline book (St. Cyril · On Holy Chrism) -> LibraryReaderScreen
        final cyrilChip = find.byKey(
          const Key('confirmation_sacrament_book_cyril_chrism'),
        );
        await tester.scrollUntilVisible(
          cyrilChip,
          250,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(cyrilChip);
        await tester.tap(cyrilChip);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        final reader = tester.widget<LibraryReaderScreen>(
          find.byType(LibraryReaderScreen),
        );
        expect(reader.bookItem.id, equals('cyril_catechetical_lectures'));
        expect(reader.initialVolumeKey, equals('vol4'));
        expect(reader.initialSectionId, equals('sec_cyril_lectures_vol4_3'));

        await tester.pageBack();
        await tester.pumpAndSettle();

        // 2. Web book (Catechism · §1286–1292) -> WebsiteViewerScreen at Vatican.va §1286
        final cccChip = find.byKey(
          const Key('confirmation_sacrament_book_ccc_confirmation'),
        );
        await tester.ensureVisible(cccChip);
        await tester.tap(cccChip);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(WebsiteViewerScreen), findsOneWidget);
        final viewer = tester.widget<WebsiteViewerScreen>(
          find.byType(WebsiteViewerScreen),
        );
        expect(
          viewer.url,
          equals('https://www.vatican.va/archive/ENG0015/__P3Q.HTM'),
        );
        expect(viewer.scrollToParagraph, equals('1286'));
      },
    );

    testWidgets(
      'Section 3 3-step apologetic ladder walks from God Exists -> Why Christianity (Josephus, Dead Sea Scrolls) -> Why Catholicism (Peter, Miracles: Fatima, Lourdes, Lanciano, Padre Pio) with Saint sheets & preserved stage state',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        BiblePassageLink? openedBibleLink;
        ConfirmationLibraryLink? openedLibraryLink;
        await tester.pumpWidget(
          buildTestableWidget(
            child: ConfirmationDiscernmentScreen(
              onOpenBibleLink: (link) => openedBibleLink = link,
              onOpenLibraryLink: (link) => openedLibraryLink = link,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Jump straight to Section 3 (Faith & Reason)
        await tester.tap(find.byKey(const Key('confirmation_jump_god')));
        await tester.pumpAndSettle();
        expect(find.text('Step 1: Does God Exist?'), findsOneWidget);

        // Advance Step 1 -> Step 2 via Next Step button
        final nextStepBtn = find.byKey(
          const Key('confirmation_apologetics_next_step'),
        );
        await tester.scrollUntilVisible(
          nextStepBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(nextStepBtn);
        await tester.tap(nextStepBtn);
        await tester.pumpAndSettle();

        // Step 2 default pillar: Josephus & Tacitus
        expect(find.text('Step 2: Why Is Christianity True?'), findsOneWidget);
        expect(
          find.text(
            'Independent 1st-Century Historians Confirm the Gospel Core',
          ),
          findsOneWidget,
        );
        expect(find.text('HISTORICAL & PATRISTIC WITNESS'), findsOneWidget);

        final josephusBible = find.byKey(
          const Key(
            'confirmation_apologetics_entry_bible_christ_josephus_tacitus',
          ),
        );
        await tester.scrollUntilVisible(
          josephusBible,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(josephusBible);
        await tester.tap(josephusBible);
        await tester.pumpAndSettle();
        expect(openedBibleLink?.bookName, equals('Luke'));
        expect(openedBibleLink?.chapter, equals(3));

        final josephusLibrary = find.byKey(
          const Key('confirmation_god_read_christ_josephus_tacitus'),
        );
        await tester.ensureVisible(josephusLibrary);
        await tester.tap(josephusLibrary);
        await tester.pumpAndSettle();
        expect(openedLibraryLink?.bookId, equals('josephus_antiquities'));
        expect(openedLibraryLink?.volumeKey, equals('book18'));
        expect(
          openedLibraryLink?.sectionId,
          equals('sec_josephus_antiquities_b18_3'),
        );
        expect(openedLibraryLink?.itemIndex, equals(2));

        // Switch Step 2 pillar to Dead Sea Scrolls
        final thinkerBar = find.byKey(
          const Key('confirmation_god_thinker_bar'),
        );
        await tester.scrollUntilVisible(
          thinkerBar,
          -200,
          scrollable: hubScrollable(),
        );
        final dssChip = find.byKey(
          const Key('confirmation_god_thinker_dead_sea_scrolls'),
        );
        await tester.ensureVisible(dssChip);
        await tester.tap(dssChip);
        await tester.pumpAndSettle();
        expect(
          find.text('The Dead Sea Scrolls Prove Prophecy Predates Christ'),
          findsOneWidget,
        );

        final dssBible = find.byKey(
          const Key(
            'confirmation_apologetics_entry_bible_christ_dead_sea_scrolls',
          ),
        );
        await tester.scrollUntilVisible(
          dssBible,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(dssBible);
        await tester.tap(dssBible);
        await tester.pumpAndSettle();
        expect(openedBibleLink?.bookName, equals('Isaiah'));
        expect(openedBibleLink?.chapter, equals(53));

        // Advance Step 2 -> Step 3 via Next Step button
        await tester.scrollUntilVisible(
          nextStepBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(nextStepBtn);
        await tester.tap(nextStepBtn);
        await tester.pumpAndSettle();

        // Step 3 default pillar: Founded on Peter
        expect(find.text('Step 3: Why the Catholic Church?'), findsOneWidget);
        expect(find.text('One Visible Church Built on Peter'), findsOneWidget);
        expect(find.text('EARLY CHURCH WITNESS'), findsOneWidget);
        expect(
          find.byKey(const Key('confirmation_apologetics_complete_banner')),
          findsOneWidget,
        );

        final clementBtn = find.byKey(
          const Key('confirmation_god_read_catholic_peter_keys'),
        );
        await tester.scrollUntilVisible(
          clementBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(clementBtn);
        await tester.tap(clementBtn);
        await tester.pumpAndSettle();
        expect(openedLibraryLink?.bookId, equals('first_clement_lightfoot'));
        expect(openedLibraryLink?.sectionId, equals('sec_first_clement_42'));

        // Switch Step 3 pillar to Miracles & Signs
        await tester.scrollUntilVisible(
          thinkerBar,
          -200,
          scrollable: hubScrollable(),
        );
        final miraclesChip = find.byKey(
          const Key('confirmation_god_thinker_miracles_and_signs'),
        );
        await tester.scrollUntilVisible(
          miraclesChip,
          150,
          scrollable: thinkerBarScrollable(),
        );
        await tester.ensureVisible(miraclesChip);
        await tester.tap(miraclesChip);
        await tester.pumpAndSettle();

        // 1. Fatima (default sub-chip)
        expect(find.text('FOUR DOCUMENTED MIRACLES'), findsOneWidget);
        expect(find.text('CHURCH DISCERNMENT & WITNESS'), findsOneWidget);
        expect(
          find.text('Our Lady of Fatima & the Miracle of the Sun'),
          findsOneWidget,
        );

        // 2. Lourdes + Meet St. Bernadette -> opens SaintDetailsSheet
        final lourdesChip = find.byKey(
          const Key('confirmation_god_way_miracle_lourdes'),
        );
        await tester.ensureVisible(lourdesChip);
        await tester.tap(lourdesChip);
        await tester.pumpAndSettle();
        expect(
          find.text('Lourdes & 70+ Scientifically Certified Cures'),
          findsOneWidget,
        );

        final bernadetteBtn = find.byKey(
          const Key('confirmation_apologetics_saint_miracle_lourdes'),
        );
        await tester.scrollUntilVisible(
          bernadetteBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(bernadetteBtn);
        await tester.tap(bernadetteBtn);
        await tester.pumpAndSettle();
        expect(find.byType(SaintDetailsSheet), findsOneWidget);
        expect(find.textContaining('Bernadette'), findsWidgets);
        Navigator.of(tester.element(find.byType(SaintDetailsSheet))).pop();
        await tester.pumpAndSettle();
        expect(find.byType(SaintDetailsSheet), findsNothing);

        // 3. Lanciano -> opens Summa III q.75
        final lancianoChip = find.byKey(
          const Key('confirmation_god_way_miracle_lanciano'),
        );
        await tester.scrollUntilVisible(
          lancianoChip,
          -200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(lancianoChip);
        await tester.tap(lancianoChip);
        await tester.pumpAndSettle();
        expect(
          find.text('The Eucharistic Miracle of Lanciano'),
          findsOneWidget,
        );

        final summaQ75Btn = find.byKey(
          const Key('confirmation_god_read_miracle_lanciano'),
        );
        await tester.scrollUntilVisible(
          summaQ75Btn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(summaQ75Btn);
        await tester.tap(summaQ75Btn);
        await tester.pumpAndSettle();
        expect(openedLibraryLink?.bookId, equals('summa_theologiae'));
        expect(openedLibraryLink?.volumeKey, equals('tertia_pars'));
        expect(openedLibraryLink?.sectionId, equals('q_75'));

        // 4. Padre Pio + Meet St. Padre Pio -> opens SaintDetailsSheet
        final padrePioChip = find.byKey(
          const Key('confirmation_god_way_miracle_padre_pio'),
        );
        await tester.scrollUntilVisible(
          padrePioChip,
          -200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(padrePioChip);
        await tester.tap(padrePioChip);
        await tester.pumpAndSettle();
        expect(
          find.text('St. Padre Pio: Stigmata, Confession & Healing'),
          findsOneWidget,
        );

        final padrePioBtn = find.byKey(
          const Key('confirmation_apologetics_saint_miracle_padre_pio'),
        );
        await tester.scrollUntilVisible(
          padrePioBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(padrePioBtn);
        await tester.tap(padrePioBtn);
        await tester.pumpAndSettle();
        expect(find.byType(SaintDetailsSheet), findsOneWidget);
        expect(find.textContaining('Pio'), findsWidgets);
        Navigator.of(tester.element(find.byType(SaintDetailsSheet))).pop();
        await tester.pumpAndSettle();

        // Tapping back to Step 2 preserves Dead Sea Scrolls selection
        final step2Segment = find.byKey(
          const Key('confirmation_apologetics_step_whyChristianity'),
        );
        await tester.scrollUntilVisible(
          step2Segment,
          -250,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(step2Segment);
        await tester.tap(step2Segment);
        await tester.pumpAndSettle();
        expect(
          find.text('The Dead Sea Scrolls Prove Prophecy Predates Christ'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Section 3 Steps 1, 2, and 3 (including Miracles) render without overflow at 320px/2.0x textScale in RTL',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        const size = Size(320, 720);
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: const MediaQueryData(
                  size: size,
                  textScaler: TextScaler.linear(2.0),
                ),
                child: const ConfirmationDiscernmentScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Jump to Section 3 and exercise all 3 steps at 320px / 2.0x RTL
        final jumpGod = find.byKey(const Key('confirmation_jump_god'));
        await tester.ensureVisible(jumpGod);
        await tester.pumpAndSettle();
        await tester.tap(jumpGod);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final step2 = find.byKey(
          const Key('confirmation_apologetics_step_whyChristianity'),
        );
        await tester.ensureVisible(step2);
        await tester.tap(step2);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final step3 = find.byKey(
          const Key('confirmation_apologetics_step_whyCatholicism'),
        );
        await tester.ensureVisible(step3);
        await tester.tap(step3);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final miraclesChip = find.byKey(
          const Key('confirmation_god_thinker_miracles_and_signs'),
        );
        await tester.scrollUntilVisible(
          miraclesChip,
          150,
          scrollable: thinkerBarScrollable(),
        );
        await tester.ensureVisible(miraclesChip);
        await tester.tap(miraclesChip);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Step 2 Josephus & Dead Sea Scrolls links push real LibraryReaderScreen and WebsiteViewerScreen, re-tapping active thinker preserves sub-argument, and rapid double-tap on Saint opens one sheet',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const ConfirmationDiscernmentScreen()),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('confirmation_jump_god')));
        await tester.pumpAndSettle();

        // 1. Re-tapping active Aquinas chip must preserve Way 3 selection
        final way3Chip = find.byKey(
          const Key('confirmation_god_way_aquinas_contingency'),
        );
        await tester.ensureVisible(way3Chip);
        await tester.tap(way3Chip);
        await tester.pumpAndSettle();
        expect(
          find.text('The Third Way: Contingency & Necessity'),
          findsOneWidget,
        );

        final aquinasChip = find.byKey(
          const Key('confirmation_god_thinker_aquinas'),
        );
        await tester.ensureVisible(aquinasChip);
        await tester.pumpAndSettle();
        await tester.tap(aquinasChip);
        await tester.pumpAndSettle();
        expect(
          find.text('The Third Way: Contingency & Necessity'),
          findsOneWidget,
        );

        // 2. Step 2 -> Josephus Antiquities Book 18 Ch. 3 -> LibraryReaderScreen
        final step2Seg = find.byKey(
          const Key('confirmation_apologetics_step_whyChristianity'),
        );
        await tester.ensureVisible(step2Seg);
        await tester.pumpAndSettle();
        await tester.tap(step2Seg);
        await tester.pumpAndSettle();

        final josephusBtn = find.byKey(
          const Key('confirmation_god_read_christ_josephus_tacitus'),
        );
        await tester.scrollUntilVisible(
          josephusBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(josephusBtn);
        await tester.tap(josephusBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        final reader = tester.widget<LibraryReaderScreen>(
          find.byType(LibraryReaderScreen),
        );
        expect(reader.bookItem.id, equals('josephus_antiquities'));
        expect(reader.initialVolumeKey, equals('book18'));
        expect(
          reader.initialSectionId,
          equals('sec_josephus_antiquities_b18_3'),
        );
        expect(reader.initialItemIndex, equals(2));

        await tester.pageBack();
        await tester.pumpAndSettle();

        // 3. Step 2 -> Dead Sea Scrolls (1Q8) -> WebsiteViewerScreen
        final thinkerBar = find.byKey(
          const Key('confirmation_god_thinker_bar'),
        );
        await tester.scrollUntilVisible(
          thinkerBar,
          -200,
          scrollable: hubScrollable(),
        );
        await tester.tap(
          find.byKey(const Key('confirmation_god_thinker_dead_sea_scrolls')),
        );
        await tester.pumpAndSettle();

        final dssBtn = find.byKey(
          const Key('confirmation_god_read_christ_dead_sea_scrolls'),
        );
        await tester.scrollUntilVisible(
          dssBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(dssBtn);
        await tester.tap(dssBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(WebsiteViewerScreen), findsOneWidget);
        final viewer = tester.widget<WebsiteViewerScreen>(
          find.byType(WebsiteViewerScreen),
        );
        expect(
          viewer.url,
          equals(
            'https://www.deadseascrolls.org.il/explore-the-archive/manuscript/1Q8-1',
          ),
        );

        Navigator.of(tester.element(find.byType(WebsiteViewerScreen))).pop();
        await tester.pumpAndSettle();
        expect(find.byType(WebsiteViewerScreen), findsNothing);

        // 4. Step 3 -> Miracles -> Lourdes -> rapid double-tap opens only one SaintDetailsSheet
        final step3 = find.byKey(
          const Key('confirmation_apologetics_step_whyCatholicism'),
        );
        await tester.scrollUntilVisible(
          step3,
          -250,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(step3);
        await tester.tap(step3);
        await tester.pumpAndSettle();

        final miraclesChip = find.byKey(
          const Key('confirmation_god_thinker_miracles_and_signs'),
        );
        await tester.scrollUntilVisible(
          miraclesChip,
          150,
          scrollable: thinkerBarScrollable(),
        );
        await tester.ensureVisible(miraclesChip);
        await tester.tap(miraclesChip);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('confirmation_god_way_miracle_lourdes')),
        );
        await tester.pumpAndSettle();

        final bernadetteBtn = find.byKey(
          const Key('confirmation_apologetics_saint_miracle_lourdes'),
        );
        await tester.scrollUntilVisible(
          bernadetteBtn,
          200,
          scrollable: hubScrollable(),
        );
        await tester.ensureVisible(bernadetteBtn);
        await tester.tap(bernadetteBtn);
        await tester.tap(bernadetteBtn, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.byType(SaintDetailsSheet), findsOneWidget);
      },
    );
  });
}
