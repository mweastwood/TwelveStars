import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart' hide materialAppWrapper;
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_translation_info.dart';
import 'package:twelve_stars/logic/catalog/library_catalog.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/reader/library_models.dart';
import 'package:twelve_stars/screens/settings_screen.dart';
import 'package:twelve_stars/screens/text_sources_screen.dart';
import 'package:twelve_stars/widgets/library/library_book_detail_sheet.dart';

import '../test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TextSourcesScreen', () {
    testWidgets(
      'displays dynamic provenance counts, editorial note, and respects trademark policy',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: TextSourcesScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Text Sources & Translations'), findsOneWidget);
        expect(
          find.byKey(const Key('text_sources_editorial_note')),
          findsOneWidget,
        );

        final bibleCount = BibleTranslationInfo.allTranslations.length;
        final books = LibraryCatalog.getCatalog();
        final pdCount = books.where((b) => !b.isWeb).length;
        final webCount = books.where((b) => b.isWeb).length;

        expect(find.text('$bibleCount Bible Editions'), findsOneWidget);
        expect(find.text('$pdCount Public Domain Works'), findsOneWidget);
        expect(find.text('$webCount Official Web Archives'), findsOneWidget);

        // Editorial note explains footnote omission & avoids Project Gutenberg trademark.
        expect(
          find.textContaining('Inline scholarly footnote markers are omitted'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Project Gutenberg', findRichText: true),
          findsNothing,
        );

        // First Bible translation is visible right below the header.
        expect(find.byKey(const Key('text_source_bible_DRC')), findsOneWidget);
      },
    );

    testWidgets(
      'filter chips switch between Holy Scripture, Public Domain, Official Web, and All',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: TextSourcesScreen()));
        await tester.pumpAndSettle();

        // Filter to Holy Scripture only
        await tester.tap(find.byKey(const Key('text_sources_filter_bible')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Holy Scripture', findRichText: true),
          findsOneWidget,
        );
        expect(
          find.textContaining('Catholic Library', findRichText: true),
          findsNothing,
        );
        expect(find.byKey(const Key('text_source_bible_DRC')), findsOneWidget);

        // Filter to Official Web Archives only
        await tester.tap(find.byKey(const Key('text_sources_filter_web')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Holy Scripture', findRichText: true),
          findsNothing,
        );
        expect(
          find.textContaining('Catholic Library', findRichText: true),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('text_source_book_ccc_usccb')),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('text_source_book_dead_sea_scrolls')),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.byKey(const Key('text_source_book_dead_sea_scrolls')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('text_source_book_josephus_antiquities')),
          findsNothing,
        );

        // Filter to Public Domain Library only
        await tester.drag(
          find.byKey(const Key('text_sources_list')),
          const Offset(0, 600),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('text_sources_filter_pd')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Holy Scripture', findRichText: true),
          findsNothing,
        );
        expect(
          find.byKey(const Key('text_source_book_ccc_usccb')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('text_source_book_baltimore_catechism')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'search filters by translator/title and reset button recovers from empty state',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: TextSourcesScreen()));
        await tester.pumpAndSettle();

        // Search by cross-field multi-word query ("Josephus 1737")
        await tester.enterText(
          find.byKey(const Key('text_sources_search_field')),
          'Josephus 1737',
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('text_source_book_josephus_antiquities')),
          findsOneWidget,
        );
        expect(find.text('Trans. William Whiston (1737)'), findsOneWidget);
        expect(find.byKey(const Key('text_source_bible_DRC')), findsNothing);
        // Dynamic ChoiceChip counts update to reflect active search
        expect(find.text('All (1)'), findsOneWidget);
        expect(find.text('Bible (0)'), findsOneWidget);
        expect(find.text('Public Domain (1)'), findsOneWidget);
        expect(find.text('Official Web (0)'), findsOneWidget);

        // Search inside multi-volume collections ("Lumen Gentium" -> Vatican II)
        await tester.enterText(
          find.byKey(const Key('text_sources_search_field')),
          'Lumen Gentium',
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('text_source_book_vatican_ii_documents')),
          findsOneWidget,
        );

        // Search inside Classic Encyclicals ("Rerum Novarum")
        await tester.enterText(
          find.byKey(const Key('text_sources_search_field')),
          'Rerum Novarum',
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('text_source_book_classic_papal_encyclicals')),
          findsOneWidget,
        );

        // Clear search via suffix clear icon button
        await tester.tap(find.byKey(const Key('text_sources_search_clear')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('text_source_bible_DRC')), findsOneWidget);

        // Whitespace-only query behaves like an empty query
        await tester.enterText(
          find.byKey(const Key('text_sources_search_field')),
          '   ',
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('text_source_bible_DRC')), findsOneWidget);

        // Search unmatched query -> empty state + reset button
        await tester.enterText(
          find.byKey(const Key('text_sources_search_field')),
          'zzzz_nonexistent_source',
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('text_sources_empty_state')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('text_sources_reset_filters')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('text_sources_empty_state')), findsNothing);
        expect(find.byKey(const Key('text_source_bible_DRC')), findsOneWidget);
      },
    );

    testWidgets(
      'ChoiceChip toggles back to All when re-tapped and renders overflow-free at 320x640, 2.0x textScale, and RTL',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 640),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: const TextSourcesScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Scroll past editorial card to exercise _SectionHeader & _BibleSourceCard at 320px/2.0x
        await tester.scrollUntilVisible(
          find.byKey(const Key('text_source_bible_DRC')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Scroll back to filter chips, tap Bible, then re-tap Bible to toggle back to All
        await tester.scrollUntilVisible(
          find.byKey(const Key('text_sources_filter_bible')),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('text_sources_filter_bible')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Catholic Library'), findsNothing);

        await tester.tap(find.byKey(const Key('text_sources_filter_bible')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final allChip = tester.widget<ChoiceChip>(
          find.byKey(const Key('text_sources_filter_all')),
        );
        expect(allChip.selected, isTrue);
      },
    );

    testWidgets(
      'SettingsScreen navigates to TextSourcesScreen from About section without duplicate pushes on rapid double-tap',
      (tester) async {
        PrayerDatabase.mockSettings = UserSettings();
        addTearDown(() => PrayerDatabase.mockSettings = null);

        await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
        await tester.pumpAndSettle();

        final tile = find.byKey(const Key('settings_text_sources_tile'));
        await tester.scrollUntilVisible(
          tile,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(tile, findsOneWidget);
        expect(find.text('Text Sources & Translations'), findsOneWidget);

        // Rapid double-tap should push only a single TextSourcesScreen route.
        await tester.tap(tile);
        await tester.tap(tile, warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(find.byType(TextSourcesScreen), findsOneWidget);
        Navigator.of(tester.element(find.byType(TextSourcesScreen))).pop();
        await tester.pumpAndSettle();
        expect(find.byType(TextSourcesScreen), findsNothing);
        expect(find.byType(SettingsScreen), findsOneWidget);
      },
    );
  });

  group('LibraryBookDetailSheet edition colophon', () {
    testWidgets(
      'renders Edition & Source colophon for offline public-domain and official web works',
      (tester) async {
        final josephus = LibraryCatalog.findBookById('josephus_antiquities')!;
        final dss = LibraryCatalog.findBookById('dead_sea_scrolls')!;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Column(
                  children: [
                    ElevatedButton(
                      key: const Key('open_josephus'),
                      onPressed: () => LibraryBookDetailSheet.show(
                        ctx,
                        bookItem: josephus,
                        isOnDesk: false,
                        onOpenReader:
                            (
                              _, {
                              volumeKey,
                              assetPath,
                              sectionId,
                              sectionIndex,
                            }) {},
                      ),
                      child: const Text('Open Josephus'),
                    ),
                    ElevatedButton(
                      key: const Key('open_dss'),
                      onPressed: () => LibraryBookDetailSheet.show(
                        ctx,
                        bookItem: dss,
                        isOnDesk: false,
                        onOpenReader:
                            (
                              _, {
                              volumeKey,
                              assetPath,
                              sectionId,
                              sectionIndex,
                            }) {},
                      ),
                      child: const Text('Open DSS'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('open_josephus')));
        await tester.pumpAndSettle();

        final colophon = find.byKey(const Key('book_sheet_edition_info'));
        await tester.scrollUntilVisible(
          colophon,
          200,
          scrollable: find.descendant(
            of: find.byKey(const Key('library_book_detail_sheet')),
            matching: find.byType(Scrollable),
          ),
        );
        expect(colophon, findsOneWidget);
        expect(find.text('EDITION & SOURCE'), findsOneWidget);
        expect(find.text('Public Domain'), findsOneWidget);
        expect(find.text('Trans. William Whiston (1737)'), findsOneWidget);

        // Dismiss and open Dead Sea Scrolls
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open_dss')));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          colophon,
          200,
          scrollable: find.descendant(
            of: find.byKey(const Key('library_book_detail_sheet')),
            matching: find.byType(Scrollable),
          ),
        );
        expect(colophon, findsOneWidget);
        expect(
          find.text('Official Digital Archive (Israel Antiquities Authority)'),
          findsOneWidget,
        );
        expect(
          find.text('Leon Levy Dead Sea Scrolls Digital Library'),
          findsOneWidget,
        );
      },
    );

    testWidgets('omits edition colophon gracefully when editionInfo is null', (
      tester,
    ) async {
      const bareBook = LibraryBookItem(
        id: 'fixture_bare',
        title: 'Fixture Book',
        subtitle: 'Subtitle',
        category: 'Spiritual Classics',
        author: 'Author',
        description: 'Description',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                key: const Key('open_bare'),
                onPressed: () => LibraryBookDetailSheet.show(
                  ctx,
                  bookItem: bareBook,
                  isOnDesk: false,
                  onOpenReader:
                      (_, {volumeKey, assetPath, sectionId, sectionIndex}) {},
                ),
                child: const Text('Open Bare'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('open_bare')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('book_sheet_edition_info')), findsNothing);
    });

    testWidgets(
      'renders edition colophon overflow-free at 320x640, 2.0x textScale, and RTL',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final dss = LibraryCatalog.findBookById('dead_sea_scrolls')!;

        await tester.pumpWidget(
          MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 640),
                  textScaler: TextScaler.linear(2.0),
                ),
                child: Scaffold(
                  body: Builder(
                    builder: (ctx) => ElevatedButton(
                      key: const Key('open_rtl_dss'),
                      onPressed: () => LibraryBookDetailSheet.show(
                        ctx,
                        bookItem: dss,
                        isOnDesk: false,
                        onOpenReader:
                            (
                              _, {
                              volumeKey,
                              assetPath,
                              sectionId,
                              sectionIndex,
                            }) {},
                      ),
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('open_rtl_dss')));
        await tester.pumpAndSettle();

        final colophon = find.byKey(const Key('book_sheet_edition_info'));
        await tester.scrollUntilVisible(
          colophon,
          200,
          scrollable: find.descendant(
            of: find.byKey(const Key('library_book_detail_sheet')),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        expect(colophon, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('TextSourcesScreen & BookDetailSheet Goldens', () {
    testGoldens('TextSourcesScreen renders cleanly in light and dark modes', (
      tester,
    ) async {
      Future<void> pumpTheme(Brightness brightness, String goldenName) async {
        await tester.pumpWidgetBuilder(
          TextSourcesScreen(key: ValueKey(brightness)),
          wrapper: materialAppWrapper(
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF1E3A8A),
                brightness: brightness,
              ),
              useMaterial3: true,
            ),
          ),
          surfaceSize: const Size(420, 880),
        );
        await tester.pumpAndSettle();
        await screenMatchesGolden(tester, goldenName);
      }

      await pumpTheme(Brightness.light, 'text_sources_screen_light_golden');
      await pumpTheme(Brightness.dark, 'text_sources_screen_dark_golden');
    });

    testGoldens(
      'LibraryBookDetailSheet edition colophon renders cleanly in light and dark modes',
      (tester) async {
        final josephus = LibraryCatalog.findBookById('josephus_antiquities')!;

        Future<void> pumpSheet(Brightness brightness, String goldenName) async {
          await tester.pumpWidgetBuilder(
            Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    key: ValueKey('open_$brightness'),
                    onPressed: () => LibraryBookDetailSheet.show(
                      ctx,
                      bookItem: josephus,
                      isOnDesk: false,
                      onOpenReader:
                          (
                            _, {
                            volumeKey,
                            assetPath,
                            sectionId,
                            sectionIndex,
                          }) {},
                    ),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
            wrapper: materialAppWrapper(
              theme: ThemeData(
                colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xFF1E3A8A),
                  brightness: brightness,
                ),
                useMaterial3: true,
              ),
            ),
            surfaceSize: const Size(420, 860),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(ValueKey('open_$brightness')));
          await tester.pumpAndSettle();

          final colophon = find.byKey(const Key('book_sheet_edition_info'));
          await tester.scrollUntilVisible(
            colophon,
            200,
            scrollable: find.descendant(
              of: find.byKey(const Key('library_book_detail_sheet')),
              matching: find.byType(Scrollable),
            ),
          );
          await tester.pumpAndSettle();
          await screenMatchesGolden(tester, goldenName);

          // Dismiss the modal route before pumping the next theme so the next
          // capture pushes a fresh sheet with the updated ThemeData surface.
          await tester.tap(find.byTooltip('Close'));
          await tester.pumpAndSettle();
        }

        await pumpSheet(
          Brightness.light,
          'book_detail_sheet_edition_light_golden',
        );
        await pumpSheet(
          Brightness.dark,
          'book_detail_sheet_edition_dark_golden',
        );
      },
    );
  });
}
