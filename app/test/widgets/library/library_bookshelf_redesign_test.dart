import 'package:drift/native.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart' hide materialAppWrapper;
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/library_tab.dart';
import 'package:twelve_stars/widgets/library/library_book_card.dart';
import 'package:twelve_stars/widgets/library/library_book_cover.dart';
import 'package:twelve_stars/widgets/library/library_book_detail_sheet.dart';
import 'package:twelve_stars/widgets/library/library_book_spine.dart';
import 'package:twelve_stars/widgets/library/library_daily_folio_banner.dart';
import 'package:twelve_stars/widgets/library/library_shelf_model.dart';
import '../../test_helper.dart';

void main() {
  late BibleDatabase testDb;

  setUpAll(() async {
    await loadAppFonts();
  });

  setUp(() {
    testDb = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = testDb;
    PrayerDatabase.mockSettings = null;
    UserSettingsController.instance.resetForTesting();
  });

  tearDown(() async {
    UserSettingsController.instance.resetForTesting();
    PrayerDatabase.mockSettings = null;
    BibleDatabaseHelper.db = null;
    await testDb.close();
  });

  group('LibraryShelf & LibraryBookStyles', () {
    test('maps all 57 catalog books cleanly onto 5 consolidated shelves', () {
      final catalog = LibraryHelper.getCatalog();
      final grouped = LibraryShelf.groupCatalog(catalog);

      expect(catalog.length, equals(57));
      expect(grouped.keys, containsAll(LibraryShelf.values));
      final totalMapped = grouped.values.fold<int>(
        0,
        (sum, books) => sum + books.length,
      );
      expect(totalMapped, equals(catalog.length));

      // Verify specific consolidated shelf placements
      expect(
        grouped[LibraryShelf.catechisms]!.map((b) => b.id),
        containsAll(['baltimore_catechism', 'council_of_trent', 'ccc_usccb']),
      );
      expect(
        grouped[LibraryShelf.councilsAndMagisterium]!.map((b) => b.id),
        containsAll([
          'seven_ecumenical_councils',
          'council_of_trent_canons',
          'vatican_i_constitutions',
          'vatican_ii_documents',
          'classic_papal_encyclicals',
          'modern_papal_encyclicals',
          'code_of_canon_law',
        ]),
      );
      expect(
        grouped[LibraryShelf.spiritualClassics]!.map((b) => b.id),
        containsAll([
          'kempis_imitation_of_christ',
          'montfort_true_devotion',
          'benedict_rule',
          'john_cross_dark_night_soul',
          'therese_story_of_a_soul',
          'catherine_dialogue',
          'ignatius_spiritual_exercises',
          'scupoli_spiritual_combat',
          'chesterton_orthodoxy',
          'chesterton_everlasting_man',
        ]),
      );
      expect(
        grouped[LibraryShelf.churchFathers]!.map((b) => b.id),
        containsAll([
          'didache_lightfoot',
          'first_clement_lightfoot',
          'justin_martyr_apologies',
          'augustine_confessions',
          'cyprian_unity_of_church',
          'josephus_antiquities',
          'dead_sea_scrolls',
        ]),
      );
      expect(
        grouped[LibraryShelf.doctorsOfTheChurch]!.map((b) => b.id),
        containsAll([
          'summa_theologiae',
          'summa_contra_gentiles',
          'aquinas_compendium_of_theology',
          'anselm_proslogion',
          'bonaventure_minds_road_to_god',
        ]),
      );
    });

    test('produces readable styles and valid Roman numerals for all books', () {
      for (final book in LibraryHelper.getCatalog()) {
        final style = LibraryBookStyles.forBook(book);
        expect(style.shortTitle.trim(), isNotEmpty);
        expect(style.spineWidth, greaterThanOrEqualTo(48.0));
        expect(style.spineHeight, greaterThanOrEqualTo(100.0));
      }
      expect(LibraryBookStyles.toRomanNumeral(4), equals('IV'));
      expect(LibraryBookStyles.toRomanNumeral(13), equals('XIII'));
      expect(LibraryBookStyles.toRomanNumeral(22), equals('XXII'));
      expect(
        LibraryCategoryIcons.forCategory('Catholic Apologetics'),
        equals(Icons.shield_outlined),
      );
    });

    testWidgets(
      'Book Detail Sheet renders DOCUMENTS web chips for Vatican II and forwards volumeKey on tap',
      (tester) async {
        final vaticanII = LibraryHelper.getCatalog().firstWhere(
          (b) => b.id == 'vatican_ii_documents',
        );
        expect(vaticanII.isWeb, isTrue);
        expect(vaticanII.isSeries, isTrue);

        String? openedBookId;
        String? openedVolKey;
        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => LibraryBookDetailSheet.show(
                    ctx,
                    bookItem: vaticanII,
                    isOnDesk: false,
                    onOpenReader:
                        (
                          book, {
                          volumeKey,
                          assetPath,
                          sectionId,
                          sectionIndex,
                        }) {
                          openedBookId = book.id;
                          openedVolKey = volumeKey;
                        },
                  ),
                  child: const Text('Open Vatican II'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Vatican II'));
        await tester.pumpAndSettle();

        expect(find.text('DOCUMENTS'), findsOneWidget);
        expect(find.text('16 Documents'), findsOneWidget);
        expect(find.text('Open Web Edition'), findsOneWidget);
        final lumenChip = find.widgetWithText(ActionChip, 'Lumen Gentium');
        expect(lumenChip, findsOneWidget);

        await tester.ensureVisible(lumenChip);
        await tester.tap(lumenChip);
        await tester.pumpAndSettle();

        expect(openedBookId, equals('vatican_ii_documents'));
        expect(openedVolKey, equals('lumen_gentium'));
      },
    );

    testWidgets(
      'Book Detail Sheet for multi-document web series with null book.webUrl opens document picker on primary CTA',
      (tester) async {
        final modernEnc = LibraryHelper.getCatalog().firstWhere(
          (b) => b.id == 'modern_papal_encyclicals',
        );
        expect(modernEnc.isWeb, isTrue);
        expect(modernEnc.webUrl, isNull);
        final fallbackWeb = modernEnc.resolveWebTarget();
        expect(fallbackWeb, isNotNull);
        expect(fallbackWeb!.url, startsWith('https://www.vatican.va/'));

        String? openedVolKey;
        String? openedAsset;
        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => LibraryBookDetailSheet.show(
                    ctx,
                    bookItem: modernEnc,
                    isOnDesk: false,
                    onOpenReader:
                        (
                          book, {
                          volumeKey,
                          assetPath,
                          sectionId,
                          sectionIndex,
                        }) {
                          openedVolKey = volumeKey;
                          openedAsset = assetPath;
                        },
                  ),
                  child: const Text('Open Modern Encyclicals'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Modern Encyclicals'));
        await tester.pumpAndSettle();

        expect(find.text('15 Documents'), findsOneWidget);
        expect(find.text('DOCUMENTS'), findsOneWidget);

        // Tapping Open Web Edition opens the document picker rather than a broken reader
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Select from 15 official documents'),
          findsOneWidget,
        );

        await tester.tap(find.byType(ListTile).first);
        await tester.pumpAndSettle();
        expect(openedVolKey, equals(modernEnc.volumes!.first.volumeKey));
        expect(openedAsset, isNull);
      },
    );
  });

  group('Reading Desk Explicit Control & Book Detail Sheet', () {
    testWidgets(
      'Reading Desk stays hidden until user explicitly taps Add to Desk, ignores reading-only books, and hides again on Remove from Desk',
      (tester) async {
        // Seed a reading position WITHOUT adding to desk -> Desk MUST stay hidden
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/first_clement_lightfoot.json',
          );
          await testDb.saveBookReadingPosition(
            bookId: 'first_clement_lightfoot',
            sectionIndex: 2,
            sectionId: 'sec_3',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        // Explicit-only invariant: reading position alone does NOT populate Desk
        expect(
          find.byKey(const Key('library_reading_desk_shelf')),
          findsNothing,
        );

        // Tap 1 Clement spine -> opens Book Detail Sheet first
        final clementSpine = find.byKey(
          const ValueKey('book_spine_first_clement_lightfoot'),
        );
        await tester.ensureVisible(clementSpine);
        await tester.tap(clementSpine);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('library_book_detail_sheet')),
          findsOneWidget,
        );
        expect(find.text('Resume Reading'), findsOneWidget);
        expect(find.text('Add to Desk'), findsOneWidget);

        // Tap Add to Desk -> persists in DB and toggles button label live
        await tester.tap(find.byKey(const Key('book_sheet_desk_toggle')));
        await tester.pumpAndSettle();
        expect(find.text('Remove from Desk'), findsOneWidget);

        // Close sheet -> Reading Desk shelf is now visible with 1 Clement cover
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('library_reading_desk_shelf')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('desk_book_cover_first_clement_lightfoot')),
          findsOneWidget,
        );

        // Tapping the Desk cover also opens Book Detail Sheet first
        final deskCover = find.byKey(
          const ValueKey('desk_book_cover_first_clement_lightfoot'),
        );
        await tester.ensureVisible(deskCover);
        await tester.pumpAndSettle();
        await tester.tap(deskCover);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('library_book_detail_sheet')),
          findsOneWidget,
        );
        expect(find.text('Remove from Desk'), findsOneWidget);

        // Remove from Desk -> closes back to hidden Desk while preserving reading position
        await tester.tap(find.byKey(const Key('book_sheet_desk_toggle')));
        await tester.pumpAndSettle();
        expect(find.text('Add to Desk'), findsOneWidget);

        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('library_reading_desk_shelf')),
          findsNothing,
        );

        // Reading position must remain untouched in DB
        final pos = await tester.runAsync(
          () => testDb.getBookReadingPosition('first_clement_lightfoot'),
        );
        expect(pos?.sectionIndex, equals(2));
      },
    );

    testWidgets(
      'Active PR #792 ribbons peek on spines/covers and Book Detail Sheet jumps straight to tapped ribbon',
      (tester) async {
        await tester.runAsync(() async {
          final data = await LibraryHelper.loadBookData(
            'assets/catechism/json/first_clement_lightfoot.json',
          );
          await testDb.addBookToDesk('first_clement_lightfoot');
          await testDb.setLibraryRibbon(
            bookId: 'first_clement_lightfoot',
            ribbonIndex: 0, // Red Ribbon
            sectionIndex: 3,
            sectionId: data.sections[3].id,
            sectionTitle: data.sections[3].title,
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        final deskCover = find.byKey(
          const ValueKey('desk_book_cover_first_clement_lightfoot'),
        );
        expect(deskCover, findsOneWidget);

        await tester.tap(deskCover);
        await tester.pumpAndSettle();

        expect(find.text('BOOKMARK RIBBONS'), findsOneWidget);
        final ribbonChip = find.textContaining('Red Ribbon:');
        expect(ribbonChip, findsOneWidget);

        await tester.ensureVisible(ribbonChip);
        await tester.tap(ribbonChip);
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('Section 4 of 65'), findsOneWidget);
      },
    );

    testWidgets(
      'Spine/cover semantics expose tap actions and multi-volume Book Detail Sheet with ribbons avoids overflow at 320px width and 2.0x textScaler',
      (tester) async {
        final baltimore = LibraryHelper.getCatalog().firstWhere(
          (b) => b.id == 'baltimore_catechism',
        );
        final sampleRibbon = LibraryRibbon(
          bookId: baltimore.id,
          ribbonIndex: 1,
          volumeKey: baltimore.volumes![1].volumeKey,
          sectionIndex: 2,
          sectionTitle: 'Lesson 3',
          updatedAt: DateTime(2026, 12, 25),
        );
        final semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 640),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: Scaffold(
                  body: Column(
                    children: [
                      LibraryBookSpine(
                        bookItem: baltimore,
                        ribbons: [sampleRibbon],
                        onTap: () {},
                      ),
                      LibraryBookCover(
                        bookItem: baltimore,
                        ribbons: [sampleRibbon],
                        onTap: () {},
                      ),
                      Builder(
                        builder: (ctx) => ElevatedButton(
                          onPressed: () => LibraryBookDetailSheet.show(
                            ctx,
                            bookItem: baltimore,
                            isOnDesk: true,
                            ribbons: [sampleRibbon],
                            onToggleDesk: (_) async {},
                            onOpenReader:
                                (
                                  book, {
                                  volumeKey,
                                  assetPath,
                                  sectionId,
                                  sectionIndex,
                                }) {},
                          ),
                          child: const Text('Open Sheet'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final spineSem = tester.getSemantics(
            find.byKey(const ValueKey('book_spine_baltimore_catechism')),
          );
          expect(spineSem.label, contains('Baltimore Catechism'));
          expect(
            spineSem.getSemanticsData().hasAction(SemanticsAction.tap),
            isTrue,
          );

          final coverSem = tester.getSemantics(
            find.byKey(const ValueKey('desk_book_cover_baltimore_catechism')),
          );
          expect(coverSem.label, contains('on your reading desk'));
          expect(
            coverSem.getSemanticsData().hasAction(SemanticsAction.tap),
            isTrue,
          );

          await tester.tap(find.text('Open Sheet'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Remove from Desk'), findsOneWidget);
          expect(find.text('VOLUMES'), findsOneWidget);
          expect(find.text('Browse All'), findsOneWidget);
          expect(find.text('BOOKMARK RIBBONS'), findsOneWidget);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    testWidgets(
      'Book Detail Sheet resolves legacy volume-less series ribbons and invokes onOpenReader once',
      (tester) async {
        final confessions = LibraryHelper.getCatalog().firstWhere(
          (b) => b.id == 'augustine_confessions',
        );
        final legacyRibbon = LibraryRibbon(
          bookId: confessions.id,
          ribbonIndex: 2,
          volumeKey: null,
          sectionIndex: 4,
          sectionTitle: 'Chapter 5',
          updatedAt: DateTime(2026, 12, 25),
        );
        int openCalls = 0;
        String? openedVolKey;
        int? openedSecIdx;

        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => LibraryBookDetailSheet.show(
                    ctx,
                    bookItem: confessions,
                    isOnDesk: false,
                    ribbons: [legacyRibbon],
                    onOpenReader:
                        (
                          book, {
                          volumeKey,
                          assetPath,
                          sectionId,
                          sectionIndex,
                        }) {
                          openCalls++;
                          openedVolKey = volumeKey;
                          openedSecIdx = sectionIndex;
                        },
                  ),
                  child: const Text('Open Confessions'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Confessions'));
        await tester.pumpAndSettle();

        final ribbonChip = find.textContaining('Green Ribbon:');
        expect(ribbonChip, findsOneWidget);
        await tester.ensureVisible(ribbonChip);
        await tester.tap(ribbonChip);
        await tester.pumpAndSettle();

        expect(openCalls, equals(1));
        expect(openedVolKey, equals(confessions.volumes!.first.volumeKey));
        expect(openedSecIdx, equals(4));
      },
    );

    testWidgets(
      'Book Detail Sheet catches Desk DB errors gracefully with inline feedback without flipping state',
      (tester) async {
        final clement = LibraryHelper.getCatalog().firstWhere(
          (b) => b.id == 'first_clement_lightfoot',
        );

        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => LibraryBookDetailSheet.show(
                    ctx,
                    bookItem: clement,
                    isOnDesk: false,
                    onToggleDesk: (_) async {
                      throw StateError('Simulated SQLite I/O failure');
                    },
                    onOpenReader:
                        (
                          book, {
                          volumeKey,
                          assetPath,
                          sectionId,
                          sectionIndex,
                        }) {},
                  ),
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Sheet'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('book_sheet_desk_toggle')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Add to Desk'), findsOneWidget);
        expect(find.byKey(const Key('book_sheet_desk_status')), findsOneWidget);
        expect(
          find.text('Could not update Reading Desk. Please try again.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'LibraryTab omits search bar and segmented button and renders Daily Folio Banner cleanly at 320px with 2.0x text scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(2.0),
              ),
              child: const Scaffold(body: LibraryTab()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(SegmentedButton), findsNothing);
        expect(find.byKey(const Key('library_mode_toggle')), findsNothing);
        expect(
          find.byKey(const Key('library_daily_folio_banner')),
          findsOneWidget,
        );

        // Verify tapping the Daily Folio Banner launches the Illuminated Folio reader cleanly
        tester.view.physicalSize = const Size(412, 844);
        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('library_daily_folio_banner')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('All Passages'), findsOneWidget);
      },
    );

    testWidgets(
      'LibraryDailyFolioBanner renders 1,600-char untruncated quote without overflow at 320px/2.0x and preserves SemanticsAction.tap',
      (tester) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final longExcerpt = List.filled(
            32,
            'You have made us for yourself, O Lord, and our heart is restless until it rests in you.',
          ).join(' ');
          expect(longExcerpt.length, greaterThan(1600));

          final passage = ThematicPassage(
            bookId: 'augustine_confessions',
            bookTitle: 'Confessions',
            author: 'St. Augustine of Hippo',
            sectionId: 'book_1',
            sectionTitle: 'Book I',
            itemIndex: 0,
            primaryTheme: 'prayer.contemplation',
            keyExcerpt: longExcerpt,
            oneSentenceSummary: 'Human longing for God.',
            fullText: longExcerpt,
          );

          var tapped = false;
          await tester.pumpWidget(
            buildTestableWidget(
              child: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 640),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: Scaffold(
                  body: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: LibraryDailyFolioBanner(
                      passage: passage,
                      onOpenPassages: () => tapped = true,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Swipe Passages'), findsNothing);

          final quoteWidget = tester.widget<Text>(
            find.byKey(const Key('library_daily_folio_banner_quote')),
          );
          expect(quoteWidget.maxLines, isNull);
          expect(quoteWidget.overflow, isNull);
          expect(quoteWidget.data, contains(longExcerpt));

          final bannerSemantics = tester.getSemantics(
            find.byType(LibraryDailyFolioBanner),
          );
          expect(bannerSemantics.label, contains(longExcerpt));
          expect(
            bannerSemantics.getSemanticsData().flagsCollection.isButton,
            isTrue,
          );
          expect(
            bannerSemantics.getSemanticsData().hasAction(SemanticsAction.tap),
            isTrue,
          );

          // Tap the visible top area of the tall expanded card
          final topLeft = tester.getTopLeft(
            find.byKey(const Key('library_daily_folio_banner')),
          );
          await tester.tapAt(topLeft + const Offset(24, 24));
          await tester.pump();
          expect(tapped, isTrue);

          // Also verify invoking SemanticsAction.tap directly activates the banner
          tapped = false;
          tester.semantics.tap(
            find.semantics.byLabel(RegExp("^Today's Passage:")),
          );
          await tester.pump();
          expect(tapped, isTrue);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );
  });
}
