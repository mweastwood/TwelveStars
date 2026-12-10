import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/reader/library_reader_adapter.dart';
import 'package:twelve_stars/logic/reader/reader_models.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/widgets/library_section_view.dart';
import 'package:twelve_stars/widgets/reader/reader_annotation_chip.dart';
import 'package:twelve_stars/widgets/reader/reader_selection_action_bar.dart';

void main() {
  late BibleDatabase testDb;

  setUp(() {
    testDb = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = testDb;
    PrayerDatabase.mockSettings = UserSettings();
    UserSettingsController.instance.resetForTesting();
  });

  tearDown(() async {
    UserSettingsController.instance.resetForTesting();
    PrayerDatabase.mockSettings = null;
    await testDb.close();
  });

  group('LibrarySectionView Option 1 (Spacing + Pilcrow)', () {
    final proseSection = BookSection(
      id: 'sec_conf_12',
      title: 'Chapter 12',
      subtitle: 'The Conversion in the Garden',
      content: [
        ContentItem(
          type: 'text',
          text:
              '1. I was saying these things and weeping in the most bitter contrition of my heart, '
              'when, lo, I heard the voice as of a boy or girl coming from a neighbouring house, '
              'chanting, and oft repeating, "Take up and read; take up and read." '
              'Immediately my countenance was changed, and I began most earnestly to consider '
              'whether it was usual for children in any kind of game to sing such words; '
              'nor could I remember ever to have heard the like (Rom 13:13).',
        ),
        ContentItem(
          type: 'text',
          text:
              '2. Closing the book, then, and putting my finger between the pages, '
              'I now with a tranquil countenance made it known to Alypius, '
              'and he disclosed to me what was wrought in his own heart as well.',
        ),
      ],
    );

    testWidgets(
      'renders pilcrow on paragraph starts, two-tier spacing, stripped prefixes, and clickable citations',
      (tester) async {
        String? tappedCitation;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: LibrarySectionView(
                section: proseSection,
                fontSize: 16.0,
                verseSystem: 'vulgate',
                onShowCrossRefModal: (_) {},
                onShowScriptureModal: (c) => tappedCitation = c.displayLabel,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final segmented = LibraryPassageSegmenter.segmentSection(proseSection);
        expect(segmented.passageCount, equals(3));

        // Header shows passage count and reading time
        expect(find.textContaining('3 passages'), findsOneWidget);

        // First passage under chapter divider shows clean bold "1" (no redundant ¶),
        // continuation shows "2", and mid-flow paragraph start shows "¶ 3".
        expect(find.text('1'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is Text && w.textSpan?.toPlainText() == '¶ 1',
          ),
          findsNothing,
        );
        expect(find.text('2'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is Text && w.textSpan?.toPlainText() == '¶ 3',
          ),
          findsOneWidget,
        );

        // Redundant leading "1. " / "2. " prefixes are stripped
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Text &&
                (w.textSpan?.toPlainText().startsWith('1. I was saying') ??
                    false),
          ),
          findsNothing,
        );

        // Verify two-tier vertical margin: row 0 (top 2), row 1 continuation (top 2),
        // row 2 new paragraph start (top 16)
        final containers = tester
            .widgetList<AnimatedContainer>(
              find.descendant(
                of: find.byType(LibrarySectionView),
                matching: find.byType(AnimatedContainer),
              ),
            )
            .toList();
        expect(containers, hasLength(3));
        expect((containers[0].margin as EdgeInsets).top, equals(2.0));
        expect((containers[1].margin as EdgeInsets).top, equals(2.0));
        expect((containers[2].margin as EdgeInsets).top, equals(16.0));

        // Inline Scripture citation chip remains interactive inside segmented passage
        await tester.tap(find.text('Romans 13:13'));
        await tester.pump();
        expect(tappedCitation, equals('Romans 13:13'));
      },
    );

    testWidgets(
      'omits pilcrow clutter and uses tight Bible-style spacing on pre-versified texts (e.g. 1 Clement Ch. 2)',
      (tester) async {
        final clementCh2 = BookSection(
          id: 'sec_first_clement_2',
          title: 'Chapter 2',
          subtitle: "Praise of the Corinthians' Former Virtue and Zeal",
          content: [
            ContentItem(
              type: 'text',
              text:
                  '1. And ye were all lowly in mind and free from arrogance, yielding rather than claiming submission.',
            ),
            ContentItem(
              type: 'text',
              text:
                  '2. Thus a profound and rich peace was given to all. An abundant outpouring also of the Holy Spirit fell upon all;',
            ),
            ContentItem(
              type: 'text',
              text:
                  '3. and, being full of holy counsel, ye stretched out your hands to Almighty God.',
            ),
            ContentItem(
              type: 'text',
              text: '4. Ye had conflict day and night for all the brotherhood.',
            ),
          ],
        );

        final segmented = LibraryPassageSegmenter.segmentSection(clementCh2);
        expect(segmented.showParagraphMarkers, isFalse);
        expect(segmented.rows[2].isParagraphStart, isFalse);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: LibrarySectionView(
                section: clementCh2,
                fontSize: 16.0,
                verseSystem: 'vulgate',
                onShowCrossRefModal: (_) {},
                onShowScriptureModal: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Zero pilcrow markers rendered; clean numbered rows 1..4 with tight 2px spacing
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Text && (w.textSpan?.toPlainText().contains('¶') ?? false),
          ),
          findsNothing,
        );
        expect(find.text('1'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);

        final containers = tester
            .widgetList<AnimatedContainer>(
              find.descendant(
                of: find.byType(LibrarySectionView),
                matching: find.byType(AnimatedContainer),
              ),
            )
            .toList();
        expect(containers, hasLength(4));
        for (final c in containers) {
          expect((c.margin as EdgeInsets).top, equals(2.0));
        }
      },
    );

    testWidgets(
      'displays favorite and comment chips for canonical, legacy hyphenated, .0, and clamped subIndex nodeIds',
      (tester) async {
        final comment = UserComment(
          id: 1,
          documentId: 'augustine_confessions',
          sectionIndex: 0,
          nodeId: 'book8:sec_conf_12_0.1',
          commentText: 'Memorable turning point',
          textPreview: 'Immediately my countenance...',
          createdAt: DateTime(2026, 1, 1),
        );
        final clampedComment = UserComment(
          id: 2,
          documentId: 'augustine_confessions',
          sectionIndex: 0,
          nodeId: 'book8:sec_conf_12_1.99',
          commentText: 'Clamped note on last passage',
          textPreview: 'Closing the book...',
          createdAt: DateTime(2026, 1, 2),
        );

        String? tappedNodeId;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: LibrarySectionView(
                section: proseSection,
                fontSize: 16.0,
                verseSystem: 'vulgate',
                volumeKey: 'book8',
                // Legacy hyphenated bookmark on item 0 matches passage 1 (subIndex 0)
                bookmarkedNodeIds: const {'sec_conf_12-0'},
                commentsMap: {
                  'book8:sec_conf_12_0.1': [comment],
                  'book8:sec_conf_12_1.99': [clampedComment],
                },
                onTapComments: (nodeId, _, _, _) => tappedNodeId = nodeId,
                onShowCrossRefModal: (_) {},
                onShowScriptureModal: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1 favorite chip + 2 comment chips
        expect(find.byType(ReaderAnnotationChip), findsNWidgets(3));
        final firstCommentChip = find.descendant(
          of: find.byType(ReaderAnnotationChip),
          matching: find.text('1'),
        );
        await tester.tap(firstCommentChip.first);
        await tester.pump();
        expect(tappedNodeId, equals('book8:sec_conf_12_0.1'));
      },
    );

    testWidgets(
      'renders cleanly without overflow under 2.0x textScaler, RTL, and 100+ passages with pilcrows enabled',
      (tester) async {
        final largeSection = BookSection(
          id: 'sec_large',
          title: 'Large Chapter',
          subtitle: '',
          content: List.generate(
            55,
            (i) => ContentItem(
              type: 'text',
              text:
                  '${i + 1}. First substantial sentence of paragraph ${i + 1} expounding carefully upon charity, humility, prayer, and steadfast perseverance in the daily spiritual life of the Church across all generations. '
                  'Second substantial sentence of paragraph ${i + 1} continuing the exposition with abundant detail so that each paragraph clearly exceeds the split threshold and spans at least two numbered rows past passage 100.',
            ),
          ),
        );

        final seg = LibraryPassageSegmenter.segmentSection(largeSection);
        expect(seg.passageCount, greaterThanOrEqualTo(105));
        expect(seg.showParagraphMarkers, isTrue);

        await tester.pumpWidget(
          MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 720),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: Scaffold(
                  body: LibrarySectionView(
                    section: largeSection,
                    fontSize: 20.0,
                    verseSystem: 'vulgate',
                    onShowCrossRefModal: (_) {},
                    onShowScriptureModal: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.textContaining('${seg.passageCount} passages'),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Text &&
                (w.textSpan?.toPlainText().startsWith('¶ 10') ?? false),
          ),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'styles lead vs continuation numerals and narrows number column when pilcrows are disabled',
      (tester) async {
        // Multi-row prose section (showParagraphMarkers == true):
        // Row 1 is bold, Row 2 continuation is dimmed w600.
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: LibrarySectionView(
                section: proseSection,
                fontSize: 16.0,
                verseSystem: 'vulgate',
                onShowCrossRefModal: (_) {},
                onShowScriptureModal: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final row1Text = tester.widget<Text>(find.text('1'));
        final row2Text = tester.widget<Text>(find.text('2'));
        expect(row1Text.style?.fontWeight, equals(FontWeight.bold));
        expect(row2Text.style?.fontWeight, equals(FontWeight.w600));
        final pilcrowGutterWidth = tester
            .widget<SizedBox>(
              find
                  .ancestor(of: find.text('1'), matching: find.byType(SizedBox))
                  .first,
            )
            .width!;

        // Pre-versified section (showParagraphMarkers == false):
        // All numerals are bold and number column narrows (no pilcrow space).
        final versifiedSection = BookSection(
          id: 'sec_versified',
          title: 'Versified',
          subtitle: '',
          content: [
            ContentItem(type: 'text', text: '1. First verse.'),
            ContentItem(type: 'text', text: '2. Second verse.'),
            ContentItem(type: 'text', text: '3. Third verse.'),
          ],
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: LibrarySectionView(
                section: versifiedSection,
                fontSize: 16.0,
                verseSystem: 'vulgate',
                onShowCrossRefModal: (_) {},
                onShowScriptureModal: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final v2Text = tester.widget<Text>(find.text('2'));
        expect(v2Text.style?.fontWeight, equals(FontWeight.bold));
        final versifiedGutterWidth = tester
            .widget<SizedBox>(
              find
                  .ancestor(of: find.text('1'), matching: find.byType(SizedBox))
                  .first,
            )
            .width!;
        expect(versifiedGutterWidth, lessThan(pilcrowGutterWidth));
      },
    );
  });

  group('LibraryReaderScreen sub-passage selection, bookmarking & deep-links', () {
    final confessionsBook = LibraryCatalog.findBookById(
      'augustine_confessions',
    )!;

    testWidgets(
      'long-pressing a segmented passage cites §N, saves sub-passage bookmark, and shows star badge',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/augustine_confessions_book8.json',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              bookItem: confessionsBook,
              initialVolumeKey: 'book8',
              initialAssetPath:
                  'assets/catechism/json/augustine_confessions_book8.json',
              initialSectionIndex: 11, // Chapter 12
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final sectionView = tester.widget<LibrarySectionView>(
          find.byType(LibrarySectionView),
        );
        final segmented = LibraryPassageSegmenter.segmentSection(
          sectionView.section,
        );
        expect(segmented.passageCount, greaterThan(3));

        // Perform an actual longPress gesture on passage 2's container
        final secondRow = find
            .descendant(
              of: find.byType(LibrarySectionView),
              matching: find.byType(AnimatedContainer),
            )
            .at(1);
        await tester.longPress(secondRow);
        await tester.pump();

        expect(find.byType(ReaderSelectionActionBar), findsOneWidget);
        expect(find.textContaining('§2'), findsOneWidget);

        // Save favorite from action bar
        await tester.tap(find.byTooltip('Save'));
        await tester.pumpAndSettle();

        final saved = await testDb.getLibraryBookmarks(
          documentId: confessionsBook.id,
        );
        expect(saved, hasLength(1));
        expect(saved.first.nodeId, endsWith('.1'));

        // Favorite star chip should now appear inside LibrarySectionView
        expect(find.byType(ReaderAnnotationChip), findsOneWidget);
      },
    );

    testWidgets(
      'deep-linking with initialSubIndex and GoRouter ?sub= highlights only that single passage',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/augustine_confessions_book8.json',
          );
        });

        final router = createAppRouter(
          initialLocation: AppRoutes.libraryBookPath(
            'augustine_confessions',
            volumeKey: 'book8',
            sectionId: 'sec_augustine_confessions_b8_12',
            itemIndex: 0,
            subIndex: 1,
          ),
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            theme: ThemeData.light(useMaterial3: true),
            routerConfig: router,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final reader = tester.widget<LibraryReaderScreen>(
          find.byType(LibraryReaderScreen),
        );
        expect(reader.initialSubIndex, equals(1));

        final containers = tester
            .widgetList<AnimatedContainer>(
              find.descendant(
                of: find.byType(LibrarySectionView),
                matching: find.byType(AnimatedContainer),
              ),
            )
            .toList();

        bool isHighlighted(AnimatedContainer c) {
          final color = (c.decoration as BoxDecoration?)?.color;
          return color != null && color != Colors.transparent;
        }

        expect(isHighlighted(containers[0]), isFalse);
        expect(isHighlighted(containers[1]), isTrue);
        if (containers.length > 2) {
          expect(isHighlighted(containers[2]), isFalse);
        }

        await tester.pump(const Duration(milliseconds: 2500));
      },
    );

    test(
      'groupBookmarkedNodeIdsForSection matches fallback sectionIndex 0 bookmark via sectionId',
      () {
        final bm = ReaderBookmark(
          id: '1',
          documentId: 'augustine_confessions',
          sectionIndex: 0, // e.g. ThematicBookmarkHelper timeout fallback
          nodeId: 'book8:sec_augustine_confessions_b8_12_0',
          textPreview: 'Take up and read',
          timestamp: DateTime(2026, 1, 1),
        );
        final matched = LibraryReaderAdapter.groupBookmarkedNodeIdsForSection(
          [bm],
          11,
          sectionId: 'sec_augustine_confessions_b8_12',
          currentVolumeKey: 'book8',
          isSeries: true,
        );
        expect(matched, contains('book8:sec_augustine_confessions_b8_12_0'));
      },
    );

    test(
      'LibraryHelper.searchCatalog populates subIndex for prose matches',
      () async {
        final results = await LibraryHelper.searchCatalog(
          'rioting drunkenness',
          catalog: [confessionsBook],
          limit: 5,
        );
        expect(results, isNotEmpty);
        expect(results.first.subIndex, isNotNull);
        expect(results.first.subIndex, greaterThan(0));
      },
    );
  });
}
