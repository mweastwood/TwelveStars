import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/widgets/reader/library_ribbons_widget.dart';

void main() {
  late BibleDatabase testDb;

  setUpAll(() async {
    await loadAppFonts();
  });

  setUp(() {
    testDb = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = testDb;
    PrayerDatabase.mockSettings = UserSettings();
    UserSettingsController.instance.resetForTesting();
  });

  tearDown(() async {
    UserSettingsController.instance.resetForTesting();
    PrayerDatabase.mockSettings = null;
    BibleDatabaseHelper.db = null;
    await testDb.close();
  });

  LibraryRibbon makeRibbon({
    String bookId = 'first_clement',
    int ribbonIndex = 0,
    String? volumeKey,
    int sectionIndex = 0,
    String? sectionId = 'sec_1',
    String? sectionTitle = 'Chapter 1',
  }) {
    return LibraryRibbon(
      bookId: bookId,
      ribbonIndex: ribbonIndex,
      volumeKey: volumeKey,
      sectionIndex: sectionIndex,
      sectionId: sectionId,
      sectionTitle: sectionTitle,
      updatedAt: DateTime(2026, 1, 1),
    );
  }

  group('LibraryRibbonsWidget & LibraryPageRibbonsWidget', () {
    testWidgets(
      'renders 4 liturgical ribbons with correct tooltips, styling, and callbacks',
      (tester) async {
        int? tappedIndex;
        LibraryRibbon? tappedRibbon;
        int? longPressedIndex;

        final volumes = const [
          BaltimoreVolume(
            volumeKey: 'book1',
            name: 'The Confessions (Book I)',
            shortName: 'Book I',
            description: 'Early years',
            assetPath: 'assets/catechism/json/augustine_confessions_book1.json',
          ),
          BaltimoreVolume(
            volumeKey: 'book8',
            name: 'The Confessions (Book VIII)',
            shortName: 'Book VIII',
            description: 'Conversion in the Garden',
            assetPath: 'assets/catechism/json/augustine_confessions_book8.json',
          ),
        ];

        final ribbons = [
          makeRibbon(
            bookId: 'augustine_confessions',
            ribbonIndex: 0,
            volumeKey: 'book8',
            sectionIndex: 11,
            sectionId: 'sec_conf_8_12',
            sectionTitle: 'Chapter 12',
          ),
          makeRibbon(
            bookId: 'augustine_confessions',
            ribbonIndex: 2,
            volumeKey: null,
            sectionIndex: 3,
            sectionId: 'sec_4',
            sectionTitle: '',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: LibraryRibbonsWidget(
                ribbons: ribbons,
                volumes: volumes,
                onRibbonTap: (idx, ribbon) {
                  tappedIndex = idx;
                  tappedRibbon = ribbon;
                },
                onRibbonLongPress: (idx) {
                  longPressedIndex = idx;
                },
              ),
            ),
          ),
        );

        for (int i = 0; i < 4; i++) {
          expect(find.byKey(Key('library_ribbon_$i')), findsOneWidget);
        }

        // Check tooltips for assigned multi-volume, assigned fallback title,
        // and unassigned slots.
        final tooltips = tester
            .widgetList<Tooltip>(find.byType(Tooltip))
            .map((t) => t.message)
            .toList();
        expect(tooltips[0], equals('Red Ribbon: Book VIII · Chapter 12'));
        expect(tooltips[1], equals('Ribbon 2: Unassigned (Long press to set)'));
        expect(tooltips[2], equals('Green Ribbon: Section 4'));
        expect(tooltips[3], equals('Ribbon 4: Unassigned (Long press to set)'));

        // Assigned ribbons have elevation 2.0; unassigned have 0.0.
        final shapes = tester
            .widgetList<PhysicalShape>(find.byType(PhysicalShape))
            .toList();
        expect(shapes[0].elevation, equals(2.0));
        expect(shapes[1].elevation, equals(0.0));
        expect(shapes[2].elevation, equals(2.0));
        expect(shapes[3].elevation, equals(0.0));

        await tester.tap(find.byKey(const Key('library_ribbon_0')));
        expect(tappedIndex, equals(0));
        expect(tappedRibbon?.sectionTitle, equals('Chapter 12'));

        await tester.longPress(find.byKey(const Key('library_ribbon_3')));
        expect(longPressedIndex, equals(3));
      },
    );

    testWidgets(
      'LibraryPageRibbonsWidget matches sectionId, respects series volumeKey, and animates color swaps',
      (tester) async {
        final book1Ribbon = makeRibbon(
          bookId: 'augustine_confessions',
          ribbonIndex: 0,
          volumeKey: 'book1',
          sectionIndex: 0,
          sectionId: 'sec_b1_1',
          sectionTitle: 'Chapter 1',
        );

        // Non-matching volume in a series renders no page ribbon.
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 300,
                height: 400,
                child: Stack(
                  children: [
                    LibraryPageRibbonsWidget(
                      ribbons: [book1Ribbon],
                      sectionIndex: 0,
                      sectionId: 'sec_b8_1',
                      volumeKey: 'book8',
                      isSeries: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        expect(find.byType(LibraryPageRibbon), findsNothing);

        // Matching volume + sectionId renders Red page ribbon.
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 300,
                height: 400,
                child: Stack(
                  children: [
                    LibraryPageRibbonsWidget(
                      ribbons: [book1Ribbon],
                      sectionIndex: 0,
                      sectionId: 'sec_b1_1',
                      volumeKey: 'book1',
                      isSeries: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('library_page_ribbon_0')), findsOneWidget);

        // Swapping to Purple ribbon transitions smoothly.
        final purpleRibbon = makeRibbon(
          bookId: 'augustine_confessions',
          ribbonIndex: 3,
          volumeKey: 'book1',
          sectionIndex: 0,
          sectionId: 'sec_b1_1',
          sectionTitle: 'Chapter 1',
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 300,
                height: 400,
                child: Stack(
                  children: [
                    LibraryPageRibbonsWidget(
                      ribbons: [purpleRibbon],
                      sectionIndex: 0,
                      sectionId: 'sec_b1_1',
                      volumeKey: 'book1',
                      isSeries: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('library_page_ribbon_0')), findsNothing);
        expect(find.byKey(const Key('library_page_ribbon_3')), findsOneWidget);
      },
    );
  });

  group('LibraryReaderScreen Ribbon Interactions', () {
    final clementBook = LibraryHelper.getCatalog().firstWhere(
      (b) => b.id == 'first_clement_lightfoot',
    );
    final confessionsBook = LibraryHelper.getCatalog().firstWhere(
      (b) => b.id == 'augustine_confessions',
    );

    testWidgets(
      'tap unassigned shows hint, long-press places, tap jumps back, color swap replaces, same long-press removes, TOC shows badge',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(clementBook.defaultAssetPath!);
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              bookItem: clementBook,
              initialSectionIndex: 1, // Chapter 2
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Chapter 2'), findsOneWidget);
        expect(find.byType(LibraryPageRibbon), findsNothing);

        // 1. Tapping unassigned Red ribbon shows helpful SnackBar hint.
        await tester.tap(find.byKey(const Key('library_ribbon_0')));
        await tester.pumpAndSettle();
        expect(
          find.text('Long press this ribbon to bookmark the current section'),
          findsOneWidget,
        );

        // 2. Long-pressing Red ribbon places it on Chapter 2.
        await tester.longPress(find.byKey(const Key('library_ribbon_0')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('library_page_ribbon_0')), findsOneWidget);

        // Verify persisted in DB.
        final stored = await tester.runAsync(
          () => testDb.getLibraryRibbons(clementBook.id),
        );
        expect(stored, isNotNull);
        expect(stored!.length, equals(1));
        expect(stored.first.ribbonIndex, equals(0));
        expect(stored.first.sectionIndex, equals(1));

        // 3. Open TOC and verify Red ribbon badge appears on Chapter 2.
        await tester.tap(find.byTooltip('Table of Contents'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('library_toc_ribbon_0')), findsOneWidget);
        // Jump to Chapter 3 via TOC.
        await tester.tap(find.text('Chapter 3'));
        await tester.pumpAndSettle();
        expect(find.text('Chapter 3'), findsOneWidget);
        expect(find.byType(LibraryPageRibbon), findsNothing);

        // 4. Tap Red ribbon from Chapter 3 -> jumps right back to Chapter 2.
        await tester.tap(find.byKey(const Key('library_ribbon_0')));
        await tester.pumpAndSettle();
        expect(find.text('Chapter 2'), findsOneWidget);
        expect(find.byKey(const Key('library_page_ribbon_0')), findsOneWidget);

        // 5. Long-press Green ribbon on Chapter 2 -> replaces Red with Green.
        await tester.longPress(find.byKey(const Key('library_ribbon_2')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('library_page_ribbon_0')), findsNothing);
        expect(find.byKey(const Key('library_page_ribbon_2')), findsOneWidget);

        // 6. Long-press Green ribbon again on Chapter 2 -> removes it.
        await tester.longPress(find.byKey(const Key('library_ribbon_2')));
        await tester.pumpAndSettle();
        expect(find.byType(LibraryPageRibbon), findsNothing);
        expect(find.text('Removed Green Ribbon'), findsOneWidget);
        final afterRemoval = await tester.runAsync(
          () => testDb.getLibraryRibbons(clementBook.id),
        );
        expect(afterRemoval, isEmpty);
      },
    );

    testWidgets(
      'cached cross-volume jump from shorter volume (Book II, 10 sections) to higher index in longer volume (Book VIII Ch. 12) preserves exact index and reading state',
      (tester) async {
        final book2Asset = confessionsBook.volumes!
            .firstWhere((v) => v.volumeKey == 'book2')
            .assetPath;
        final book8Asset = confessionsBook.volumes!
            .firstWhere((v) => v.volumeKey == 'book8')
            .assetPath;

        // Pre-warm both volumes into LibraryHelper's LRU cache so switching
        // resolves on a microtask without an intermediate loading frame.
        await tester.runAsync(() async {
          final book2Data = await LibraryHelper.loadBookData(book2Asset);
          final book8Data = await LibraryHelper.loadBookData(book8Asset);
          expect(
            book2Data.sections.length,
            lessThan(book8Data.sections.length),
          );
          final ch12 = book8Data.sections[11];
          await testDb.setLibraryRibbon(
            bookId: confessionsBook.id,
            ribbonIndex: 1,
            volumeKey: 'book8',
            sectionIndex: 11,
            sectionId: ch12.id,
            sectionTitle: ch12.title,
          );
        });

        // Open Confessions at Book II Chapter 1 (10 sections < index 11).
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              bookItem: confessionsBook,
              initialVolumeKey: 'book2',
              initialSectionIndex: 0,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('Chapter 1'), findsOneWidget);
        expect(find.byType(LibraryPageRibbon), findsNothing);

        // Book II TOC must NOT show Book VIII's Gold ribbon badge.
        await tester.tap(find.byTooltip('Table of Contents'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('library_toc_ribbon_1')), findsNothing);
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();

        // Tap Gold ribbon -> switches to cached Book VIII Ch. 12 without
        // PageController clamping or corrupting _currentSectionIndex!
        await tester.tap(find.byKey(const Key('library_ribbon_1')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(find.text('Chapter 12'), findsOneWidget);
        expect(find.text('Section 12 of 12'), findsOneWidget);
        expect(find.byKey(const Key('library_page_ribbon_1')), findsOneWidget);

        // Verify persisted reading position was not overwritten by clamped page.
        final pos = await tester.runAsync(
          () => testDb.getBookReadingPosition(confessionsBook.id),
        );
        expect(pos, isNotNull);
        expect(pos!.volumeKey, equals('book8'));
        expect(pos.sectionIndex, equals(11));

        // Long-pressing Purple ribbon on Book VIII Ch. 12 persists volumeKey.
        await tester.longPress(find.byKey(const Key('library_ribbon_3')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('library_page_ribbon_3')), findsOneWidget);
        final saved = await tester.runAsync(
          () => testDb.getLibraryRibbons(confessionsBook.id),
        );
        expect(saved!.length, equals(1));
        expect(saved.first.ribbonIndex, equals(3));
        expect(saved.first.volumeKey, equals('book8'));
        expect(saved.first.sectionIndex, equals(11));

        // Book VIII TOC shows Purple ribbon badge on Chapter 12.
        await tester.tap(find.byTooltip('Table of Contents'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const Key('library_toc_ribbon_3')),
          200,
          scrollable: find.descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.byKey(const Key('library_toc_ribbon_3')), findsOneWidget);
      },
    );

    testWidgets(
      'handles missing volumeKey SnackBar, stale sectionId clamp, and legacy null volumeKey consistently on multi-volume series',
      (tester) async {
        final book1Asset = confessionsBook.volumes!
            .firstWhere((v) => v.volumeKey == 'book1')
            .assetPath;
        final book8Asset = confessionsBook.volumes!
            .firstWhere((v) => v.volumeKey == 'book8')
            .assetPath;

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(book1Asset);
          await LibraryHelper.loadBookData(book8Asset);
          // Slot 0: missing/removed volume key -> graceful SnackBar
          await testDb.setLibraryRibbon(
            bookId: confessionsBook.id,
            ribbonIndex: 0,
            volumeKey: 'nonexistent_vol',
            sectionIndex: 0,
            sectionId: 'sec_missing',
            sectionTitle: 'Lost Chapter',
          );
          // Slot 1: stale sectionId + out-of-bounds sectionIndex -> clamps to last section
          await testDb.setLibraryRibbon(
            bookId: confessionsBook.id,
            ribbonIndex: 1,
            volumeKey: 'book8',
            sectionIndex: 999,
            sectionId: 'stale_deleted_id',
            sectionTitle: 'Old Chapter',
          );
          // Slot 2: legacy volumeKey == null -> resolves to first volume (book1)
          await testDb.setLibraryRibbon(
            bookId: confessionsBook.id,
            ribbonIndex: 2,
            volumeKey: null,
            sectionIndex: 0,
            sectionId: null,
            sectionTitle: 'Chapter 1',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              bookItem: confessionsBook,
              initialVolumeKey: 'book8',
              initialSectionIndex: 0,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // 1. Tapping ribbon with nonexistent volumeKey shows graceful SnackBar.
        await tester.tap(find.byKey(const Key('library_ribbon_0')));
        await tester.pumpAndSettle();
        expect(
          find.text('Could not find volume for this ribbon'),
          findsOneWidget,
        );

        // 2. Tapping ribbon with stale sectionId + out-of-bounds index clamps to Section 12 of 12.
        await tester.tap(find.byKey(const Key('library_ribbon_1')));
        await tester.pumpAndSettle();
        expect(find.text('Section 12 of 12'), findsOneWidget);

        // 3. Tapping legacy null-volumeKey ribbon from Book VIII switches to Book I Ch. 1 and renders its page ribbon!
        await tester.tap(find.byKey(const Key('library_ribbon_2')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        expect(find.text('Chapter 1'), findsOneWidget);
        expect(find.byKey(const Key('library_page_ribbon_2')), findsOneWidget);
      },
    );

    testWidgets(
      'renders cleanly under RTL directionality with active page ribbon',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(clementBook.defaultAssetPath!);
          await testDb.setLibraryRibbon(
            bookId: clementBook.id,
            ribbonIndex: 0,
            sectionIndex: 0,
            sectionTitle: 'Chapter 1',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: LibraryReaderScreen(
                bookItem: clementBook,
                initialSectionIndex: 0,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('library_page_ribbon_0')), findsOneWidget);
      },
    );

    testWidgets(
      'LibraryReaderScreen with active liturgical Red ribbon golden',
      (tester) async {
        tester.view.physicalSize = const Size(412, 732);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final book8Asset = confessionsBook.volumes!
            .firstWhere((v) => v.volumeKey == 'book8')
            .assetPath;
        await tester.runAsync(() async {
          final book8Data = await LibraryHelper.loadBookData(book8Asset);
          final ch1 = book8Data.sections[0];
          await testDb.setLibraryRibbon(
            bookId: confessionsBook.id,
            ribbonIndex: 0,
            volumeKey: 'book8',
            sectionIndex: 0,
            sectionId: ch1.id,
            sectionTitle: ch1.title,
          );
          await testDb.setLibraryRibbon(
            bookId: confessionsBook.id,
            ribbonIndex: 2,
            volumeKey: 'book8',
            sectionIndex: 11,
            sectionId: book8Data.sections[11].id,
            sectionTitle: book8Data.sections[11].title,
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: LibraryReaderScreen(
              bookItem: confessionsBook,
              initialVolumeKey: 'book8',
              initialSectionIndex: 0,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(LibraryReaderScreen),
          matchesGoldenFile('goldens/library_reader_active_ribbon_golden.png'),
        );
      },
    );
  });
}
