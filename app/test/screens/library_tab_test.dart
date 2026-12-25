import 'dart:async';
import 'dart:math';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart' hide materialAppWrapper;
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/screens/library_tab.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/thematic_quote_browser_screen.dart';
import 'package:twelve_stars/widgets/reader/reader_selection_action_bar.dart';
import 'package:twelve_stars/widgets/saint_details_sheet.dart';
import '../test_helper.dart';

/// Polls until search results are rendered on screen, or until [timeout] is exceeded.
///
/// Alternates between [tester.runAsync] to allow the background isolate worker
/// (`compute`) to complete and post results back to the main isolate, and
/// [tester.pump] to process setState and rebuild the widget tree.
Future<void> _waitForSearchResults(
  WidgetTester tester, {
  Duration timeout = const Duration(seconds: 5),
  Duration step = const Duration(milliseconds: 50),
}) async {
  final maxAttempts = timeout.inMicroseconds ~/ step.inMicroseconds;
  for (var i = 0; i < maxAttempts; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(step);
    if (find.text('SEARCH RESULTS').evaluate().isNotEmpty &&
        find.byType(CircularProgressIndicator).evaluate().isEmpty) {
      return;
    }
  }
  throw TimeoutException(
    'Timed out waiting for search results to appear',
    timeout,
  );
}

Future<void> _openBookDetailSheet(WidgetTester tester, String bookId) async {
  final spineFinder = find.byKey(ValueKey('book_spine_$bookId'));
  await tester.ensureVisible(spineFinder);
  await tester.pumpAndSettle();
  await tester.tap(spineFinder);
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('library_book_detail_sheet')), findsOneWidget);
}

Future<void> _switchToTopicsTab(WidgetTester tester) async {
  await tester.tap(find.text('Topics'));
  await tester.pumpAndSettle();
}

Future<void> _tapInlineVolumeChip(WidgetTester tester, String shortName) async {
  final chip = find.widgetWithText(ActionChip, shortName);
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Future<void> _selectVolumeFromPicker(
  WidgetTester tester,
  String volumeName,
) async {
  final browseBtn = find.byKey(const Key('book_sheet_browse_all_volumes'));
  await tester.ensureVisible(browseBtn);
  await tester.pumpAndSettle();
  await tester.tap(browseBtn);
  await tester.pumpAndSettle();

  final volumeFinder = find.text(volumeName);
  await tester.scrollUntilVisible(
    volumeFinder,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.tap(volumeFinder);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibleDatabase testDb;

  setUp(() {
    testDb = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = testDb;
    ThematicHelper.mockRandom = Random(42);
    LibraryTab.mockNow = DateTime(2026, 9, 10);
  });

  tearDown(() async {
    ThematicHelper.mockRandom = null;
    LibraryTab.mockNow = null;
    await testDb.close();
  });

  group('LibraryTab Golden & Widget Tests', () {
    testGoldens('LibraryTab renders catalog correctly', (tester) async {
      final builder = GoldenBuilder.column()
        ..addScenario(
          'Library Tab Landing Catalog',
          const SizedBox(height: 600, child: Scaffold(body: LibraryTab())),
        );

      await tester.pumpWidgetBuilder(
        builder.build(),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );

      await screenMatchesGolden(tester, 'library_tab_catalog_golden');
    });

    testGoldens('LibraryTab renders continue reading hero card correctly', (
      tester,
    ) async {
      await testDb.addBookToDesk('didache_lightfoot');
      await testDb.saveBookReadingPosition(
        bookId: 'didache_lightfoot',
        sectionIndex: 2,
        sectionId: 'ch3',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/didache_lightfoot.json',
        );
        await ThematicHelper.loadAllPassages();
      });

      await tester.pumpWidgetBuilder(
        const Scaffold(body: LibraryTab()),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(
        tester,
        'library_tab_continue_reading_hero_golden',
      );
    });

    testGoldens('LibraryTab renders category filter state correctly', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await ThematicHelper.loadAllPassages();
      });

      await tester.pumpWidgetBuilder(
        const Scaffold(body: LibraryTab()),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await _switchToTopicsTab(tester);

      await screenMatchesGolden(tester, 'library_tab_category_filter_golden');
    });

    testGoldens('LibraryTab renders volume picker modal sheet correctly', (
      tester,
    ) async {
      await tester.pumpWidgetBuilder(
        const Scaffold(body: LibraryTab()),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'baltimore_catechism');
      final browseBtn = find.byKey(const Key('book_sheet_browse_all_volumes'));
      await tester.ensureVisible(browseBtn);
      await tester.pumpAndSettle();
      await tester.tap(browseBtn);
      await tester.pumpAndSettle();

      await screenMatchesGolden(
        tester,
        'library_tab_volume_picker_modal_golden',
      );
    });

    testGoldens('LibraryTab renders global search results correctly', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/didache_lightfoot.json',
        );
        await LibraryHelper.loadBookData(
          'assets/catechism/json/first_clement_lightfoot.json',
        );
      });

      await tester.pumpWidgetBuilder(
        const Scaffold(body: LibraryTab()),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField).first;
      await tester.runAsync(() async {
        await tester.enterText(searchField, 'Baptism');
      });
      await _waitForSearchResults(tester);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'library_tab_search_results_golden');
    });

    testGoldens('LibraryTab renders thematic spark card correctly', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await ThematicHelper.loadAllPassages();
      });

      await tester.pumpWidgetBuilder(
        const Scaffold(body: LibraryTab()),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      await _switchToTopicsTab(tester);

      final moreBtn = find.byTooltip('More from this theme');
      await tester.scrollUntilVisible(
        moreBtn,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(moreBtn);
      await tester.pumpAndSettle();

      await screenMatchesGolden(
        tester,
        'library_tab_thematic_spark_card_golden',
      );
    });

    testGoldens('LibraryTab renders favorites tab correctly', (tester) async {
      await testDb.saveLibraryBookmark(
        LibraryBookmarksCompanion.insert(
          documentId: 'didache_lightfoot',
          sectionIndex: 0,
          nodeId: 'ch1_0',
          textPreview:
              'The Didache, Chapter 1\nThere are two ways, one of life and one of death...',
          createdAt: DateTime.now(),
        ),
      );
      await testDb.saveLibraryBookmark(
        LibraryBookmarksCompanion.insert(
          documentId: 'first_clement_lightfoot',
          sectionIndex: 0,
          nodeId: 'ch1_0',
          textPreview:
              'First Clement, Chapter 1\nThe Church of God which sojourneth at Rome...',
          createdAt: DateTime.now(),
        ),
      );

      await tester.pumpWidgetBuilder(
        const Scaffold(body: LibraryTab()),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('library_saved_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'library_tab_favorites_tab_golden');
    });

    testGoldens('LibraryTab renders comments tab correctly', (tester) async {
      await testDb.saveComment(
        UserCommentsCompanion.insert(
          documentId: 'didache_lightfoot',
          sectionIndex: 0,
          nodeId: 'ch1_0',
          commentText: 'Insight on the two ways in early Christian teaching',
          textPreview: const Value(
            'There are two ways, one of life and one of death',
          ),
          createdAt: DateTime.now(),
        ),
      );
      await testDb.saveComment(
        UserCommentsCompanion.insert(
          documentId: 'baltimore_catechism',
          sectionIndex: 0,
          nodeId: 'no1:lesson_01_1',
          commentText: 'Explanation of the end of man',
          textPreview: const Value('Who made the world? God made the world.'),
          createdAt: DateTime.now(),
        ),
      );

      await tester.pumpWidgetBuilder(
        const Scaffold(body: LibraryTab()),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('library_saved_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Comments'));
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'library_tab_comments_tab_golden');
    });

    testGoldens(
      'LibraryTab renders saint details sheet when author is tapped',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        await tester.pumpWidgetBuilder(
          const Scaffold(body: LibraryTab()),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'first_clement_lightfoot');
        final authorFinder = find.byKey(const Key('book_sheet_author_saint'));
        await tester.ensureVisible(authorFinder);
        await tester.pumpAndSettle();
        await tester.tap(authorFinder);
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'library_tab_saint_details_sheet_golden',
        );
      },
    );

    testWidgets('renders catalog header and book cards', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('library_mode_toggle')), findsOneWidget);
      expect(find.text('Bookshelves'), findsOneWidget);
      expect(find.text('Topics'), findsOneWidget);

      // Verify all 4 consolidated bookshelf headers render
      expect(find.text('SPIRITUAL CLASSICS'), findsOneWidget);
      expect(find.text('CATECHISMS'), findsOneWidget);
      expect(find.text('CHURCH FATHERS'), findsOneWidget);
      expect(find.text('DOCTORS OF THE CHURCH'), findsOneWidget);

      // Verify every catalog book has a book spine rendered on a shelf
      for (final book in LibraryHelper.getCatalog()) {
        expect(
          find.byKey(ValueKey('book_spine_${book.id}')),
          findsOneWidget,
          reason: 'Expected spine for ${book.id} (${book.title})',
        );
      }
    });

    testWidgets('tapping Gregory volume chip opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/gregory_theological_orations_oration5.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'gregory_theological_orations');
      await _tapInlineVolumeChip(tester, 'Oration V');

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('The Five Theological Orations'), findsWidgets);
    });

    testWidgets(
      'tapping Aquinas Compendium volume chip opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/aquinas_compendium_of_theology_part1.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'aquinas_compendium_of_theology');
        await _tapInlineVolumeChip(tester, 'Part I');

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('Compendium of Theology'), findsWidgets);
      },
    );

    testWidgets(
      'tapping Aquinas Catechetical volume chip opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/aquinas_catechetical_creed.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'aquinas_catechetical_instructions');
        await _tapInlineVolumeChip(tester, 'The Creed');

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('The Catechetical Instructions'), findsWidgets);
      },
    );

    testWidgets(
      'tapping St. Francis de Sales volume chip opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/sales_devout_life_part1.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'francis_de_sales_devout_life');
        await _tapInlineVolumeChip(tester, 'Part I');

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('Introduction to the Devout Life'), findsWidgets);
      },
    );

    testWidgets('tapping Cyril volume chip opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/cyril_catechetical_lectures_vol4.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'cyril_catechetical_lectures');
      await _tapInlineVolumeChip(tester, 'Vol. IV');

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('Catechetical Lectures'), findsWidgets);
    });

    testWidgets('tapping Confessions volume chip opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/augustine_confessions_book8.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'augustine_confessions');
      await _selectVolumeFromPicker(
        tester,
        'Book VIII (Conversion in the Garden)',
      );

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('The Confessions'), findsWidgets);
    });

    testWidgets('tapping City of God volume chip opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/augustine_city_of_god_book19.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'augustine_city_of_god');
      await _selectVolumeFromPicker(
        tester,
        'Book XIX (Peace & the Supreme Good)',
      );

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('The City of God'), findsWidgets);
    });

    testWidgets('tapping Irenaeus volume chip opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/irenaeus_against_heresies_book3.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'irenaeus_against_heresies');
      await _tapInlineVolumeChip(tester, 'Book III');

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('Against Heresies'), findsWidgets);
    });

    testWidgets('tapping Justin Martyr volume chip opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/justin_first_apology_dods.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'justin_martyr_apologies');
      await _tapInlineVolumeChip(tester, 'First Apology');

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('Apologies of St. Justin Martyr'), findsWidgets);
    });

    testWidgets('tapping volume chip opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/baltimore_1.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'baltimore_catechism');
      await _tapInlineVolumeChip(tester, 'No. 1');

      // Reader screen should be visible
      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('Baltimore Catechism'), findsWidgets);
    });

    testWidgets('tapping Ignatius volume chip opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/ignatius_romans_lightfoot.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'ignatius_epistles');
      await _tapInlineVolumeChip(tester, 'Romans');

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('Epistles of St. Ignatius'), findsWidgets);
    });

    testWidgets('tapping Polycarp volume chip opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/polycarp_philippians_lightfoot.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'polycarp_writings');
      await _tapInlineVolumeChip(tester, 'Philippians');

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('Epistle & Martyrdom of St. Polycarp'), findsWidgets);
    });

    testWidgets(
      'tapping Polycarp Martyrdom volume chip opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/polycarp_martyrdom_lightfoot.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'polycarp_writings');
        await _tapInlineVolumeChip(tester, 'Martyrdom');

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('Epistle & Martyrdom of St. Polycarp'), findsWidgets);
      },
    );

    testWidgets(
      'tapping Read Book on The Epistle to Diognetus opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/diognetus_lightfoot.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'diognetus_lightfoot');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('The Epistle to Diognetus'), findsWidgets);
      },
    );

    testWidgets(
      'tapping Read Book on First Clement opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/first_clement_lightfoot.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'first_clement_lightfoot');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('First Epistle of Clement'), findsWidgets);
      },
    );

    testWidgets(
      'tapping Read Book on True Devotion to Mary opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/montfort_true_devotion.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'montfort_true_devotion');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('True Devotion to Mary'), findsWidgets);
      },
    );

    testWidgets(
      'tapping Read Book on The Imitation of Christ opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/kempis_imitation_of_christ.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'kempis_imitation_of_christ');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('The Imitation of Christ'), findsWidgets);
      },
    );

    testWidgets('tapping Read Book on Didache opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/didache_lightfoot.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'didache_lightfoot');
      await tester.tap(find.byKey(const Key('book_sheet_read_button')));
      await tester.pumpAndSettle();

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('The Didache'), findsWidgets);
    });

    testWidgets(
      'tapping Ambrose On the Mysteries volume chip opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/ambrose_on_the_mysteries.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'ambrose_mysteries_and_sacraments');
        await _tapInlineVolumeChip(tester, 'On the Mysteries');

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('On the Mysteries'), findsWidgets);
      },
    );

    testWidgets(
      'tapping Read Book on Basil on the Holy Spirit opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/basil_on_the_holy_spirit.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'basil_on_the_holy_spirit');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('On the Holy Spirit'), findsWidgets);
      },
    );

    testWidgets(
      'tapping Read Book on The Commonitory opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/vincent_commonitory.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'vincent_commonitory');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('The Commonitory'), findsWidgets);
      },
    );

    testWidgets(
      'tapping Read Book on Life of St. Anthony opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/athanasius_life_of_anthony.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'athanasius_life_of_anthony');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('Life of St. Anthony'), findsWidgets);
      },
    );

    testWidgets(
      'tapping The Way of Perfection volume chip opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/teresa_way_perfection_part1.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'teresa_way_of_perfection');
        await _tapInlineVolumeChip(tester, 'Vol. I');

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('The Way of Perfection'), findsWidgets);
      },
    );

    testWidgets('tapping Cur Deus Homo volume chip opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/anselm_cur_deus_homo_book1.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'anselm_cur_deus_homo');
      await _tapInlineVolumeChip(tester, 'Book I');

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('Cur Deus Homo'), findsWidgets);
    });

    testWidgets('tapping Read Book on Proslogion opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/anselm_proslogion.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'anselm_proslogion');
      await tester.tap(find.byKey(const Key('book_sheet_read_button')));
      await tester.pumpAndSettle();

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('Proslogion'), findsWidgets);
    });

    testWidgets(
      'tapping Read Book on The Rule of St. Benedict opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/benedict_rule.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'benedict_rule');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('The Rule of St. Benedict'), findsWidgets);
      },
    );

    testWidgets(
      'tapping Read Book on The Mind\'s Road to God opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/bonaventure_minds_road_to_god.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'bonaventure_minds_road_to_god');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text("The Mind's Road to God"), findsWidgets);
      },
    );

    testWidgets('Favorites tab displays saved bookmarks and can delete them', (
      tester,
    ) async {
      await testDb.saveLibraryBookmark(
        LibraryBookmarksCompanion.insert(
          documentId: 'didache',
          sectionIndex: 0,
          nodeId: 'ch1_0',
          textPreview: 'The Didache, Chapter 1, Q. 1\nThere are two ways...',
          createdAt: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      // Open Saved modal sheet and tap Favorites tab
      await tester.tap(find.byKey(const Key('library_saved_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();

      expect(find.text('The Didache, Chapter 1, Q. 1'), findsOneWidget);
      expect(find.text('There are two ways...'), findsOneWidget);

      // Delete the favorite
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      expect(
        find.text('No favorite passages saved in Library yet.'),
        findsOneWidget,
      );
    });

    testWidgets('Comments tab displays saved comments and can delete them', (
      tester,
    ) async {
      await testDb.saveComment(
        UserCommentsCompanion.insert(
          documentId: 'baltimore_catechism',
          sectionIndex: 0,
          nodeId: 'no1:lesson_01_1',
          commentText: 'Important lesson on God.',
          createdAt: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      // Open Saved modal sheet and tap Comments tab
      await tester.tap(find.byKey(const Key('library_saved_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Comments'));
      await tester.pumpAndSettle();

      expect(find.text('Important lesson on God.'), findsOneWidget);

      // Tap Delete icon -> confirmation dialog appears
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      expect(find.text('Delete Comment'), findsOneWidget);
      expect(
        find.text('Are you sure you want to delete this comment?'),
        findsOneWidget,
      );

      // Tap Cancel -> comment remains
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Important lesson on God.'), findsOneWidget);

      // Tap Delete again -> confirm deletion
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('No comments on library books yet.'), findsOneWidget);
    });

    testWidgets('category filter chips filter books correctly', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      // Initially Bookshelves mode is active with all 4 consolidated shelves
      expect(find.byKey(const Key('library_mode_toggle')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('library_shelf_spiritualClassics')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('library_shelf_catechisms')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('library_shelf_churchFathers')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('library_shelf_doctorsOfTheChurch')),
        findsOneWidget,
      );

      // Verify consolidated shelf groupings
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('library_shelf_catechisms')),
          matching: find.byKey(
            const ValueKey('book_spine_baltimore_catechism'),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('library_shelf_churchFathers')),
          matching: find.byKey(const ValueKey('book_spine_didache_lightfoot')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('library_shelf_spiritualClassics')),
          matching: find.byKey(
            const ValueKey('book_spine_kempis_imitation_of_christ'),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('library_shelf_doctorsOfTheChurch')),
          matching: find.byKey(
            const ValueKey('book_spine_aquinas_compendium_of_theology'),
          ),
        ),
        findsOneWidget,
      );

      // Switch to Topics mode
      await _switchToTopicsTab(tester);

      expect(
        find.byKey(const ValueKey('library_shelf_catechisms')),
        findsNothing,
      );
      expect(find.text('EXPLORE BY THEME'), findsOneWidget);

      // Switch back to Bookshelves mode
      await tester.tap(find.text('Bookshelves'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('library_shelf_catechisms')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('book_spine_baltimore_catechism')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('book_spine_didache_lightfoot')),
        findsOneWidget,
      );
      expect(find.text('EXPLORE BY THEME'), findsNothing);
    });

    testWidgets('renders continue reading hero card and resumes reading', (
      tester,
    ) async {
      await testDb.addBookToDesk('didache_lightfoot');
      await testDb.saveBookReadingPosition(
        bookId: 'didache_lightfoot',
        sectionIndex: 2,
        sectionId: 'ch3',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/didache_lightfoot.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('library_reading_desk_shelf')),
        findsOneWidget,
      );
      expect(find.text('ON YOUR DESK'), findsOneWidget);
      final deskCover = find.byKey(
        const ValueKey('desk_book_cover_didache_lightfoot'),
      );
      expect(deskCover, findsOneWidget);

      await tester.ensureVisible(deskCover);
      await tester.pumpAndSettle();
      await tester.tap(deskCover);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('library_book_detail_sheet')),
        findsOneWidget,
      );
      expect(find.text('Resume Reading'), findsOneWidget);

      await tester.tap(find.byKey(const Key('book_sheet_read_button')));
      await tester.pumpAndSettle();

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('The Didache'), findsWidgets);
      expect(find.text('Section 3 of 16'), findsOneWidget);
    });

    testWidgets('renders era badges and volume counts on book cards', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'baltimore_catechism');
      expect(find.text('1885 AD'), findsOneWidget);
      expect(find.text('4 Volumes'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'first_clement_lightfoot');
      expect(find.text('c. 96 AD'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'council_of_trent');
      expect(find.text('1566 AD'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'augustine_city_of_god');
      expect(find.text('22 Volumes'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
    });

    testWidgets('tapping Browse All opens volume picker modal sheet', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/baltimore_2.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'baltimore_catechism');
      final browseBtn = find.byKey(const Key('book_sheet_browse_all_volumes'));
      await tester.ensureVisible(browseBtn);
      await tester.pumpAndSettle();
      await tester.tap(browseBtn);
      await tester.pumpAndSettle();

      // Modal sheet should display all volumes
      expect(find.text('Select from 4 volumes'), findsOneWidget);
      expect(find.text('No. 2 (Confirmation & Grammar)'), findsWidgets);

      // Tap volume 2 in modal
      await tester.tap(find.text('No. 2 (Confirmation & Grammar)').last);
      await tester.pumpAndSettle();

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('Baltimore Catechism'), findsWidgets);
    });

    testWidgets('global search groups results by book with match counts', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/didache_lightfoot.json',
        );
        await LibraryHelper.loadBookData(
          'assets/catechism/json/first_clement_lightfoot.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField).first;
      await tester.runAsync(() async {
        await tester.enterText(searchField, 'Baptism');
      });
      await _waitForSearchResults(tester);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('SEARCH RESULTS'), findsOneWidget);
      expect(find.textContaining('match'), findsWidgets);
    });

    testWidgets('favorites tab filters bookmarks by book', (tester) async {
      await testDb.saveLibraryBookmark(
        LibraryBookmarksCompanion.insert(
          documentId: 'didache_lightfoot',
          sectionIndex: 0,
          nodeId: 'ch1_0',
          textPreview: 'The Didache, Chapter 1\nThere are two ways...',
          createdAt: DateTime.now(),
        ),
      );
      await testDb.saveLibraryBookmark(
        LibraryBookmarksCompanion.insert(
          documentId: 'first_clement_lightfoot',
          sectionIndex: 0,
          nodeId: 'ch1_0',
          textPreview: 'First Clement, Chapter 1\nThe Church of God...',
          createdAt: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('library_saved_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();

      expect(find.text('All (2)'), findsOneWidget);
      expect(find.text('The Didache, Chapter 1'), findsOneWidget);
      expect(find.text('First Clement, Chapter 1'), findsOneWidget);

      // Filter to Didache
      await tester.tap(find.widgetWithText(FilterChip, 'The Didache (1)'));
      await tester.pumpAndSettle();

      expect(find.text('The Didache, Chapter 1'), findsOneWidget);
      expect(find.text('First Clement, Chapter 1'), findsNothing);

      // Return to All
      await tester.tap(find.widgetWithText(FilterChip, 'All (2)'));
      await tester.pumpAndSettle();

      expect(find.text('The Didache, Chapter 1'), findsOneWidget);
      expect(find.text('First Clement, Chapter 1'), findsOneWidget);
    });

    testWidgets('comments tab filters comments by book', (tester) async {
      await testDb.saveComment(
        UserCommentsCompanion.insert(
          documentId: 'didache_lightfoot',
          sectionIndex: 0,
          nodeId: 'ch1_0',
          commentText: 'Note on Didache',
          createdAt: DateTime.now(),
        ),
      );
      await testDb.saveComment(
        UserCommentsCompanion.insert(
          documentId: 'baltimore_catechism',
          sectionIndex: 0,
          nodeId: 'no1:lesson_01_1',
          commentText: 'Note on Baltimore',
          createdAt: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('library_saved_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Comments'));
      await tester.pumpAndSettle();

      expect(find.text('All (2)'), findsOneWidget);
      expect(find.text('Note on Didache'), findsOneWidget);
      expect(find.text('Note on Baltimore'), findsOneWidget);

      // Filter to Didache
      await tester.tap(find.widgetWithText(FilterChip, 'The Didache (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Note on Didache'), findsOneWidget);
      expect(find.text('Note on Baltimore'), findsNothing);
    });
  });

  group('LibraryReaderScreen Widget Tests', () {
    testWidgets('loads and renders book section and volume switching', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final baltimore = catalog.firstWhere(
        (b) => b.id == 'baltimore_catechism',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/baltimore_1.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(
          child: Scaffold(
            body: LibraryReaderScreen(
              bookItem: baltimore,
              initialVolumeKey: 'no1',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify reader toolbar and content loaded
      expect(find.text('Baltimore Catechism'), findsOneWidget);
      expect(find.byIcon(Icons.list), findsOneWidget);
      expect(find.byIcon(Icons.text_fields), findsOneWidget);
      expect(find.byIcon(Icons.search), findsOneWidget);

      // Open Table of Contents sheet
      await tester.tap(find.byIcon(Icons.list));
      await tester.pumpAndSettle();

      expect(find.text('Table of Contents'), findsOneWidget);
    });

    testWidgets(
      'long-press enters selection mode, saves favorite and adds comment',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final didache = catalog.firstWhere((b) => b.id == 'didache_lightfoot');

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/didache_lightfoot.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(body: LibraryReaderScreen(bookItem: didache)),
          ),
        );
        await tester.pumpAndSettle();

        // Long press first content item
        final firstItem = find.textContaining('There are two ways').first;
        await tester.longPress(firstItem);
        await tester.pumpAndSettle();

        // Selection action bar should appear
        expect(find.byType(ReaderSelectionActionBar), findsOneWidget);
        expect(find.byIcon(Icons.star), findsOneWidget);
        expect(find.byIcon(Icons.comment_outlined), findsOneWidget);

        // Tap Save Favorite
        await tester.tap(find.byIcon(Icons.star));
        await tester.pumpAndSettle();

        // Check database for bookmark
        final bookmarks = await testDb.getLibraryBookmarks(
          documentId: 'didache_lightfoot',
        );
        expect(bookmarks.length, 1);

        // Selection cleared after save
        expect(find.byType(ReaderSelectionActionBar), findsNothing);

        // Long press again to add comment
        await tester.longPress(firstItem);
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.comment_outlined));
        await tester.pumpAndSettle();

        // Add Comment dialog appears
        expect(find.text('Cancel'), findsOneWidget);
        expect(find.text('Save'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField).last,
          'My note on the two ways',
        );
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        final comments = await testDb.getComments(
          documentId: 'didache_lightfoot',
        );
        expect(comments.length, 1);
        expect(comments.first.commentText, 'My note on the two ways');

        // Verify comment badge is displayed
        expect(find.byIcon(Icons.comment_rounded), findsWidgets);
      },
    );

    testWidgets(
      'displays comment badge on series books with volume-prefixed nodeId',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final baltimore = catalog.firstWhere(
          (b) => b.id == 'baltimore_catechism',
        );

        await testDb.saveComment(
          UserCommentsCompanion.insert(
            documentId: 'baltimore_catechism',
            sectionIndex: 0,
            nodeId: 'no1:sec_1_0',
            commentText: 'Note on First Communion Q1',
            createdAt: DateTime.now(),
          ),
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/baltimore_1.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(
              body: LibraryReaderScreen(
                bookItem: baltimore,
                initialVolumeKey: 'no1',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify comment badge is visible on the Baltimore Catechism item
        expect(find.byIcon(Icons.comment_rounded), findsWidgets);
        expect(find.text('1'), findsWidgets);
      },
    );

    testGoldens('LibraryReaderScreen renders Baltimore No. 2', (tester) async {
      final catalog = LibraryHelper.getCatalog();
      final baltimore = catalog.firstWhere(
        (b) => b.id == 'baltimore_catechism',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/baltimore_2.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(
          body: LibraryReaderScreen(
            bookItem: baltimore,
            initialVolumeKey: 'no2',
          ),
        ),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'catechism_baltimore_2_reader_golden');
    });

    testGoldens(
      'LibraryReaderScreen renders Baltimore No. 3 with Cross-References',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final baltimore = catalog.firstWhere(
          (b) => b.id == 'baltimore_catechism',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/baltimore_3.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: baltimore,
              initialVolumeKey: 'no3',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'catechism_baltimore_3_reader_golden',
        );
      },
    );

    testGoldens(
      'LibraryReaderScreen renders Baltimore No. 4 with Explanations',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final baltimore = catalog.firstWhere(
          (b) => b.id == 'baltimore_catechism',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/baltimore_4.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: baltimore,
              initialVolumeKey: 'no4',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'catechism_baltimore_4_reader_golden',
        );
      },
    );

    testGoldens(
      'LibraryReaderScreen renders Catechism of the Council of Trent',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final trent = catalog.firstWhere((b) => b.id == 'council_of_trent');

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/council_of_trent.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(body: LibraryReaderScreen(bookItem: trent)),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(tester, 'catechism_trent_reader_golden');
      },
    );

    testGoldens('LibraryReaderScreen renders The Didache', (tester) async {
      final catalog = LibraryHelper.getCatalog();
      final didache = catalog.firstWhere((b) => b.id == 'didache_lightfoot');

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/didache_lightfoot.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(body: LibraryReaderScreen(bookItem: didache)),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'didache_reader_golden');
    });

    testGoldens('LibraryReaderScreen renders First Epistle of Clement', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final firstClement = catalog.firstWhere(
        (b) => b.id == 'first_clement_lightfoot',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/first_clement_lightfoot.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(body: LibraryReaderScreen(bookItem: firstClement)),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'first_clement_reader_golden');
    });

    testGoldens('LibraryReaderScreen renders Second Epistle of Clement', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final secondClement = catalog.firstWhere(
        (b) => b.id == 'second_clement_lightfoot',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/second_clement_lightfoot.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(body: LibraryReaderScreen(bookItem: secondClement)),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'second_clement_reader_golden');
    });

    testGoldens(
      'LibraryReaderScreen renders Epistles of St. Ignatius (Romans)',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final ignatius = catalog.firstWhere((b) => b.id == 'ignatius_epistles');

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/ignatius_romans_lightfoot.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: ignatius,
              initialVolumeKey: 'romans',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(tester, 'ignatius_romans_reader_golden');
      },
    );

    testGoldens(
      'LibraryReaderScreen renders Epistles of St. Ignatius (Ephesians)',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final ignatius = catalog.firstWhere((b) => b.id == 'ignatius_epistles');

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/ignatius_ephesians_lightfoot.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: ignatius,
              initialVolumeKey: 'ephesians',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(tester, 'ignatius_ephesians_reader_golden');
      },
    );

    testGoldens('LibraryReaderScreen renders First Apology of Justin Martyr', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final justin = catalog.firstWhere(
        (b) => b.id == 'justin_martyr_apologies',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/justin_first_apology_dods.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(
          body: LibraryReaderScreen(
            bookItem: justin,
            initialVolumeKey: 'first_apology',
          ),
        ),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'justin_first_apology_reader_golden');
    });

    testGoldens('LibraryReaderScreen renders Second Apology of Justin Martyr', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final justin = catalog.firstWhere(
        (b) => b.id == 'justin_martyr_apologies',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/justin_second_apology_dods.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(
          body: LibraryReaderScreen(
            bookItem: justin,
            initialVolumeKey: 'second_apology',
          ),
        ),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'justin_second_apology_reader_golden');
    });

    testGoldens('LibraryReaderScreen renders Against Heresies (Book III)', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final irenaeus = catalog.firstWhere(
        (b) => b.id == 'irenaeus_against_heresies',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/irenaeus_against_heresies_book3.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(
          body: LibraryReaderScreen(
            bookItem: irenaeus,
            initialVolumeKey: 'book3',
          ),
        ),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'irenaeus_book3_reader_golden');
    });

    testGoldens('LibraryReaderScreen renders On the Incarnation of the Word', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final athanasius = catalog.firstWhere(
        (b) => b.id == 'athanasius_on_the_incarnation',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/athanasius_on_the_incarnation.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(body: LibraryReaderScreen(bookItem: athanasius)),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'athanasius_incarnation_reader_golden');
    });

    testGoldens('LibraryReaderScreen renders The Confessions (Book VIII)', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final confessions = catalog.firstWhere(
        (b) => b.id == 'augustine_confessions',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/augustine_confessions_book8.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(
          body: LibraryReaderScreen(
            bookItem: confessions,
            initialVolumeKey: 'book8',
          ),
        ),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'augustine_confessions_book8_golden');
    });

    testGoldens('LibraryReaderScreen renders The City of God (Book XIX)', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final cityOfGod = catalog.firstWhere(
        (b) => b.id == 'augustine_city_of_god',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/augustine_city_of_god_book19.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(
          body: LibraryReaderScreen(
            bookItem: cityOfGod,
            initialVolumeKey: 'book19',
          ),
        ),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'augustine_city_of_god_book19_golden');
    });

    testGoldens(
      'LibraryReaderScreen renders Cyril Catechetical Lectures (Vol. IV)',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final cyril = catalog.firstWhere(
          (b) => b.id == 'cyril_catechetical_lectures',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/cyril_catechetical_lectures_vol4.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: cyril,
              initialVolumeKey: 'vol4',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(tester, 'cyril_lectures_vol4_golden');
      },
    );

    testGoldens(
      'LibraryReaderScreen renders St. Gregory The Five Theological Orations',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final gregory = catalog.firstWhere(
          (b) => b.id == 'gregory_theological_orations',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/gregory_theological_orations_oration1.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: gregory,
              initialVolumeKey: 'oration1',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'gregory_theological_orations_oration1_golden',
        );
      },
    );

    testGoldens('LibraryReaderScreen renders St. Ambrose On the Mysteries', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final ambrose = catalog.firstWhere(
        (b) => b.id == 'ambrose_mysteries_and_sacraments',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/ambrose_on_the_mysteries.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(
          body: LibraryReaderScreen(
            bookItem: ambrose,
            initialVolumeKey: 'on_the_mysteries',
          ),
        ),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'ambrose_mysteries_reader_golden');
    });

    testGoldens('LibraryReaderScreen renders St. Basil On the Holy Spirit', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final basil = catalog.firstWhere(
        (b) => b.id == 'basil_on_the_holy_spirit',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/basil_on_the_holy_spirit.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(body: LibraryReaderScreen(bookItem: basil)),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'basil_holy_spirit_reader_golden');
    });

    testGoldens(
      'LibraryReaderScreen renders St. Vincent of Lérins The Commonitory',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final vincent = catalog.firstWhere(
          (b) => b.id == 'vincent_commonitory',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/vincent_commonitory.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(body: LibraryReaderScreen(bookItem: vincent)),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(tester, 'vincent_commonitory_reader_golden');
      },
    );

    testGoldens(
      'LibraryReaderScreen renders St. Athanasius Life of St. Anthony',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final anthony = catalog.firstWhere(
          (b) => b.id == 'athanasius_life_of_anthony',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/athanasius_life_of_anthony.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(body: LibraryReaderScreen(bookItem: anthony)),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'athanasius_life_of_anthony_reader_golden',
        );
      },
    );

    testGoldens(
      'LibraryReaderScreen renders St. John Chrysostom On the Priesthood (Book I)',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final chrysostom = catalog.firstWhere(
          (b) => b.id == 'chrysostom_on_the_priesthood',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/chrysostom_on_the_priesthood_book1.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: chrysostom,
              initialVolumeKey: 'book1',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'chrysostom_priesthood_reader_golden',
        );
      },
    );

    testWidgets(
      'LibraryReaderScreen renders Chrysostom On the Priesthood (Book III)',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final chrysostom = catalog.firstWhere(
          (b) => b.id == 'chrysostom_on_the_priesthood',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/chrysostom_on_the_priesthood_book3.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(
              body: LibraryReaderScreen(
                bookItem: chrysostom,
                initialVolumeKey: 'book3',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('On the Priesthood'), findsWidgets);
        expect(find.text('Section 1 of 17'), findsOneWidget);
      },
    );

    testWidgets(
      'LibraryReaderScreen renders Chrysostom On the Priesthood (Book VI)',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final chrysostom = catalog.firstWhere(
          (b) => b.id == 'chrysostom_on_the_priesthood',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/chrysostom_on_the_priesthood_book6.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(
              body: LibraryReaderScreen(
                bookItem: chrysostom,
                initialVolumeKey: 'book6',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('On the Priesthood'), findsWidgets);
        expect(find.text('Section 1 of 13'), findsOneWidget);
      },
    );

    testWidgets('tapping Chrysostom volume chip opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/chrysostom_on_the_priesthood_book1.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'chrysostom_on_the_priesthood');
      await _tapInlineVolumeChip(tester, 'Book I');

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('On the Priesthood'), findsWidgets);
      expect(find.text('Section 1 of 8'), findsOneWidget);
    });

    testGoldens(
      'LibraryReaderScreen renders Aquinas Compendium of Theology (Part I)',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final compendium = catalog.firstWhere(
          (b) => b.id == 'aquinas_compendium_of_theology',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/aquinas_compendium_of_theology_part1.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: compendium,
              initialVolumeKey: 'part1',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'aquinas_compendium_part1_reader_golden',
        );
      },
    );

    testGoldens(
      'LibraryReaderScreen renders Aquinas Catechetical Instructions (The Apostles\' Creed)',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final catechetical = catalog.firstWhere(
          (b) => b.id == 'aquinas_catechetical_instructions',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/aquinas_catechetical_creed.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: catechetical,
              initialVolumeKey: 'creed',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'aquinas_catechetical_creed_reader_golden',
        );
      },
    );

    testGoldens('LibraryReaderScreen renders True Devotion to Mary', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final montfort = catalog.firstWhere(
        (b) => b.id == 'montfort_true_devotion',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/montfort_true_devotion.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(body: LibraryReaderScreen(bookItem: montfort)),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'montfort_true_devotion_reader_golden');
    });

    testGoldens('LibraryReaderScreen renders The Rule of St. Benedict', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final benedict = catalog.firstWhere((b) => b.id == 'benedict_rule');

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/benedict_rule.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(body: LibraryReaderScreen(bookItem: benedict)),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'benedict_rule_reader_golden');
    });

    testGoldens('LibraryReaderScreen renders St. Teresa The Interior Castle', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final teresa = catalog.firstWhere(
        (b) => b.id == 'teresa_interior_castle',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/teresa_interior_castle.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(body: LibraryReaderScreen(bookItem: teresa)),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'teresa_interior_castle_golden');
    });

    testGoldens('LibraryReaderScreen renders The Imitation of Christ', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final kempis = catalog.firstWhere(
        (b) => b.id == 'kempis_imitation_of_christ',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/kempis_imitation_of_christ.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(body: LibraryReaderScreen(bookItem: kempis)),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'kempis_imitation_reader_golden');
    });

    testGoldens(
      'LibraryReaderScreen renders St. Bonaventure The Mind\'s Road to God correctly',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final bonaventure = catalog.firstWhere(
          (b) => b.id == 'bonaventure_minds_road_to_god',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/bonaventure_minds_road_to_god.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(body: LibraryReaderScreen(bookItem: bonaventure)),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'bonaventure_minds_road_to_god_golden',
        );
      },
    );

    testWidgets('renders interactive Scripture citation chip', (tester) async {
      final catalog = LibraryHelper.getCatalog();
      final baltimore = catalog.firstWhere(
        (b) => b.id == 'baltimore_catechism',
      );

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/baltimore_4.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(
          child: Scaffold(
            body: LibraryReaderScreen(
              bookItem: baltimore,
              initialVolumeKey: 'no4',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
    });

    testWidgets(
      'LibraryReaderScreen restores saved reading position and updates on navigation',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final confessions = catalog.firstWhere(
          (b) => b.id == 'augustine_confessions',
        );

        await testDb.saveBookReadingPosition(
          bookId: 'augustine_confessions',
          volumeKey: 'book8',
          sectionIndex: 2,
          sectionId: 'sec_augustine_confessions_b8_3',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/augustine_confessions_book8.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(body: LibraryReaderScreen(bookItem: confessions)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        // Verify Section 3 of 12 (index 2) is displayed
        expect(find.text('Section 3 of 12'), findsOneWidget);

        // Tap Next Section
        final nextBtn = find.byTooltip('Next Section');
        expect(nextBtn, findsOneWidget);
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();

        final updatedPos = await testDb.getBookReadingPosition(
          'augustine_confessions',
        );
        expect(updatedPos, isNotNull);
        expect(updatedPos!.sectionIndex, equals(3));
      },
    );

    testWidgets(
      'LibraryTab resumes from saved reading position when opening book',
      (tester) async {
        await testDb.saveBookReadingPosition(
          bookId: 'didache_lightfoot',
          sectionIndex: 1,
          sectionId: 'sec_didache_lightfoot_2',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/didache_lightfoot.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'didache_lightfoot');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('Section 2 of 16'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping Read Book on Dialogue with Trypho opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/justin_dialogue_trypho_dods.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'justin_dialogue_trypho');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('Dialogue with Trypho'), findsWidgets);
      },
    );

    testWidgets(
      'tapping Read Book on Ascent of Mount Carmel opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/john_cross_ascent_mount_carmel.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'john_cross_ascent_mount_carmel');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('Ascent of Mount Carmel'), findsWidgets);
      },
    );

    testWidgets(
      'tapping Read Book on Dark Night of the Soul opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/john_cross_dark_night_soul.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'john_cross_dark_night_soul');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('Dark Night of the Soul'), findsWidgets);
      },
    );

    testGoldens(
      'LibraryReaderScreen renders St. Justin Martyr Dialogue with Trypho',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final trypho = catalog.firstWhere(
          (b) => b.id == 'justin_dialogue_trypho',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/justin_dialogue_trypho_dods.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(body: LibraryReaderScreen(bookItem: trypho)),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'justin_dialogue_trypho_reader_golden',
        );
      },
    );

    testGoldens(
      'LibraryReaderScreen renders St. John of the Cross Ascent of Mount Carmel',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final ascent = catalog.firstWhere(
          (b) => b.id == 'john_cross_ascent_mount_carmel',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/john_cross_ascent_mount_carmel.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(body: LibraryReaderScreen(bookItem: ascent)),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'john_cross_ascent_mount_carmel_reader_golden',
        );
      },
    );

    testGoldens(
      'LibraryReaderScreen renders St. John of the Cross Dark Night of the Soul',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final darkNight = catalog.firstWhere(
          (b) => b.id == 'john_cross_dark_night_soul',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/john_cross_dark_night_soul.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(body: LibraryReaderScreen(bookItem: darkNight)),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'john_cross_dark_night_soul_reader_golden',
        );
      },
    );

    testGoldens('LibraryReaderScreen renders Proslogion', (tester) async {
      final catalog = LibraryHelper.getCatalog();
      final proslogion = catalog.firstWhere((b) => b.id == 'anselm_proslogion');

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/anselm_proslogion.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(body: LibraryReaderScreen(bookItem: proslogion)),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(tester, 'anselm_proslogion_reader_golden');
    });

    testGoldens('LibraryReaderScreen renders Cur Deus Homo (Book I)', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final curDeus = catalog.firstWhere((b) => b.id == 'anselm_cur_deus_homo');

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/anselm_cur_deus_homo_book1.json',
        );
      });

      await tester.pumpWidgetBuilder(
        Scaffold(
          body: LibraryReaderScreen(
            bookItem: curDeus,
            initialVolumeKey: 'book1',
          ),
        ),
        wrapper: materialAppWrapper(),
        surfaceSize: const Size(480, 800),
      );
      await tester.pumpAndSettle();

      await screenMatchesGolden(
        tester,
        'anselm_cur_deus_homo_book1_reader_golden',
      );
    });

    testWidgets('LibraryReaderScreen renders Cur Deus Homo (Book II)', (
      tester,
    ) async {
      final catalog = LibraryHelper.getCatalog();
      final curDeus = catalog.firstWhere((b) => b.id == 'anselm_cur_deus_homo');

      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/anselm_cur_deus_homo_book2.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(
          child: Scaffold(
            body: LibraryReaderScreen(
              bookItem: curDeus,
              initialVolumeKey: 'book2',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(find.text('Cur Deus Homo'), findsWidgets);
      expect(find.text('Section 1 of 22'), findsOneWidget);
    });

    testWidgets(
      'tapping Read Book on The Interior Castle opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/teresa_interior_castle.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'teresa_interior_castle');
        await tester.tap(find.byKey(const Key('book_sheet_read_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('The Interior Castle'), findsWidgets);
      },
    );

    testWidgets(
      'LibraryReaderScreen renders St. Vincent of Lérins The Commonitory',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final vincent = catalog.firstWhere(
          (b) => b.id == 'vincent_commonitory',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/vincent_commonitory.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(body: LibraryReaderScreen(bookItem: vincent)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('The Commonitory'), findsWidgets);
        expect(find.text('Section 1 of 33'), findsOneWidget);
      },
    );

    testWidgets(
      'LibraryReaderScreen renders St. Athanasius Life of St. Anthony',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final anthony = catalog.firstWhere(
          (b) => b.id == 'athanasius_life_of_anthony',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/athanasius_life_of_anthony.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(body: LibraryReaderScreen(bookItem: anthony)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('Life of St. Anthony'), findsWidgets);
        expect(find.text('Section 1 of 94'), findsOneWidget);
      },
    );

    testGoldens(
      'LibraryReaderScreen renders Pope St. Leo the Great Tome and Sermons Vol. 1',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final leo = catalog.firstWhere(
          (b) => b.id == 'leo_great_tome_and_sermons',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/leo_tome_and_letters.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: leo,
              initialVolumeKey: 'tome_and_letters',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'leo_great_tome_and_letters_reader_golden',
        );
      },
    );

    testWidgets(
      'LibraryReaderScreen renders Pope St. Leo the Great Tome and Sermons Vol. 2',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final leo = catalog.firstWhere(
          (b) => b.id == 'leo_great_tome_and_sermons',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/leo_selected_sermons.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(
              body: LibraryReaderScreen(
                bookItem: leo,
                initialVolumeKey: 'selected_sermons',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('The Tome & Selected Works'), findsWidgets);
        expect(find.text('Section 1 of 12'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping St. Leo the Great volume chip opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/leo_tome_and_letters.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'leo_great_tome_and_sermons');
        await _tapInlineVolumeChip(tester, 'Vol. I (Tome & Letters)');

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('The Tome & Selected Works'), findsWidgets);
      },
    );

    testGoldens(
      'LibraryReaderScreen renders St. Teresa The Way of Perfection (Vol. I)',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final teresa = catalog.firstWhere(
          (b) => b.id == 'teresa_way_of_perfection',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/teresa_way_perfection_part1.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: teresa,
              initialVolumeKey: 'part1',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'teresa_way_perfection_part1_reader_golden',
        );
      },
    );

    testWidgets(
      'LibraryReaderScreen renders St. Teresa The Way of Perfection (Vol. II)',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final teresa = catalog.firstWhere(
          (b) => b.id == 'teresa_way_of_perfection',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/teresa_way_perfection_part2.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(
              body: LibraryReaderScreen(
                bookItem: teresa,
                initialVolumeKey: 'part2',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('The Way of Perfection'), findsWidgets);
        expect(find.text('Section 1 of 24'), findsOneWidget);
      },
    );

    testGoldens(
      'LibraryReaderScreen renders St. Cyprian of Carthage On the Unity of the Church & Treatises',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final cyprian = catalog.firstWhere(
          (b) => b.id == 'cyprian_unity_of_church',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/cyprian_unity_and_lapsed.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: cyprian,
              initialVolumeKey: 'unity_and_lapsed',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'cyprian_unity_and_lapsed_reader_golden',
        );
      },
    );

    testWidgets('tapping Damascene volume chip opens LibraryReaderScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await LibraryHelper.loadBookData(
          'assets/catechism/json/damascene_orthodox_faith_book1.json',
        );
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();

      await _openBookDetailSheet(tester, 'john_damascene_orthodox_faith');
      await _tapInlineVolumeChip(tester, 'Book I');

      expect(find.byType(LibraryReaderScreen), findsOneWidget);
      expect(
        find.text('An Exact Exposition of the Orthodox Faith'),
        findsWidgets,
      );
    });

    testGoldens(
      'LibraryReaderScreen renders St. John Damascene An Exact Exposition of the Orthodox Faith',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final damascene = catalog.firstWhere(
          (b) => b.id == 'john_damascene_orthodox_faith',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/damascene_orthodox_faith_book1.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: damascene,
              initialVolumeKey: 'book1',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'damascene_orthodox_faith_book1_reader_golden',
        );
      },
    );

    testWidgets(
      'tapping Gregory Pastoral Rule volume chip opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/gregory_pastoral_rule_book1.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'gregory_pastoral_rule');
        await _tapInlineVolumeChip(tester, 'Book I');

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('Pastoral Rule'), findsWidgets);
      },
    );

    testGoldens(
      'LibraryReaderScreen renders Pope St. Gregory the Great Pastoral Rule',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final gregory = catalog.firstWhere(
          (b) => b.id == 'gregory_pastoral_rule',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/gregory_pastoral_rule_book1.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: gregory,
              initialVolumeKey: 'book1',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'gregory_pastoral_rule_book1_reader_golden',
        );
      },
    );

    testWidgets(
      'tapping St. Francis de Sales Treatise on the Love of God volume chip opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/sales_love_of_god_vol1.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'francis_de_sales_love_of_god');
        await _tapInlineVolumeChip(tester, 'Vol. I');

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.text('Treatise on the Love of God'), findsWidgets);
      },
    );

    testGoldens(
      'LibraryReaderScreen renders St. Francis de Sales Treatise on the Love of God',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final loveOfGod = catalog.firstWhere(
          (b) => b.id == 'francis_de_sales_love_of_god',
        );

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/sales_love_of_god_vol1.json',
          );
        });

        await tester.pumpWidgetBuilder(
          Scaffold(
            body: LibraryReaderScreen(
              bookItem: loveOfGod,
              initialVolumeKey: 'vol1',
            ),
          ),
          wrapper: materialAppWrapper(),
          surfaceSize: const Size(480, 800),
        );
        await tester.pumpAndSettle();

        await screenMatchesGolden(
          tester,
          'sales_love_of_god_vol1_reader_golden',
        );
      },
    );

    testWidgets(
      'tapping author of book with authorSaintId opens SaintDetailsSheet',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'first_clement_lightfoot');
        final authorFinder = find.byKey(const Key('book_sheet_author_saint'));
        await tester.ensureVisible(authorFinder);
        await tester.pumpAndSettle();
        await tester.tap(authorFinder);
        await tester.pumpAndSettle();

        expect(find.byType(SaintDetailsSheet), findsOneWidget);
        expect(find.text('St. Clement of Rome'), findsWidgets);
      },
    );

    testWidgets(
      'tapping Doctor of Church author opens SaintDetailsSheet with Doctor badge',
      (tester) async {
        await tester.runAsync(() async {
          await SaintDatabase.loadSaints();
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await _openBookDetailSheet(tester, 'aquinas_compendium_of_theology');
        final authorFinder = find.byKey(const Key('book_sheet_author_saint'));
        await tester.ensureVisible(authorFinder);
        await tester.pumpAndSettle();
        await tester.tap(authorFinder);
        await tester.pumpAndSettle();

        expect(find.byType(SaintDetailsSheet), findsOneWidget);
        expect(find.text('St. Thomas Aquinas'), findsWidgets);
        expect(find.text('Doctor'), findsOneWidget);
      },
    );

    testWidgets(
      'renders today\'s thematic reflection card with quote, author, and actions',
      (tester) async {
        await tester.runAsync(() async {
          await ThematicHelper.loadAllPassages();
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();
        await _switchToTopicsTab(tester);

        expect(find.text("TODAY'S SPARK"), findsOneWidget);
        expect(find.byTooltip('More from this theme'), findsOneWidget);
        expect(find.byTooltip('Read in context'), findsOneWidget);
        expect(find.byTooltip('Bookmark reflection'), findsOneWidget);
        expect(find.byTooltip('Shuffle reflection'), findsNothing);
      },
    );

    testWidgets(
      'renders explore by theme shelf with category pillars and quick chips',
      (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();
        await _switchToTopicsTab(tester);

        expect(find.text('EXPLORE BY THEME'), findsOneWidget);
        expect(find.text('The Seven Sacraments'), findsOneWidget);
        expect(find.text('God & Sacred Dogma'), findsOneWidget);
        expect(find.text('🕊️ Eucharist'), findsOneWidget);
        expect(find.text('🕯️ Mental Prayer'), findsOneWidget);
        expect(find.text('⚔️ Spiritual Warfare'), findsOneWidget);
      },
    );

    testWidgets('tapping quick topic chip opens ThematicQuoteBrowserScreen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await ThematicHelper.loadAllPassages();
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();
      await _switchToTopicsTab(tester);

      final chip = find.widgetWithText(ActionChip, '🕊️ Eucharist');
      await tester.scrollUntilVisible(
        chip,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(chip);
      await tester.pumpAndSettle();

      expect(find.byType(ThematicQuoteBrowserScreen), findsOneWidget);
      expect(find.text('The Most Holy Eucharist & The Mass'), findsWidgets);
    });

    testWidgets(
      'tapping More on daily quote card opens ThematicQuoteBrowserScreen',
      (tester) async {
        await tester.runAsync(() async {
          await ThematicHelper.loadAllPassages();
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();
        await _switchToTopicsTab(tester);

        final moreBtn = find.byTooltip('More from this theme');
        await tester.scrollUntilVisible(
          moreBtn,
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(moreBtn);
        await tester.pumpAndSettle();

        expect(find.byType(ThematicQuoteBrowserScreen), findsOneWidget);
      },
    );

    testWidgets(
      'tapping Read in context on daily quote card opens LibraryReaderScreen',
      (tester) async {
        await tester.runAsync(() async {
          await ThematicHelper.loadAllPassages();
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();
        await _switchToTopicsTab(tester);

        final readBtn = find.byTooltip('Read in context');
        await tester.scrollUntilVisible(
          readBtn,
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(readBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
      },
    );

    testWidgets('tapping bookmark on daily quote toggles favorite status', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await ThematicHelper.loadAllPassages();
      });

      await tester.pumpWidget(
        buildTestableWidget(child: const Scaffold(body: LibraryTab())),
      );
      await tester.pumpAndSettle();
      await _switchToTopicsTab(tester);

      final bookmarkBtn = find.byTooltip('Bookmark reflection');
      expect(bookmarkBtn, findsOneWidget);
      await tester.tap(bookmarkBtn);
      await tester.pumpAndSettle();

      expect(find.text('Saved to bookmarks ❤️'), findsOneWidget);
      expect(find.byTooltip('Remove bookmark'), findsOneWidget);
    });

    testWidgets('Today\'s spark uses date seeding for passage selection', (
      tester,
    ) async {
      late final List<ThematicPassage> passages;
      await tester.runAsync(() async {
        passages = await ThematicHelper.loadAllPassages();
      });

      final dateA = DateTime(2026, 9, 15);
      final seedA = dateA.year * 10000 + dateA.month * 100 + dateA.day;
      final expectedPassageA = passages[Random(seedA).nextInt(passages.length)];

      ThematicHelper.mockRandom = null;
      LibraryTab.mockNow = dateA;
      addTearDown(() {
        ThematicHelper.mockRandom = null;
        LibraryTab.mockNow = null;
      });

      await tester.pumpWidget(
        buildTestableWidget(
          child: const Scaffold(body: LibraryTab(key: ValueKey('day-a'))),
        ),
      );
      await tester.pumpAndSettle();
      await _switchToTopicsTab(tester);

      expect(find.text("TODAY'S SPARK"), findsOneWidget);
      final expectedQuoteA = expectedPassageA.keyExcerpt.isNotEmpty
          ? expectedPassageA.keyExcerpt
          : expectedPassageA.fullText;
      expect(find.text(expectedQuoteA), findsOneWidget);
      expect(find.text('— ${expectedPassageA.author}'), findsOneWidget);

      final dateB = DateTime(2026, 9, 16);
      final seedB = dateB.year * 10000 + dateB.month * 100 + dateB.day;
      final expectedPassageB = passages[Random(seedB).nextInt(passages.length)];
      final expectedQuoteB = expectedPassageB.keyExcerpt.isNotEmpty
          ? expectedPassageB.keyExcerpt
          : expectedPassageB.fullText;
      expect(expectedQuoteA, isNot(expectedQuoteB));

      LibraryTab.mockNow = dateB;
      await tester.pumpWidget(
        buildTestableWidget(
          child: const Scaffold(body: LibraryTab(key: ValueKey('day-b'))),
        ),
      );
      await tester.pumpAndSettle();
      await _switchToTopicsTab(tester);

      expect(find.text(expectedQuoteB), findsOneWidget);
      expect(find.text('— ${expectedPassageB.author}'), findsOneWidget);
    });

    testWidgets(
      'LibraryReaderScreen closes in-book search on back navigation without popping reader',
      (tester) async {
        final catalog = LibraryHelper.getCatalog();
        final didache = catalog.firstWhere((b) => b.id == 'didache_lightfoot');

        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/didache_lightfoot.json',
          );
        });

        await tester.pumpWidget(
          buildTestableWidget(child: LibraryReaderScreen(bookItem: didache)),
        );
        await tester.pumpAndSettle();

        // Enter in-book search
        await tester.tap(find.byTooltip('Search in Book'));
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsOneWidget);

        // Trigger system back pop
        final NavigatorState navigator = tester.state(find.byType(Navigator));
        await navigator.maybePop();
        await tester.pumpAndSettle();

        // Search should close, but LibraryReaderScreen remains mounted
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(LibraryReaderScreen), findsOneWidget);
      },
    );

    testWidgets(
      'LibrarySavedSheet switches between non-empty Favorites and Comments tabs without ScrollController conflict',
      (tester) async {
        await testDb.saveLibraryBookmark(
          LibraryBookmarksCompanion.insert(
            documentId: 'didache_lightfoot',
            sectionIndex: 0,
            nodeId: 'ch1_0',
            textPreview:
                'The Didache, Chapter 1\nThere are two ways, one of life and one of death...',
            createdAt: DateTime.now(),
          ),
        );
        await testDb.saveComment(
          UserCommentsCompanion.insert(
            documentId: 'didache_lightfoot',
            sectionIndex: 0,
            nodeId: 'ch1_0',
            commentText: 'Note on the two ways',
            textPreview: const Value(
              'There are two ways, one of life and one of death',
            ),
            createdAt: DateTime.now(),
          ),
        );

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('library_saved_button')));
        await tester.pumpAndSettle();

        expect(find.text('The Didache, Chapter 1'), findsOneWidget);

        // Switch to Comments tab while Favorites is also non-empty
        await tester.tap(find.text('Comments'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Note on the two ways'), findsOneWidget);

        // Switch back to Favorites tab
        await tester.tap(find.text('Favorites'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('The Didache, Chapter 1'), findsOneWidget);
      },
    );

    testWidgets(
      'bookmarking featured quote on multi-volume book saves canonical bookId and resolved sectionIndex',
      (tester) async {
        await tester.runAsync(() async {
          await LibraryHelper.loadBookData(
            'assets/catechism/json/baltimore_1.json',
          );
        });

        ThematicHelper.mockPassages = [
          ThematicPassage(
            bookId: 'baltimore_1',
            bookTitle: 'Baltimore Catechism No. 1',
            author: 'Third Plenary Council of Baltimore',
            sectionId: 'sec_3',
            sectionTitle: 'Lesson 2',
            itemIndex: 1,
            questionNumber: 14,
            primaryTheme: 'theology.trinity',
            secondaryThemes: const [],
            keyExcerpt: 'God is a spirit infinitely perfect.',
            oneSentenceSummary: 'Nature of God.',
            fullText: 'God is a spirit infinitely perfect.',
          ),
        ];
        addTearDown(() {
          ThematicHelper.mockPassages = null;
        });

        await tester.pumpWidget(
          buildTestableWidget(child: const Scaffold(body: LibraryTab())),
        );
        await tester.pumpAndSettle();
        await _switchToTopicsTab(tester);

        final bookmarkBtn = find.byTooltip('Bookmark reflection');
        expect(bookmarkBtn, findsOneWidget);
        await tester.tap(bookmarkBtn);
        await tester.pumpAndSettle();

        final saved = await testDb.getLibraryBookmarks();
        expect(saved.length, equals(1));
        expect(saved.first.documentId, equals('baltimore_catechism'));
        expect(saved.first.sectionIndex, equals(2));
      },
    );
  });
}
