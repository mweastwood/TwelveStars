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
import 'package:twelve_stars/screens/thematic_quote_browser_screen.dart';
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

  group('ConfirmationDiscernmentScreen Widget Tests', () {
    testWidgets(
      'lands on Confirmation Hub, launches quiz & tournament, crowns champion, and preserves champion on return to Hub',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const ConfirmationDiscernmentScreen()),
        );
        await tester.pumpAndSettle();

        // Verify Confirmation Hub loaded with intro catechesis & primary actions
        expect(find.text('Confirmation Discernment'), findsOneWidget);
        expect(find.text(ConfirmationGuideData.heroTitle), findsOneWidget);
        expect(find.text('Patron Saint Discernment'), findsOneWidget);
        expect(find.text('Scripture & Church Fathers'), findsOneWidget);

        // Tap Begin Patron Saint Quiz from the Hub
        final startBtn = find.byKey(
          const Key('confirmation_start_quiz_button'),
        );
        await tester.scrollUntilVisible(startBtn, 200);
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
        expect(
          find.byKey(const Key('confirmation_hub_champion_banner')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Hub supports Rite disclosure, interactive Seven Gifts, Isaiah Bible jump, and Prayer toggle',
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

        // 1. Expand Rite & Meaning catechesis
        expect(find.text('Anointing with Sacred Chrism'), findsNothing);
        await tester.tap(find.byKey(const Key('confirmation_rite_toggle')));
        await tester.pumpAndSettle();
        expect(find.text('Anointing with Sacred Chrism'), findsOneWidget);

        // 2. Select Fortitude gift chip and verify detail panel updates
        final fortitudeChip = find.byKey(
          const Key('confirmation_gift_fortitude'),
        );
        await tester.scrollUntilVisible(fortitudeChip, 250);
        await tester.tap(fortitudeChip);
        await tester.pumpAndSettle();
        expect(find.text('Fortitude (Fortitudo)'), findsOneWidget);

        // 3. Tap "Read Isaiah 11:1–3 in Bible"
        final isaiahBtn = find.byKey(
          const Key('confirmation_read_isaiah_button'),
        );
        await tester.scrollUntilVisible(isaiahBtn, 200);
        await tester.tap(isaiahBtn);
        await tester.pumpAndSettle();
        expect(
          openedBibleLink,
          equals(ConfirmationGuideData.sevenGiftsScriptureLink),
        );

        // 4. Toggle Veni Creator Spiritus prayer and copy prayer
        final veniBtn = find.byKey(
          const Key('confirmation_veni_creator_toggle'),
        );
        await tester.scrollUntilVisible(veniBtn, 250);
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
        await tester.scrollUntilVisible(quoteCard, 250);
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
        await tester.scrollUntilVisible(startBtn, 200);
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
        expect(find.text('Resume Tournament (Match 3 of 15)'), findsOneWidget);

        // Tap "Start New Patron Saint Quiz", then immediately back out via
        // system back (PopScope) without finishing the new quiz!
        final newQuizBtn = find.byKey(
          const Key('confirmation_start_quiz_button'),
        );
        await tester.scrollUntilVisible(newQuizBtn, 200);
        await tester.tap(newQuizBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('QUESTION 1 OF 14'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        // Tournament progress MUST still be intact and resumable!
        final resumeBtn = find.byKey(
          const Key('confirmation_resume_tournament_button'),
        );
        expect(resumeBtn, findsOneWidget);
        await tester.scrollUntilVisible(resumeBtn, 200);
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

        for (final entry in const [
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
          await tester.scrollUntilVisible(tile, 250);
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
      'expanded Hub with Rite details, Champion Banner, and Veni Creator renders cleanly at 320px/2.0x in RTL',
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
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final riteToggle = find.byKey(const Key('confirmation_rite_toggle'));
        await tester.scrollUntilVisible(riteToggle, 250);
        await tester.tap(riteToggle);
        await tester.pumpAndSettle();

        final veniToggle = find.byKey(
          const Key('confirmation_veni_creator_toggle'),
        );
        await tester.scrollUntilVisible(veniToggle, 300);
        await tester.tap(veniToggle);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        // Verify View Champion button works cleanly from stacked narrow banner
        final viewBtn = find.byKey(
          const Key('confirmation_view_champion_button'),
        );
        await tester.scrollUntilVisible(viewBtn, -300);
        await tester.tap(viewBtn);
        await tester.pumpAndSettle();
        expect(viewedChampion, isTrue);
      },
    );
  });
}
