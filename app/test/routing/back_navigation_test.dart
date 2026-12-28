import 'package:drift/native.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/conscience/examination_draft_controller.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/psalm_response_service.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/logic/time_helper.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/screens/bible_notes_screen.dart';
import 'package:twelve_stars/screens/bible_passage_screen.dart';
import 'package:twelve_stars/screens/bible_tab.dart';
import 'package:twelve_stars/screens/examination_of_conscience_screen.dart';
import 'package:twelve_stars/screens/focused_prayer_screen.dart';
import 'package:twelve_stars/screens/home_screen.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/missal_day_screen.dart';
import 'package:twelve_stars/screens/search_screen.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';
import 'package:twelve_stars/widgets/bible_verse_row.dart';
import 'package:twelve_stars/widgets/mass_reading_card.dart';
import 'package:twelve_stars/widgets/prayers/devotions_speed_dial_fab.dart';
import 'package:twelve_stars/widgets/reader/reader_selection_action_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final mockPrayers = <Prayer>[
    Prayer(
      prayerId: 'our_father',
      defaultTitle: 'Our Father',
      category: 'basic',
      localizedTranslations: [
        LocalizedTranslations(
          languageCode: PrayerLanguage.english.code,
          list: [
            PrayerTranslation(
              title: 'Our Father',
              subtitle: 'The Lord\'s Prayer',
              text: 'Our Father, who art in heaven, hallowed be thy name.',
            ),
          ],
        ),
        LocalizedTranslations(
          languageCode: PrayerLanguage.latin.code,
          list: [
            PrayerTranslation(
              title: 'Pater Noster',
              subtitle: 'Oratio Dominica',
              text: 'Pater noster, qui es in caelis, sanctificetur nomen tuum.',
            ),
          ],
        ),
      ],
    ),
    Prayer(
      prayerId: 'hail_mary',
      defaultTitle: 'Hail Mary',
      category: 'basic',
      localizedTranslations: [
        LocalizedTranslations(
          languageCode: PrayerLanguage.english.code,
          list: [
            PrayerTranslation(
              title: 'Hail Mary',
              subtitle: 'Ave Maria',
              text: 'Hail Mary, full of grace, the Lord is with thee.',
            ),
          ],
        ),
      ],
    ),
  ];

  late BibleDatabase previousDb;
  late BibleDatabase testDb;

  setUp(() async {
    TimeHelper.setCustomTime(DateTime(2026, 3, 25));
    SaintDatabase.mockSaints = const [];
    PsalmResponseService.setEmptyForTesting();
    PrayerDatabase.mockPrayers = mockPrayers;
    PrayerDatabase.mockSettings = UserSettings();
    ThematicHelper.mockPassages = const [];
    UserSettingsController.instance.resetForTesting();
    previousDb = BibleDatabaseHelper.db;
    testDb = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = testDb;
  });

  tearDown(() async {
    TimeHelper.setCustomTime(null);
    SaintDatabase.mockSaints = null;
    PsalmResponseService.clear();
    PrayerDatabase.mockPrayers = null;
    PrayerDatabase.mockSettings = null;
    ThematicHelper.mockPassages = null;
    UserSettingsController.instance.resetForTesting();
    BibleDatabaseHelper.db = previousDb;
    await testDb.close();
    rootBundle.clear();
  });

  Future<void> pumpFrames(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 250));
  }

  PopScope findHomePopScope(WidgetTester tester) {
    final homePopScopes = find.descendant(
      of: find.byType(HomeScreen),
      matching: find.byWidgetPredicate((w) => w is PopScope),
    );
    expect(homePopScopes, findsOneWidget);
    return tester.widget<PopScope>(homePopScopes);
  }

  group('System Back Button & Navigation Stack Audit', () {
    testWidgets(
      'steps back through tab history (Missal -> Library -> Prayers -> Library -> Missal) before allowing app exit',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        // At Missal root with empty history -> Back may exit the app.
        expect(findHomePopScope(tester).canPop, isTrue);

        // Tap Library tab
        await tester.tap(find.text('Library'));
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/library');
        expect(findHomePopScope(tester).canPop, isFalse);

        // Tap Prayers tab
        await tester.tap(find.text('Prayers'));
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/prayers');
        expect(findHomePopScope(tester).canPop, isFalse);

        // First Back -> returns to Library
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/library');
        expect(findHomePopScope(tester).canPop, isFalse);

        // Second Back -> returns to Missal, now canPop is true
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/missal');
        expect(findHomePopScope(tester).canPop, isTrue);
      },
    );

    testWidgets(
      'bottom-tab history deduplicates revisited tabs so each tab appears at most once',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        // Bounce across tabs repeatedly:
        // Missal -> Library -> Prayers -> Library -> Bible -> Library -> Bible
        // Expected deduplicated history when on Bible: [Missal, Prayers, Library]
        await tester.tap(find.text('Library'));
        await pumpFrames(tester);
        await tester.tap(find.text('Prayers'));
        await pumpFrames(tester);
        await tester.tap(find.text('Library'));
        await pumpFrames(tester);
        await tester.tap(find.text('Bible'));
        await pumpFrames(tester);
        await tester.tap(find.text('Library'));
        await pumpFrames(tester);
        await tester.tap(find.text('Bible'));
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/bible');

        // Unwind: Bible -> Library -> Prayers -> Missal (canPop: true), never repeating a tab
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/library');
        expect(findHomePopScope(tester).canPop, isFalse);

        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/prayers');
        expect(findHomePopScope(tester).canPop, isFalse);

        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/missal');
        expect(findHomePopScope(tester).canPop, isTrue);
      },
    );

    testWidgets(
      'deep-linked non-Missal tab returns to Missal on Back before exiting',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.library);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        expect(router.routeInformationProvider.value.uri.path, '/library');
        expect(findHomePopScope(tester).canPop, isFalse);

        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/missal');
        expect(findHomePopScope(tester).canPop, isTrue);
      },
    );

    testWidgets(
      'flattened /bible/:book/:chapter returns to Missal in a single Back press without ghost route',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        // Simulate Missal "Read in Bible" tab transition
        router.go('/bible/john/3?v=16');
        await pumpFrames(tester);

        expect(
          router.routeInformationProvider.value.uri.toString(),
          '/bible/john/3?v=16',
        );
        expect(find.byType(BibleTab), findsOneWidget);

        // Single Back press immediately returns to Missal (no invisible sub-route)
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/missal');
        expect(findHomePopScope(tester).canPop, isTrue);
      },
    );

    testWidgets('Back closes open navigation Drawer before switching tabs', (
      tester,
    ) async {
      final router = createAppRouter(initialLocation: AppRoutes.missal);
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await pumpFrames(tester);

      await tester.tap(find.text('Library'));
      await pumpFrames(tester);
      expect(router.routeInformationProvider.value.uri.path, '/library');

      // Open drawer
      final scaffoldState = tester.state<ScaffoldState>(
        find.byType(Scaffold).first,
      );
      scaffoldState.openDrawer();
      await pumpFrames(tester);
      expect(scaffoldState.isDrawerOpen, isTrue);

      // First Back closes ONLY the drawer and stays on Library
      await tester.binding.handlePopRoute();
      await pumpFrames(tester);
      expect(scaffoldState.isDrawerOpen, isFalse);
      expect(router.routeInformationProvider.value.uri.path, '/library');

      // Second Back returns to Missal
      await tester.binding.handlePopRoute();
      await pumpFrames(tester);
      expect(router.routeInformationProvider.value.uri.path, '/missal');
    });

    testWidgets(
      'Back collapses expanded DevotionsSpeedDialFab on Prayers tab without switching tabs',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        await tester.tap(find.text('Prayers'));
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/prayers');

        // Expand Devotions FAB
        await tester.tap(find.byKey(const Key('devotions_speed_dial_fab')));
        await pumpFrames(tester);
        final fabState = tester.state<DevotionsSpeedDialFabState>(
          find.byType(DevotionsSpeedDialFab),
        );
        expect(fabState.isExpanded, isTrue);

        // First Back collapses ONLY the FAB — stays on Prayers tab!
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(fabState.isExpanded, isFalse);
        expect(router.routeInformationProvider.value.uri.path, '/prayers');

        // Second Back steps back to Missal
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/missal');
      },
    );

    testWidgets(
      'Back clears focused single-prayer view on Prayers tab before switching tabs',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        router.go('/prayers?id=our_father');
        await pumpFrames(tester);
        expect(find.byKey(const Key('prayers_show_all_chip')), findsOneWidget);

        // First Back clears focused prayer and stays on Prayers tab
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byKey(const Key('prayers_show_all_chip')), findsNothing);
        expect(router.routeInformationProvider.value.uri.path, '/prayers');

        // Second Back returns to Missal
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/missal');
      },
    );

    testWidgets(
      'Back collapses BibleTab chapter picker panel before leaving Bible tab',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        await tester.tap(find.text('Bible'));
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/bible');

        final bibleState = tester.state<BibleTabState>(find.byType(BibleTab));
        expect(bibleState.isPanelExpanded, isFalse);

        // Expand bottom chapter picker panel by tapping the book header
        await tester.tap(find.text('Genesis 1').last);
        await pumpFrames(tester);
        expect(bibleState.isPanelExpanded, isTrue);

        // First Back collapses ONLY the picker panel — stays on Bible tab!
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(bibleState.isPanelExpanded, isFalse);
        expect(router.routeInformationProvider.value.uri.path, '/bible');

        // Second Back steps back to Missal
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/missal');
      },
    );

    testWidgets(
      'Search -> Bible onebox pushes BiblePassageScreen and Back returns to Search with query preserved',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        await tester.tap(find.byKey(const Key('global_search_appbar_button')));
        await pumpFrames(tester);
        expect(find.byType(SearchScreen), findsOneWidget);

        // Enter a Bible reference to trigger the Bible onebox
        await tester.enterText(find.byType(TextField), 'Genesis 1:1');
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await pumpFrames(tester);

        final oneboxBtn = find.byKey(const Key('onebox_open_bible_GEN_1'));
        expect(oneboxBtn, findsOneWidget);
        await tester.tap(oneboxBtn);
        await pumpFrames(tester);

        expect(find.byType(BiblePassageScreen), findsOneWidget);
        expect(
          router.routeInformationProvider.value.uri.toString(),
          '/bible/read/genesis/1?v=1',
        );

        // First Back returns to SearchScreen with query preserved!
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(SearchScreen), findsOneWidget);
        expect(find.byType(BiblePassageScreen), findsNothing);
        expect(find.text('Genesis 1:1'), findsWidgets);

        // Second Back returns to HomeScreen on Missal
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(router.routeInformationProvider.value.uri.path, '/missal');
      },
    );

    testWidgets(
      'Search -> FocusedPrayerScreen preserves Search on Back stack',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        router.push(AppRoutes.search);
        await pumpFrames(tester);
        expect(find.byType(SearchScreen), findsOneWidget);

        router.push(AppRoutes.prayerViewPath('our_father'));
        await pumpFrames(tester);
        expect(find.byType(FocusedPrayerScreen), findsOneWidget);
        expect(find.text('Our Father'), findsWidgets);

        // Back pops FocusedPrayerScreen -> SearchScreen
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(SearchScreen), findsOneWidget);
        expect(find.byType(FocusedPrayerScreen), findsNothing);
      },
    );

    testWidgets(
      'Drawer Notes & Favorites -> Bible favorite pushes BiblePassageScreen and Back returns to Notes then Library',
      (tester) async {
        final john = catholicBooksByAbbrev['JHN']!;
        await testDb.saveFavorite(
          FavoritePassagesCompanion.insert(
            bookNumber: john.bookNumber,
            bookName: john.bookName,
            chapter: 3,
            startVerse: 16,
            endVerse: 16,
            textPreview: 'For God so loved the world.',
          ),
        );

        final router = createAppRouter(initialLocation: AppRoutes.library);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        final scaffoldState = tester.state<ScaffoldState>(
          find.byType(Scaffold).first,
        );
        scaffoldState.openDrawer();
        await pumpFrames(tester);

        await tester.tap(find.byKey(const Key('drawer_bible_notes_tile')));
        await pumpFrames(tester);
        expect(find.byType(BibleNotesScreen), findsOneWidget);

        // Tap the saved John 3:16 favorite
        await tester.tap(find.textContaining('John 3:16').first);
        await pumpFrames(tester);

        expect(find.byType(BiblePassageScreen), findsOneWidget);
        expect(
          router.routeInformationProvider.value.uri.toString(),
          '/bible/read/john/3?v=16',
        );

        // First Back -> returns to BibleNotesScreen
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(BibleNotesScreen), findsOneWidget);
        expect(find.byType(BiblePassageScreen), findsNothing);

        // Second Back -> returns to Library tab
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(router.routeInformationProvider.value.uri.path, '/library');
      },
    );

    testWidgets(
      'BibleTab Notes & Favorites -> Bible favorite pops back to BibleTab and preserves HomeScreen tab history',
      (tester) async {
        await testDb.saveFavorite(
          FavoritePassagesCompanion.insert(
            bookNumber: 1,
            bookName: 'Genesis',
            chapter: 1,
            startVerse: 1,
            endVerse: 1,
            textPreview: 'In the beginning, God created heaven and earth.',
          ),
        );

        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        await tester.tap(find.text('Bible'));
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/bible');

        await tester.tap(find.byKey(const Key('bible_notes_appbar_button')));
        await pumpFrames(tester);
        expect(find.byType(BibleNotesScreen), findsOneWidget);

        await tester.tap(find.textContaining('Genesis 1:1').first);
        await pumpFrames(tester);

        // Notes popped back to BibleTab inside HomeScreen
        expect(find.byType(BibleNotesScreen), findsNothing);
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(BibleTab), findsOneWidget);

        // Back from BibleTab still remembers Missal in tab history!
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/missal');
      },
    );

    testWidgets(
      'deep-linked standalone screens fall back cleanly to their parent tab on Back instead of exiting',
      (tester) async {
        // 1. /bible/read/john/3?v=16 -> Back -> /bible
        final bibleRouter = createAppRouter(
          initialLocation: '/bible/read/john/3?v=16',
        );
        addTearDown(bibleRouter.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: bibleRouter));
        await pumpFrames(tester);
        expect(find.byType(BiblePassageScreen), findsOneWidget);

        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(bibleRouter.routeInformationProvider.value.uri.path, '/bible');
        expect(find.byType(HomeScreen), findsOneWidget);

        // 2. /prayers/view/our_father -> Back -> /prayers
        final prayerRouter = createAppRouter(
          initialLocation: '/prayers/view/our_father',
        );
        addTearDown(prayerRouter.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: prayerRouter));
        await pumpFrames(tester);
        expect(find.byType(FocusedPrayerScreen), findsOneWidget);

        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(
          prayerRouter.routeInformationProvider.value.uri.path,
          '/prayers',
        );
        expect(find.byType(HomeScreen), findsOneWidget);

        // 3. /missal/view/2026-11-01 -> Back -> /missal
        final missalRouter = createAppRouter(
          initialLocation: '/missal/view/2026-11-01',
        );
        addTearDown(missalRouter.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: missalRouter));
        await pumpFrames(tester);
        expect(find.byType(MissalDayScreen), findsOneWidget);

        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(missalRouter.routeInformationProvider.value.uri.path, '/missal');
        expect(find.byType(HomeScreen), findsOneWidget);

        // 4. /library/web -> Back -> /library
        final webRouter = createAppRouter(
          initialLocation: AppRoutes.libraryWebPath(
            'https://www.vatican.va/archive/ENG0015/_INDEX.HTM',
            title: 'CCC',
          ),
        );
        addTearDown(webRouter.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: webRouter));
        await pumpFrames(tester);
        expect(find.byType(WebsiteViewerScreen), findsOneWidget);

        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(webRouter.routeInformationProvider.value.uri.path, '/library');
        expect(find.byType(HomeScreen), findsOneWidget);
      },
    );

    testWidgets(
      'BibleTab and BiblePassageScreen verse selection clears on Back and survives translation switch without build-phase setState crash',
      (tester) async {
        await testDb
            .into(testDb.bibleVerses)
            .insert(
              BibleVersesCompanion.insert(
                bookNumber: 1,
                bookName: 'Genesis',
                chapter: 1,
                verseNumber: 1,
                verseText: 'In the beginning, God created heaven and earth.',
                translationCode: 'CPDV',
              ),
            );
        await testDb
            .into(testDb.bibleVerses)
            .insert(
              BibleVersesCompanion.insert(
                bookNumber: 1,
                bookName: 'Genesis',
                chapter: 1,
                verseNumber: 1,
                verseText: 'In the beginning God created heaven, and earth.',
                translationCode: 'DRB',
              ),
            );

        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        await tester.tap(find.text('Bible'));
        await pumpFrames(tester);

        // Long-press first verse to activate selection mode in HomeScreen BibleTab
        final bibleVerses = find.byType(BibleVerseRow);
        expect(bibleVerses, findsWidgets);
        await tester.longPress(bibleVerses.first);
        await pumpFrames(tester);
        expect(find.byType(ReaderSelectionActionBar), findsOneWidget);

        // Changing translation while verses are selected must NOT throw setState during build
        await UserSettingsController.instance.mutate((s) {
          s.compareBibleTranslation = 'DRB';
        });
        await pumpFrames(tester);
        expect(tester.takeException(), isNull);
        expect(find.byType(ReaderSelectionActionBar), findsNothing);

        // Re-select a verse and press System Back -> clears selection and stays on /bible
        await tester.longPress(find.byType(BibleVerseRow).first);
        await pumpFrames(tester);
        expect(find.byType(ReaderSelectionActionBar), findsOneWidget);

        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(ReaderSelectionActionBar), findsNothing);
        expect(router.routeInformationProvider.value.uri.path, '/bible');

        // Next Back steps back to Missal
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/missal');
      },
    );

    testWidgets(
      'BiblePassageScreen collapses picker on first Back, pops on second Back, and preserves main Bible reading position',
      (tester) async {
        final john = catholicBooksByAbbrev['JHN']!;
        PrayerDatabase.mockSettings = UserSettings()
          ..lastBibleBookNumber = 1
          ..lastBibleChapter = 1;
        UserSettingsController.instance.resetForTesting();
        await UserSettingsController.instance.load();

        final router = createAppRouter(initialLocation: AppRoutes.library);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        router.push(
          AppRoutes.bibleReadPath(
            bookSlug: AppRoutes.bookSlug(john),
            chapter: 3,
            verse: 16,
          ),
        );
        await pumpFrames(tester);
        expect(find.byType(BiblePassageScreen), findsOneWidget);

        final bibleState = tester.state<BibleTabState>(find.byType(BibleTab));
        expect(bibleState.isPanelExpanded, isFalse);

        // Expand bottom chapter picker inside BiblePassageScreen
        await tester.tap(find.text('John 3').last);
        await pumpFrames(tester);
        expect(bibleState.isPanelExpanded, isTrue);

        // First Back collapses ONLY the picker panel
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(bibleState.isPanelExpanded, isFalse);
        expect(find.byType(BiblePassageScreen), findsOneWidget);

        // Second Back pops BiblePassageScreen -> returns to Library
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(BiblePassageScreen), findsNothing);
        expect(router.routeInformationProvider.value.uri.path, '/library');

        // Main Bible reading position was NOT overwritten by BiblePassageScreen
        expect(UserSettingsController.instance.value.lastBibleBookNumber, 1);
        expect(UserSettingsController.instance.value.lastBibleChapter, 1);
      },
    );

    testWidgets(
      'BibleNotesScreen reloads fresh annotations after returning via Back from BiblePassageScreen',
      (tester) async {
        await testDb.saveFavorite(
          FavoritePassagesCompanion.insert(
            bookNumber: 1,
            bookName: 'Genesis',
            chapter: 1,
            startVerse: 1,
            endVerse: 1,
            textPreview: 'In the beginning, God created heaven and earth.',
          ),
        );

        final router = createAppRouter(initialLocation: AppRoutes.library);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        router.push(AppRoutes.notes);
        await pumpFrames(tester);
        expect(find.byType(BibleNotesScreen), findsOneWidget);
        expect(find.textContaining('Genesis 1:1'), findsWidgets);
        expect(find.textContaining('John 3:16'), findsNothing);

        // Open Genesis 1:1 on BiblePassageScreen
        await tester.tap(find.textContaining('Genesis 1:1').first);
        await pumpFrames(tester);
        expect(find.byType(BiblePassageScreen), findsOneWidget);

        // Simulate user saving a new favorite while inside BiblePassageScreen
        final john = catholicBooksByAbbrev['JHN']!;
        await testDb.saveFavorite(
          FavoritePassagesCompanion.insert(
            bookNumber: john.bookNumber,
            bookName: john.bookName,
            chapter: 3,
            startVerse: 16,
            endVerse: 16,
            textPreview: 'For God so loved the world.',
          ),
        );

        // Press Back -> BibleNotesScreen must reload and display John 3:16!
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(BibleNotesScreen), findsOneWidget);
        expect(find.textContaining('John 3:16'), findsWidgets);
      },
    );

    testWidgets(
      'MissalTab verse selection and LibraryReaderScreen paragraph selection clear on Back instead of exiting',
      (tester) async {
        PrayerDatabase.mockSettings = UserSettings(missalReadingsOnly: true);
        UserSettingsController.instance.resetForTesting();
        await tester.runAsync(() => testDb.getReadings('feast_annunciation'));

        // 1. MissalTab on root HomeScreen (date with seeded Mass readings)
        final router = createAppRouter(
          initialLocation: '/missal?date=2026-03-25',
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        for (var i = 0; i < 60; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
          await tester.pump();
          final readingVerses = find.descendant(
            of: find.byType(MassReadingCard),
            matching: find.byType(BibleVerseRow),
          );
          if (readingVerses.evaluate().isNotEmpty &&
              find.text('Loading scripture...').evaluate().isEmpty) {
            break;
          }
        }

        // Root Missal with no selection allows exit
        expect(findHomePopScope(tester).canPop, isTrue);

        final readingVerses = find.descendant(
          of: find.byType(MassReadingCard).first,
          matching: find.byType(BibleVerseRow),
        );
        expect(readingVerses, findsWidgets);
        await tester.ensureVisible(readingVerses.first);
        await pumpFrames(tester);
        await tester.longPress(readingVerses.first);
        await pumpFrames(tester);
        expect(find.byType(ReaderSelectionActionBar), findsOneWidget);
        expect(findHomePopScope(tester).canPop, isFalse);

        // Back clears Missal selection instead of exiting app
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(ReaderSelectionActionBar), findsNothing);
        expect(findHomePopScope(tester).canPop, isTrue);

        // 2. LibraryReaderScreen paragraph selection clears on Back
        final book = LibraryDatabase.findBookById('didache_lightfoot')!;
        await tester.runAsync(
          () => LibraryHelper.loadBookData(
            'assets/catechism/json/didache_lightfoot.json',
          ),
        );
        router.push(AppRoutes.libraryBookPath(book.id));
        await pumpFrames(tester);
        expect(find.byType(LibraryReaderScreen), findsOneWidget);

        final firstParagraph = find.textContaining('There are two ways').first;
        await tester.longPress(firstParagraph);
        await pumpFrames(tester);
        expect(find.byType(ReaderSelectionActionBar), findsOneWidget);

        // First Back clears selection and stays inside LibraryReaderScreen
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(ReaderSelectionActionBar), findsNothing);
        expect(find.byType(LibraryReaderScreen), findsOneWidget);

        // Select again -> open book-scoped Search -> Back returns cleanly with
        // selection cleared and PopScope unlocked (no Back-button deadlock).
        await tester.longPress(firstParagraph);
        await pumpFrames(tester);
        expect(find.byType(ReaderSelectionActionBar), findsOneWidget);

        await tester.tap(find.byIcon(Icons.search).last);
        await pumpFrames(tester);
        expect(find.byType(SearchScreen), findsOneWidget);

        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(SearchScreen), findsNothing);
        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(find.byType(ReaderSelectionActionBar), findsNothing);

        // Next Back pops LibraryReaderScreen cleanly
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(LibraryReaderScreen), findsNothing);
      },
    );

    testWidgets(
      'ExaminationOfConscienceScreen -> BiblePassageScreen -> Back preserves Examination screen',
      (tester) async {
        ExaminationDraftController.instance.resetForTesting();
        final router = createAppRouter(initialLocation: AppRoutes.examination);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);
        expect(find.byType(ExaminationOfConscienceScreen), findsOneWidget);

        // Open a Scripture citation from Examination using AppRoutes.openBiblePassageLink
        final examContext = tester.element(
          find.byType(ExaminationOfConscienceScreen),
        );
        AppRoutes.openBiblePassageLink(
          examContext,
          const BiblePassageLink(bookName: '1 John', chapter: 1, startVerse: 9),
        );
        await pumpFrames(tester);
        expect(find.byType(BiblePassageScreen), findsOneWidget);
        expect(
          router.routeInformationProvider.value.uri.toString(),
          '/bible/read/1-john/1?v=9',
        );

        // System Back returns directly to ExaminationOfConscienceScreen
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(ExaminationOfConscienceScreen), findsOneWidget);
        expect(find.byType(BiblePassageScreen), findsNothing);
      },
    );

    testWidgets(
      'BiblePassageScreen -> MissalDayScreen -> BiblePassageScreen unwinds step-by-step and deep-link AppBar Back falls back cleanly',
      (tester) async {
        // 1. Multi-step stack: /library -> BiblePassageScreen -> MissalDayScreen -> BiblePassageScreen
        final router = createAppRouter(initialLocation: AppRoutes.library);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await pumpFrames(tester);

        router.push('/bible/read/john/3?v=16');
        await pumpFrames(tester);
        expect(find.byType(BiblePassageScreen), findsOneWidget);

        router.push('/missal/view/2026-11-01');
        await pumpFrames(tester);
        expect(find.byType(MissalDayScreen), findsOneWidget);

        router.push('/bible/read/matthew/5?v=1');
        await pumpFrames(tester);
        expect(
          router.routeInformationProvider.value.uri.toString(),
          '/bible/read/matthew/5?v=1',
        );

        // Unwind step by step
        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(find.byType(MissalDayScreen), findsOneWidget);

        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(
          router.routeInformationProvider.value.uri.toString(),
          '/bible/read/john/3?v=16',
        );

        await tester.binding.handlePopRoute();
        await pumpFrames(tester);
        expect(router.routeInformationProvider.value.uri.path, '/library');

        // 2. AppBar Back button on deep-linked standalone screens
        for (final entry in <(String, String)>[
          ('/bible/read/john/3?v=16', '/bible'),
          ('/prayers/view/our_father', '/prayers'),
          ('/missal/view/2026-11-01', '/missal'),
        ]) {
          final deepRouter = createAppRouter(initialLocation: entry.$1);
          addTearDown(deepRouter.dispose);
          await tester.pumpWidget(MaterialApp.router(routerConfig: deepRouter));
          await pumpFrames(tester);

          await tester.tap(find.byIcon(Icons.arrow_back));
          await pumpFrames(tester);
          expect(deepRouter.routeInformationProvider.value.uri.path, entry.$2);
          expect(find.byType(HomeScreen), findsOneWidget);
        }
      },
    );
  });
}
