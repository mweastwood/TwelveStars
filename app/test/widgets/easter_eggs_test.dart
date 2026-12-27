import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart' hide materialAppWrapper;
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_controller.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_models.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/logic/search/recent_searches_store.dart';
import 'package:twelve_stars/logic/search/search_models.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/screens/bible_tab.dart';
import 'package:twelve_stars/screens/home_screen.dart';
import 'package:twelve_stars/screens/library_tab.dart';
import 'package:twelve_stars/screens/missal_tab.dart';
import 'package:twelve_stars/screens/rosary_screen.dart';
import 'package:twelve_stars/screens/search_screen.dart';
import 'package:twelve_stars/screens/settings_screen.dart';
import 'package:twelve_stars/widgets/easter_eggs/easter_egg_dialog.dart';
import 'package:twelve_stars/widgets/easter_eggs/settings_hidden_gems_section.dart';
import 'package:twelve_stars/widgets/rosary_bead_chain.dart';
import 'package:twelve_stars/widgets/saint_details_sheet.dart';

import '../test_helper.dart';

Saint _makeSaint({required String id, required String name}) {
  return Saint(
    id: id,
    name: name,
    nationality: 'Roman',
    profession: 'Deacon & Martyr',
    feastDay: 'August 10',
    birthDate: '225',
    deathDate: '258',
    summary: 'Deacon and martyr of Rome.',
    categories: const [SaintCategory.martyr],
    patronage: 'Cooks, Comedians',
  );
}

Prayer _makePrayer(String id, String title, String text) {
  return Prayer(
    prayerId: id,
    defaultTitle: title,
    localizedTranslations: [
      LocalizedTranslations(
        languageCode: 'en',
        list: [PrayerTranslation(title: title, text: text)],
      ),
    ],
  );
}

void main() {
  late BibleDatabase db;

  setUp(() {
    db = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = db;
    EasterEggController.instance.resetForTesting(skipPersistence: true);
    RecentSearchesStore.setTestOverride(const []);
    PrayerDatabase.mockSettings = UserSettings(hapticsEnabled: false);
    PrayerDatabase.mockPrayers = [
      _makePrayer(
        'sign_of_the_cross',
        'Sign of the Cross',
        'In the name of the Father...',
      ),
      _makePrayer('apostles_creed', "Apostles' Creed", 'I believe in God...'),
      _makePrayer('hail_mary', 'Hail Mary', 'Hail Mary, full of grace...'),
      _makePrayer(
        'our_father',
        'Our Father',
        'Our Father, who art in heaven...',
      ),
    ];
  });

  tearDown(() async {
    EasterEggController.instance.resetForTesting();
    RecentSearchesStore.setTestOverride(null);
    PrayerDatabase.mockSettings = null;
    PrayerDatabase.mockPrayers = null;
    ThematicHelper.mockPassages = null;
    await db.close();
  });

  group('Catholic Easter Eggs Triggers', () {
    testWidgets(
      '1. Hamburger menu version tile tapped 12 times reveals Crown of Twelve Stars',
      (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(
            child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));

        final scaffoldState = tester.firstState<ScaffoldState>(
          find.byType(Scaffold),
        );
        scaffoldState.openDrawer();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        final versionTile = find.byKey(const Key('drawer_version_tile'));
        expect(versionTile, findsOneWidget);
        await tester.ensureVisible(versionTile);
        await tester.pump(const Duration(milliseconds: 100));

        for (var i = 0; i < 11; i++) {
          await tester.tap(versionTile);
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(
          find.byKey(const Key('easter_egg_dialog_twelve_stars_crown')),
          findsNothing,
        );

        await tester.tap(versionTile);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.byKey(const Key('easter_egg_dialog_twelve_stars_crown')),
          findsOneWidget,
        );
        expect(find.text('Crown of Twelve Stars'), findsOneWidget);
        expect(
          EasterEggController.instance.isDiscovered(
            EasterEggId.twelveStarsCrown,
          ),
          isTrue,
        );
        expect(
          find.byKey(const Key('easter_egg_action_twelve_stars_crown')),
          findsOneWidget,
        );

        // Tap "Read Revelation 12:1" -> closes dialog & drawer and opens BibleTab to Revelation 12.
        await tester.tap(
          find.byKey(const Key('easter_egg_action_twelve_stars_crown')),
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump(const Duration(milliseconds: 350));

        expect(
          find.byKey(const Key('easter_egg_dialog_twelve_stars_crown')),
          findsNothing,
        );
        expect(scaffoldState.isDrawerOpen, isFalse);
        expect(find.byType(BibleTab), findsOneWidget);
        expect(find.text('Revelation 12'), findsWidgets);
      },
    );

    testWidgets(
      '2. Missal liturgical card tapped 3 times rings The Angelus Bell',
      (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(
              body: MissalTab(
                primaryLanguage: PrayerLanguage.english,
                initialDate: DateTime(2026, 7, 6),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        final card = find.byKey(const Key('missal_liturgical_card'));
        expect(card, findsOneWidget);

        await tester.tap(card);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(card);
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          find.byKey(const Key('easter_egg_dialog_angelus_bell')),
          findsNothing,
        );

        await tester.tap(card);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.byKey(const Key('easter_egg_dialog_angelus_bell')),
          findsOneWidget,
        );
        expect(find.text('The Angelus Bell'), findsOneWidget);
        expect(
          EasterEggController.instance.isDiscovered(EasterEggId.angelusBell),
          isTrue,
        );
      },
    );

    testWidgets(
      '3 & 4. Unified Search surfaces St. Anthony & Latin Motto banners, celebrates first discovery, avoids duplicate translation, and respects book scope',
      (tester) async {
        SearchResponse emptyResponse(String q) => SearchResponse(query: q);

        await tester.pumpWidget(
          buildTestableWidget(
            child: SearchScreen(
              initialQuery: 'lost keys',
              autofocus: false,
              searchRunnerOverride:
                  ({
                    required String query,
                    SearchCorpus? corpusFilter,
                    SearchEra? eraFilter,
                    String? bookIdFilter,
                    SearchSortMode sortMode = SearchSortMode.relevance,
                    String activeBibleTranslation = 'cpdv',
                    String activePrayerLanguage = 'en',
                    String verseSystem = 'vulgate',
                    bool includePersonalNotes = true,
                  }) async => emptyResponse(query),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const Key('easter_egg_search_banner_st_anthony_lost_found'),
          ),
          findsOneWidget,
        );
        expect(find.text('HIDDEN GEM DISCOVERED'), findsOneWidget);
        expect(find.text('Meet St. Anthony'), findsOneWidget);
        expect(find.textContaining('No matches found'), findsNothing);
        expect(
          EasterEggController.instance.isDiscovered(
            EasterEggId.stAnthonyLostFound,
          ),
          isTrue,
        );

        // First tap on "Read Story" shows HIDDEN GEM DISCOVERED · 1 / 9.
        await tester.tap(
          find.byKey(const Key('easter_egg_search_read_more_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('HIDDEN GEM DISCOVERED · 1 / 9'), findsOneWidget);

        await tester.tap(find.byKey(const Key('easter_egg_close_button')));
        await tester.pumpAndSettle();

        // Second tap shows HIDDEN GEM · 1 / 9 (revisited).
        await tester.tap(
          find.byKey(const Key('easter_egg_search_read_more_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('HIDDEN GEM · 1 / 9'), findsOneWidget);
        await tester.tap(find.byKey(const Key('easter_egg_close_button')));
        await tester.pumpAndSettle();

        // Now test a Latin motto query ("Ora et Labora").
        await tester.enterText(find.byType(TextField), 'Ora et Labora');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('easter_egg_search_banner_latin_acclamation')),
          findsOneWidget,
        );
        expect(find.text('Ora et Labora'), findsWidgets);
        expect(find.textContaining('Pray and work.'), findsOneWidget);
        expect(
          EasterEggController.instance.isDiscovered(
            EasterEggId.latinAcclamation,
          ),
          isTrue,
        );

        // Open Latin Motto dialog and verify translation appears once (not duplicated as subtitle).
        await tester.tap(
          find.byKey(const Key('easter_egg_search_read_more_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('HIDDEN GEM DISCOVERED · 2 / 9'), findsOneWidget);
        expect(find.text('Sacred Mottoes of the Saints'), findsOneWidget);
        expect(find.text('Pray and work.'), findsNothing);
        expect(find.text('“Pray and work.”'), findsOneWidget);
        await tester.tap(find.byKey(const Key('easter_egg_close_button')));
        await tester.pumpAndSettle();

        // Book-scoped search suppresses Easter egg banner and keeps empty-state feedback.
        await tester.pumpWidget(
          buildTestableWidget(
            child: SearchScreen(
              initialQuery: 'fiat',
              bookIdFilter: 'augustine_confessions',
              bookTitleFilter: 'Confessions',
              autofocus: false,
              searchRunnerOverride:
                  ({
                    required String query,
                    SearchCorpus? corpusFilter,
                    SearchEra? eraFilter,
                    String? bookIdFilter,
                    SearchSortMode sortMode = SearchSortMode.relevance,
                    String activeBibleTranslation = 'cpdv',
                    String activePrayerLanguage = 'en',
                    String verseSystem = 'vulgate',
                    bool includePersonalNotes = true,
                  }) async => emptyResponse(query),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('easter_egg_search_banner_latin_acclamation')),
          findsNothing,
        );
        expect(find.textContaining('No matches found'), findsOneWidget);
      },
    );

    testWidgets(
      '5. Long-pressing Today\'s Passage in LibraryTab triggers Tolle, Lege',
      (tester) async {
        ThematicHelper.mockPassages = [
          ThematicPassage(
            bookId: 'augustine_confessions',
            bookTitle: 'Confessions',
            author: 'St. Augustine of Hippo',
            authorSaintId: 'augustine-of-hippo',
            sectionId: 'book_1',
            sectionTitle: 'Book I, Ch. 1',
            itemIndex: 0,
            primaryTheme: 'prayer',
            keyExcerpt: 'Our hearts are restless until they rest in Thee.',
            oneSentenceSummary: 'Restless hearts find peace in God.',
            fullText: 'Our hearts are restless until they rest in Thee.',
          ),
        ];
        BibleBook? jumpedBook;
        int? jumpedChapter;

        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(
              body: LibraryTab(
                onNavigateToBible: (book, chapter, {verse, endVerse}) {
                  jumpedBook = book;
                  jumpedChapter = chapter;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final banner = find.byKey(const Key('library_daily_folio_banner'));
        expect(banner, findsOneWidget);

        await tester.longPress(banner);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('easter_egg_dialog_tolle_lege')),
          findsOneWidget,
        );
        expect(find.text('Tolle, Lege'), findsOneWidget);
        expect(
          EasterEggController.instance.isDiscovered(EasterEggId.tolleLege),
          isTrue,
        );

        await tester.tap(find.byKey(const Key('easter_egg_action_tolle_lege')));
        await tester.pumpAndSettle();

        expect(jumpedBook?.abbrev, equals('ROM'));
        expect(jumpedChapter, equals(13));
      },
    );

    testWidgets(
      '6. Long-pressing Rosary bead chain triggers A Crown of Roses',
      (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(
            child: RosaryScreen(
              prayers: PrayerDatabase.mockPrayers,
              primaryLanguage: PrayerLanguage.english,
              initialDate: DateTime(2026, 7, 6),
              hapticsEnabled: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.longPress(find.byType(RosaryBeadChain));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('easter_egg_dialog_crown_of_roses')),
          findsOneWidget,
        );
        expect(find.text('A Crown of Roses'), findsOneWidget);
        expect(
          EasterEggController.instance.isDiscovered(EasterEggId.crownOfRoses),
          isTrue,
        );
      },
    );

    testWidgets(
      '7. Long-pressing Bible bottom chapter bar (even when expanded) triggers The Shortest Verse and jumps cleanly to John 11:35',
      (tester) async {
        await tester.pumpWidget(buildTestableWidget(child: const BibleTab()));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        final navHeader = find.byKey(const Key('bible_bottom_nav_header'));
        expect(navHeader, findsOneWidget);

        // Expand bottom panel first to verify Jump to John 11:35 collapses it.
        await tester.tap(navHeader);
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);

        await tester.longPress(navHeader);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          find.byKey(const Key('easter_egg_dialog_shortest_verse')),
          findsOneWidget,
        );
        expect(find.text('The Shortest Verse'), findsOneWidget);
        expect(
          EasterEggController.instance.isDiscovered(EasterEggId.shortestVerse),
          isTrue,
        );

        await tester.tap(
          find.byKey(const Key('easter_egg_action_shortest_verse')),
        );
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('John 11'), findsWidgets);
        expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
      },
    );

    testWidgets(
      '8 & 9. SaintDetailsSheet portrait triggers Litany (7 taps) and St. Lawrence humor (long press only for Lawrence)',
      (tester) async {
        final lawrence = _makeSaint(
          id: 'lawrence-of-rome',
          name: 'St. Lawrence of Rome',
        );
        final augustine = _makeSaint(
          id: 'augustine-of-hippo',
          name: 'St. Augustine of Hippo',
        );

        // Non-Lawrence saint: long press does nothing; 7 taps trigger Litany.
        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(body: SaintDetailsSheet(saint: augustine)),
          ),
        );
        await tester.pumpAndSettle();

        final portrait = find.byKey(
          const Key('saint_details_portrait_gesture'),
        );
        expect(portrait, findsOneWidget);

        // 7 taps on any saint portrait invokes the Litany of the Saints.
        for (var i = 0; i < 7; i++) {
          await tester.tap(portrait);
          await tester.pump(const Duration(milliseconds: 20));
        }
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('easter_egg_dialog_litany_of_saints')),
          findsOneWidget,
        );
        expect(
          find.text('“St. Augustine of Hippo, pray for us!”'),
          findsOneWidget,
        );
        expect(
          EasterEggController.instance.isDiscovered(EasterEggId.litanyOfSaints),
          isTrue,
        );

        await tester.tap(find.byKey(const Key('easter_egg_close_button')));
        await tester.pumpAndSettle();

        // Non-Lawrence saint: long press does not trigger St. Lawrence's Easter egg.
        await tester.longPress(portrait);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('easter_egg_dialog_st_lawrence_humor')),
          findsNothing,
        );

        // St. Lawrence of Rome: long press triggers his famous wit!
        await tester.pumpWidget(
          buildTestableWidget(
            child: Scaffold(body: SaintDetailsSheet(saint: lawrence)),
          ),
        );
        await tester.pumpAndSettle();

        await tester.longPress(portrait);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('easter_egg_dialog_st_lawrence_humor')),
          findsOneWidget,
        );
        expect(find.text('Turn Me Over, I’m Done!'), findsOneWidget);
        expect(
          EasterEggController.instance.isDiscovered(
            EasterEggId.stLawrenceHumor,
          ),
          isTrue,
        );
      },
    );
  });

  group('SettingsScreen Hidden Gems section', () {
    testWidgets(
      'starts collapsed, expands to show all 9 riddle hints, updates live, and replays discovered gems without stacking',
      (tester) async {
        await tester.pumpWidget(
          buildTestableWidget(child: const SettingsScreen()),
        );
        await tester.pumpAndSettle();

        final toggle = find.byKey(const Key('settings_hidden_gems_toggle'));
        await tester.scrollUntilVisible(toggle, 200);
        await tester.ensureVisible(toggle);
        await tester.pumpAndSettle();
        expect(toggle, findsOneWidget);
        expect(
          find.text('0 of 9 discovered · Tap for riddle hints'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hidden_gem_tile_twelve_stars_crown')),
          findsNothing,
        );

        // Expand Hidden Gems hints list.
        await tester.tap(toggle);
        await tester.pumpAndSettle();

        final firstGem = find.byKey(
          const Key('hidden_gem_tile_twelve_stars_crown'),
        );
        await tester.scrollUntilVisible(firstGem, 200);
        await tester.ensureVisible(firstGem);
        await tester.pumpAndSettle();

        expect(firstGem, findsOneWidget);
        expect(find.text('Hidden Gem #1'), findsOneWidget);
        expect(
          find.text(EasterEggCatalog.byId(EasterEggId.twelveStarsCrown).hint),
          findsOneWidget,
        );

        // Discover an egg -> Settings UI updates live and becomes replayable!
        await EasterEggController.instance.discover(
          EasterEggId.twelveStarsCrown,
        );
        await tester.pumpAndSettle();

        expect(
          find.text('1 of 9 discovered · Tap for riddle hints'),
          findsOneWidget,
        );
        expect(find.text('Crown of Twelve Stars'), findsOneWidget);

        // Rapid double-tap on discovered gem opens only a single dialog (no stacking).
        await tester.ensureVisible(firstGem);
        await tester.tap(firstGem);
        await tester.tap(firstGem, warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('easter_egg_dialog_twelve_stars_crown')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('easter_egg_close_button')));
        await tester.pumpAndSettle();
        expect(find.byType(EasterEggDialog), findsNothing);
      },
    );

    testWidgets(
      'renders overflow-free at 320x640, 2.0x textScale, and RTL for Hidden Gems, Search Banner, and Dialog',
      (tester) async {
        EasterEggController.instance.resetForTesting(
          initialDiscovered: {
            EasterEggId.twelveStarsCrown,
            EasterEggId.stLawrenceHumor,
          },
          skipPersistence: true,
        );

        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final stAnthonyMatch = EasterEggCatalog.matchSearchQuery('lost keys')!;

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
                  body: SingleChildScrollView(
                    child: Column(
                      children: [
                        EasterEggSearchBanner(
                          match: stAnthonyMatch,
                          isNewDiscovery: true,
                          onOpenDetails: () {},
                          onOpenSaint: () {},
                        ),
                        const SettingsHiddenGemsSection(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.scrollUntilVisible(
          find.byKey(const Key('settings_hidden_gems_toggle')),
          100,
        );
        await tester.ensureVisible(
          find.byKey(const Key('settings_hidden_gems_toggle')),
        );
        await tester.tap(find.byKey(const Key('settings_hidden_gems_toggle')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final gemTile = find.byKey(
          const Key('hidden_gem_tile_twelve_stars_crown'),
        );
        await tester.scrollUntilVisible(gemTile, 100);
        await tester.ensureVisible(gemTile);
        await tester.tap(gemTile);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('easter_egg_dialog_twelve_stars_crown')),
          findsOneWidget,
        );
      },
    );
  });

  group('Easter Eggs Visual Goldens', () {
    testGoldens('EasterEggDialog renders cleanly in light and dark modes', (
      tester,
    ) async {
      final egg = EasterEggCatalog.byId(EasterEggId.twelveStarsCrown);
      final dialog = EasterEggDialog(
        definition: egg,
        isNewDiscovery: true,
        discoveredCount: 3,
        totalCount: 9,
        actionLabel: egg.bibleTarget!.label,
        onAction: () {},
      );

      await tester.pumpWidgetBuilder(
        Scaffold(body: Center(child: dialog)),
        wrapper: materialAppWrapper(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E3A8A),
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),
        ),
        surfaceSize: const Size(420, 620),
      );
      await tester.pumpAndSettle();
      await screenMatchesGolden(tester, 'easter_egg_dialog_light_golden');

      await tester.pumpWidgetBuilder(
        Scaffold(body: Center(child: dialog)),
        wrapper: materialAppWrapper(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E3A8A),
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
        ),
        surfaceSize: const Size(420, 620),
      );
      await tester.pumpAndSettle();
      await screenMatchesGolden(tester, 'easter_egg_dialog_dark_golden');
    });

    testGoldens(
      'SettingsHiddenGemsSection expanded renders cleanly in light and dark modes',
      (tester) async {
        EasterEggController.instance.resetForTesting(
          initialDiscovered: {
            EasterEggId.twelveStarsCrown,
            EasterEggId.angelusBell,
            EasterEggId.stAnthonyLostFound,
          },
          skipPersistence: true,
        );

        Future<void> pumpTheme(Brightness brightness, String name) async {
          await tester.pumpWidgetBuilder(
            Scaffold(
              body: SingleChildScrollView(
                child: SettingsHiddenGemsSection(key: ValueKey(brightness)),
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
            surfaceSize: const Size(420, 900),
          );
          await tester.pumpAndSettle();
          await tester.tap(
            find.byKey(const Key('settings_hidden_gems_toggle')),
          );
          await tester.pumpAndSettle();
          await screenMatchesGolden(tester, name);
        }

        await pumpTheme(
          Brightness.light,
          'settings_hidden_gems_expanded_light_golden',
        );
        await pumpTheme(
          Brightness.dark,
          'settings_hidden_gems_expanded_dark_golden',
        );
      },
    );
  });
}
