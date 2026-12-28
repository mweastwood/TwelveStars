import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/psalm_response_service.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/search/search_models.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/logic/time_helper.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/logic/conscience/examination_draft_controller.dart';
import 'package:twelve_stars/screens/bible_notes_screen.dart';
import 'package:twelve_stars/screens/bible_passage_screen.dart';
import 'package:twelve_stars/screens/bible_tab.dart';
import 'package:twelve_stars/screens/confirmation_discernment_screen.dart';
import 'package:twelve_stars/screens/examination_of_conscience_screen.dart';
import 'package:twelve_stars/screens/home_screen.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/missal_tab.dart';
import 'package:twelve_stars/screens/rosary_screen.dart';
import 'package:twelve_stars/screens/saints_screen.dart';
import 'package:twelve_stars/screens/search_screen.dart';
import 'package:twelve_stars/screens/settings_screen.dart';
import 'package:twelve_stars/screens/thematic_quote_browser_screen.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';
import 'package:twelve_stars/widgets/bible_chapter_view.dart';

void main() {
  setUp(() {
    PrayerDatabase.mockPrayers = [
      Prayer(
        prayerId: 'our_father',
        category: 'Basic',
        defaultTitle: 'Our Father',
      ),
    ];
    PrayerDatabase.mockSettings = UserSettings();
    UserSettingsController.instance.resetForTesting();
  });

  tearDown(() {
    PrayerDatabase.mockPrayers = null;
    PrayerDatabase.mockSettings = null;
    UserSettingsController.instance.resetForTesting();
  });

  group('AppRoutes helpers', () {
    test('tabPath and tabIndexForPath map all 4 tabs', () {
      expect(AppRoutes.tabPath(0), '/missal');
      expect(AppRoutes.tabPath(1), '/prayers');
      expect(AppRoutes.tabPath(2), '/bible');
      expect(AppRoutes.tabPath(3), '/library');

      expect(AppRoutes.tabIndexForPath('/missal'), 0);
      expect(AppRoutes.tabIndexForPath('/prayers'), 1);
      expect(AppRoutes.tabIndexForPath('/bible'), 2);
      expect(AppRoutes.tabIndexForPath('/bible/john/3'), 2);
      expect(AppRoutes.tabIndexForPath('/library'), 3);
    });

    test('missalPath formats date query and parseDateQuery parses it', () {
      expect(AppRoutes.missalPath(), '/missal');
      expect(
        AppRoutes.missalPath(date: DateTime(2026, 11, 21)),
        '/missal?date=2026-11-21',
      );
      expect(AppRoutes.parseDateQuery('2026-11-21'), DateTime(2026, 11, 21));
      expect(AppRoutes.parseDateQuery('invalid'), isNull);
      expect(AppRoutes.parseDateQuery('2026-02-31'), isNull);
      expect(AppRoutes.parseDateQuery('2026-99-99'), isNull);
      expect(AppRoutes.parseDateQuery('2025-02-29'), isNull);
      expect(AppRoutes.parseDateQuery('2024-02-29'), DateTime(2024, 2, 29));
    });

    test('biblePath and findBibleBook resolve books by slug, USFM, or num', () {
      final john = AppRoutes.findBibleBook('john');
      expect(john, isNotNull);
      expect(john!.abbrev, 'JHN');
      expect(AppRoutes.findBibleBook('jhn')?.bookNumber, john.bookNumber);
      expect(
        AppRoutes.findBibleBook(john.bookNumber.toString())?.bookNumber,
        john.bookNumber,
      );
      expect(
        AppRoutes.biblePath(
          bookSlug: AppRoutes.bookSlug(john),
          chapter: 3,
          verse: 16,
        ),
        '/bible/john/3?v=16',
      );
      expect(
        AppRoutes.biblePath(
          bookSlug: AppRoutes.bookSlug(john),
          chapter: 3,
          verse: 16,
          endVerse: 18,
        ),
        '/bible/john/3?v=16&end=18',
      );
      expect(
        AppRoutes.biblePathForReading(
          const LectionaryReading(
            id: 1,
            readingKey: 'psalm_23',
            readingType: 'psalm',
            bookNumber: 21,
            bookName: 'Psalms',
            chapter: 23,
            verseRange: '1-6',
            citation: 'Psalm 23:1-6',
          ),
        ),
        '/bible/psalms/22?v=1&end=6',
      );
      expect(
        AppRoutes.findBibleBook('1-corinthians')?.bookNumber,
        catholicBooks
            .firstWhere((b) => b.bookName == '1 Corinthians')
            .bookNumber,
      );
    });

    test('libraryBookPath encodes volume and query parameters', () {
      expect(
        AppRoutes.libraryBookPath(
          'baltimore_catechism',
          volumeKey: 'vol1',
          sectionId: 'lesson_1',
          questionNumber: 4,
          itemIndex: 2,
        ),
        '/library/book/baltimore_catechism/vol1?section=lesson_1&q=4&item=2',
      );
      expect(
        AppRoutes.libraryBookPath(
          'augustine_confessions',
          volumeKey: 'book8',
          sectionId: 'sec_12',
          itemIndex: 0,
          subIndex: 2,
        ),
        '/library/book/augustine_confessions/book8?section=sec_12&item=0&sub=2',
      );
      expect(
        AppRoutes.libraryBookPath(
          'augustine_confessions',
          volumeKey: 'book8',
          sectionId: 'sec_12',
          itemIndex: 0,
          subIndex: 0,
        ),
        '/library/book/augustine_confessions/book8?section=sec_12&item=0&sub=0',
      );
      expect(
        AppRoutes.libraryThemePath('sacraments.eucharist'),
        '/library/themes/sacraments.eucharist',
      );
    });
  });

  group('createAppRouter navigation', () {
    testWidgets('root / redirects to /missal and renders HomeScreen', (
      tester,
    ) async {
      final router = createAppRouter(initialLocation: AppRoutes.root);
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.missal);
    });

    testWidgets('tapping navigation tabs updates the browser URL path', (
      tester,
    ) async {
      final router = createAppRouter(initialLocation: AppRoutes.missal);
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Prayers'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.prayers);

      await tester.tap(find.text('Library'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.library);
    });

    testWidgets(
      '/missal?date=2026-11-21 passes initialDate and updates mounted MissalTab',
      (tester) async {
        final router = createAppRouter(
          initialLocation: '/missal?date=2026-11-21',
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.byType(MissalTab), findsOneWidget);
        expect(find.textContaining('November 21, 2026'), findsOneWidget);

        router.go('/missal?date=2026-12-25');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.textContaining('December 25, 2026'), findsOneWidget);
      },
    );

    testWidgets('/bible/:book/:chapter?v=... opens BibleTab at target verse', (
      tester,
    ) async {
      final router = createAppRouter(
        initialLocation: '/bible/john/3?v=16&end=18',
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(BibleTab), findsOneWidget);
      final home = tester.widget<HomeScreen>(find.byType(HomeScreen));
      expect(home.selectedTab, 2);
      expect(home.initialBibleTarget?.book.abbrev, 'JHN');
      expect(home.initialBibleTarget?.chapter, 3);
      expect(home.initialBibleTarget?.verse, 16);
      expect(home.initialBibleTarget?.endVerse, 18);
    });

    testWidgets(
      'tapping MassReadingCard header in MissalTab jumps to reading in context in BibleTab and supports re-jumping after returning',
      (tester) async {
        TimeHelper.setCustomTime(DateTime(2026, 3, 25));
        final previousDb = BibleDatabaseHelper.db;
        final testDb = BibleDatabase(NativeDatabase.memory());
        BibleDatabaseHelper.db = testDb;
        SaintDatabase.mockSaints = const [];
        PsalmResponseService.setEmptyForTesting();
        PrayerDatabase.mockSettings = UserSettings(missalReadingsOnly: true);
        UserSettingsController.instance.resetForTesting();
        addTearDown(() async {
          TimeHelper.setCustomTime(null);
          BibleDatabaseHelper.db = previousDb;
          SaintDatabase.mockSaints = null;
          PsalmResponseService.clear();
          await testDb.close();
        });

        // Deterministically pre-seed the in-memory lectionary before mounting.
        await tester.runAsync(() => testDb.getReadings('feast_annunciation'));

        final router = createAppRouter(
          initialLocation: '/missal?date=2026-03-25',
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));

        Future<void> waitForMissalReadingsLoaded() async {
          for (var i = 0; i < 50; i++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump();
            if (find
                    .byKey(const ValueKey('open_in_bible_gospel'))
                    .evaluate()
                    .isNotEmpty &&
                find.byType(CircularProgressIndicator).evaluate().isEmpty &&
                find.text('Loading scripture...').evaluate().isEmpty) {
              break;
            }
          }
        }

        await waitForMissalReadingsLoaded();

        Future<void> tapGospelAndAssertBibleTarget() async {
          final jumpTarget = find.byKey(const ValueKey('open_in_bible_gospel'));
          expect(jumpTarget, findsOneWidget);
          await tester.ensureVisible(jumpTarget);
          await tester.pump();
          await tester.tap(jumpTarget);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          expect(find.byType(BibleTab), findsOneWidget);
          expect(
            router.routeInformationProvider.value.uri.toString(),
            '/bible/luke/1?v=26&end=38',
          );
          final home = tester.widget<HomeScreen>(find.byType(HomeScreen));
          expect(home.selectedTab, 2);
          expect(home.initialBibleTarget?.book.abbrev, 'LUK');
          expect(home.initialBibleTarget?.chapter, 1);
          expect(home.initialBibleTarget?.verse, 26);
          expect(home.initialBibleTarget?.endVerse, 38);

          final chapterViews = tester
              .widgetList<BibleChapterView>(find.byType(BibleChapterView))
              .where((view) => view.book.abbrev == 'LUK' && view.chapter == 1)
              .toList();
          expect(chapterViews, hasLength(1));
          final chapterView = chapterViews.single;
          expect(chapterView.scrollToVerse, 26);
          expect(chapterView.highlightStartVerse, 26);
          expect(chapterView.highlightEndVerse, 38);
        }

        await tapGospelAndAssertBibleTarget();

        // Return to Missal and jump to the same reading a second time.
        await tester.tap(find.text('Missal'));
        await tester.pump();
        await waitForMissalReadingsLoaded();

        await tapGospelAndAssertBibleTarget();
      },
    );

    testWidgets('/bible/notes and /notes render unified BibleNotesScreen', (
      tester,
    ) async {
      final router = createAppRouter(initialLocation: AppRoutes.bibleNotes);
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(BibleNotesScreen), findsOneWidget);
      expect(find.byKey(const Key('breadcrumb_bible')), findsOneWidget);

      router.go(AppRoutes.notes);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(BibleNotesScreen), findsOneWidget);
      expect(find.byKey(const Key('filter_bible_chip')), findsOneWidget);
      expect(find.byKey(const Key('filter_library_chip')), findsOneWidget);
      expect(find.byKey(const Key('breadcrumb_bible')), findsNothing);
      expect(find.byKey(const Key('breadcrumb_library')), findsNothing);

      router.go('${AppRoutes.notes}?tab=library');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(BibleNotesScreen), findsOneWidget);
      expect(find.byKey(const Key('breadcrumb_library')), findsOneWidget);
    });

    testWidgets(
      '/search renders unified SearchScreen with corpus & bookId params',
      (tester) async {
        final router = createAppRouter(
          initialLocation: AppRoutes.searchPath(corpus: SearchCorpus.library),
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.byType(SearchScreen), findsOneWidget);
        final libChip = tester.widget<FilterChip>(
          find.byKey(const Key('search_corpus_library_chip')),
        );
        expect(libChip.selected, isTrue);

        router.go(
          AppRoutes.searchPath(
            bookId: 'baltimore_catechism',
            bookTitle: 'Baltimore Catechism',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(SearchScreen), findsOneWidget);
        expect(find.byKey(const Key('search_book_scope_chip')), findsOneWidget);
      },
    );

    testWidgets(
      '/library/book/:bookId and /:volumeKey open LibraryReaderScreen, unknown redirects to /library, web book redirects to /library/web',
      (tester) async {
        final router = createAppRouter(
          initialLocation: '/library/book/baltimore_catechism/no1',
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        final reader = tester.widget<LibraryReaderScreen>(
          find.byType(LibraryReaderScreen),
        );
        expect(reader.bookItem.id, 'baltimore_catechism');
        expect(reader.initialVolumeKey, 'no1');

        router.go('/library/book/nonexistent_book');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutes.library,
        );
        expect(find.byType(HomeScreen), findsOneWidget);

        router.go('/library/book/ccc_usccb');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutes.libraryWeb,
        );
        expect(find.byType(WebsiteViewerScreen), findsOneWidget);
      },
    );

    testWidgets(
      '/library/themes redirects to all and handles encoded book:, pillar:, and %25 safely',
      (tester) async {
        final router = createAppRouter(
          initialLocation: AppRoutes.libraryThemes,
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(
          router.routeInformationProvider.value.uri.path,
          '/library/themes/all',
        );
        expect(find.byType(ThematicQuoteBrowserScreen), findsOneWidget);

        router.go(AppRoutes.libraryThemePath('book:didache_lightfoot'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          tester
              .widget<ThematicQuoteBrowserScreen>(
                find.byType(ThematicQuoteBrowserScreen),
              )
              .initialThemeId,
          equals('book:didache_lightfoot'),
        );

        router.go(AppRoutes.libraryThemePath('pillar:sacraments'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          tester
              .widget<ThematicQuoteBrowserScreen>(
                find.byType(ThematicQuoteBrowserScreen),
              )
              .initialThemeId,
          equals('pillar:sacraments'),
        );

        // Literal % encoded as %25 must NOT crash from double Uri.decodeComponent
        router.go('/library/themes/100%25');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);
        expect(find.byType(ThematicQuoteBrowserScreen), findsOneWidget);
        expect(
          tester
              .widget<ThematicQuoteBrowserScreen>(
                find.byType(ThematicQuoteBrowserScreen),
              )
              .initialThemeId,
          equals('100%'),
        );
      },
    );

    testWidgets(
      '/library/web renders WebsiteViewerScreen with valid url, forwards paragraph query, and redirects to /library when missing',
      (tester) async {
        final router = createAppRouter(
          initialLocation: AppRoutes.libraryWebPath(
            'https://www.vatican.va/archive/ENG0015/__P1K.HTM',
            title: 'Catechism of the Catholic Church (§ 552)',
            paragraph: '552',
          ),
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.byType(WebsiteViewerScreen), findsOneWidget);
        final viewer = tester.widget<WebsiteViewerScreen>(
          find.byType(WebsiteViewerScreen),
        );
        expect(viewer.scrollToParagraph, equals('552'));

        // Multi-document web series route redirects directly to the volume's official URL
        router.go(
          AppRoutes.libraryBookPath(
            'vatican_ii_documents',
            volumeKey: 'lumen_gentium',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(WebsiteViewerScreen), findsOneWidget);
        final v2Viewer = tester.widget<WebsiteViewerScreen>(
          find.byType(WebsiteViewerScreen),
        );
        expect(v2Viewer.url, contains('lumen-gentium_en.html'));
        expect(v2Viewer.title, contains('Lumen Gentium'));
        expect(v2Viewer.key, isNot(equals(viewer.key)));

        // Multi-document web book with book.webUrl == null redirects to first document (never LibraryReaderScreen)
        router.go(AppRoutes.libraryBookPath('modern_papal_encyclicals'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(WebsiteViewerScreen), findsOneWidget);
        expect(find.byType(LibraryReaderScreen), findsNothing);
        final encViewer = tester.widget<WebsiteViewerScreen>(
          find.byType(WebsiteViewerScreen),
        );
        expect(encViewer.url, startsWith('https://www.vatican.va/'));

        router.go(AppRoutes.libraryWeb);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutes.library,
        );
        expect(find.byType(HomeScreen), findsOneWidget);
      },
    );

    testWidgets('push and router.pop() transitions restore previous route', (
      tester,
    ) async {
      final router = createAppRouter(initialLocation: AppRoutes.missal);
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(HomeScreen), findsOneWidget);

      router.push(AppRoutes.settings);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(router.canPop(), isTrue);
      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        AppRoutes.settings,
      );

      router.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(router.canPop(), isFalse);
      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        AppRoutes.missal,
      );
    });

    testWidgets('deep links open standalone feature routes', (tester) async {
      final router = createAppRouter(initialLocation: AppRoutes.settings);
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(SettingsScreen), findsOneWidget);

      router.go(AppRoutes.saints);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(SaintsScreen), findsOneWidget);

      router.go(AppRoutes.discernment);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(ConfirmationDiscernmentScreen), findsOneWidget);

      ExaminationDraftController.skipPersistenceForTesting = true;
      ExaminationDraftController.instance.resetForTesting();
      addTearDown(() {
        ExaminationDraftController.skipPersistenceForTesting = false;
        ExaminationDraftController.instance.resetForTesting();
      });

      router.go(AppRoutes.examination);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(ExaminationOfConscienceScreen), findsOneWidget);

      router.go(AppRoutes.rosary);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(RosaryScreen), findsOneWidget);
    });

    testWidgets(
      'imperative push updates browser URL for pushed routes and pop restores it',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        router.push(AppRoutes.saints);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(SaintsScreen), findsOneWidget);
        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutes.saints,
        );

        router.push(AppRoutes.discernment);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(ConfirmationDiscernmentScreen), findsOneWidget);
        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutes.discernment,
        );

        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          router.routeInformationProvider.value.uri.path,
          AppRoutes.saints,
        );
      },
    );

    testWidgets('unknown route falls back to HomeScreen', (tester) async {
      final router = createAppRouter(initialLocation: '/does-not-exist');
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets(
      'Confirmation Hub and pushed Scripture swipe reader push BiblePassageScreen and pop cleanly back via GoRouter',
      (tester) async {
        final previousDb = BibleDatabaseHelper.db;
        final testDb = BibleDatabase(NativeDatabase.memory());
        BibleDatabaseHelper.db = testDb;
        ThematicHelper.mockPassages = const [];
        addTearDown(() async {
          ThematicHelper.mockPassages = null;
          BibleDatabaseHelper.db = previousDb;
          await testDb.close();
        });

        final router = createAppRouter(initialLocation: AppRoutes.discernment);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        expect(find.byType(ConfirmationDiscernmentScreen), findsOneWidget);

        final hubScrollable = find
            .descendant(
              of: find.byKey(const Key('confirmation_hub_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;

        // 1. Jump directly from Hub's "Read Isaiah 11:1–3 in Bible" button
        final isaiahBtn = find.byKey(
          const Key('confirmation_read_isaiah_button'),
        );
        await tester.scrollUntilVisible(
          isaiahBtn,
          250,
          scrollable: hubScrollable,
        );
        await tester.ensureVisible(isaiahBtn);
        await tester.tap(isaiahBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/bible/read/isaiah/11?v=1&end=3'),
        );
        expect(find.byType(BiblePassageScreen), findsOneWidget);

        // System Back returns cleanly to Confirmation Hub!
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(ConfirmationDiscernmentScreen), findsOneWidget);
        expect(find.byType(BiblePassageScreen), findsNothing);

        // 2. Push ThematicQuoteBrowserScreen via Featured Quote card, tap
        // "Read in Bible" on Isaiah 11:1–3, and verify Back unwinds step-by-step!
        final quoteCard = find.byKey(
          const Key('confirmation_featured_quote_card'),
        );
        await tester.scrollUntilVisible(
          quoteCard,
          250,
          scrollable: hubScrollable,
        );
        await tester.ensureVisible(quoteCard);
        await tester.tap(quoteCard);
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ThematicQuoteBrowserScreen), findsOneWidget);
        expect(find.text('Read in Bible'), findsOneWidget);
        await tester.tap(find.byKey(const Key('folio_read_context_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/bible/read/isaiah/11?v=1&end=3'),
        );
        expect(find.byType(BiblePassageScreen), findsOneWidget);

        // First Back pops BiblePassageScreen -> ThematicQuoteBrowserScreen
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(ThematicQuoteBrowserScreen), findsOneWidget);
        expect(find.byType(BiblePassageScreen), findsNothing);

        // Second Back pops ThematicQuoteBrowserScreen -> ConfirmationDiscernmentScreen
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(ConfirmationDiscernmentScreen), findsOneWidget);
        expect(find.byType(ThematicQuoteBrowserScreen), findsNothing);
      },
    );

    testWidgets(
      'Confirmation Hub Library deep links open offline LibraryReaderScreen and Vatican.va CCC WebsiteViewerScreen via GoRouter',
      (tester) async {
        final previousDb = BibleDatabaseHelper.db;
        final testDb = BibleDatabase(NativeDatabase.memory());
        BibleDatabaseHelper.db = testDb;
        ThematicHelper.mockPassages = const [];
        addTearDown(() async {
          ThematicHelper.mockPassages = null;
          BibleDatabaseHelper.db = previousDb;
          await testDb.close();
        });

        final router = createAppRouter(initialLocation: AppRoutes.discernment);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        final hubScrollable = find
            .descendant(
              of: find.byKey(const Key('confirmation_hub_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;

        // 1. Tap CCC Confirmation chip -> WebsiteViewerScreen at Vatican.va §1286
        final cccChip = find.byKey(
          const Key('confirmation_sacrament_book_ccc_confirmation'),
        );
        await tester.scrollUntilVisible(
          cccChip,
          250,
          scrollable: hubScrollable,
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

        // Pop back to Hub and open Aquinas Way 3 offline LibraryReaderScreen
        router.pop();
        await tester.pumpAndSettle();

        final way3Chip = find.byKey(
          const Key('confirmation_god_way_aquinas_contingency'),
        );
        await tester.scrollUntilVisible(
          way3Chip,
          250,
          scrollable: hubScrollable,
        );
        await tester.ensureVisible(way3Chip);
        await tester.tap(way3Chip);
        await tester.pumpAndSettle();

        final readSummaBtn = find.byKey(
          const Key('confirmation_god_read_aquinas_contingency'),
        );
        await tester.scrollUntilVisible(
          readSummaBtn,
          200,
          scrollable: hubScrollable,
        );
        await tester.ensureVisible(readSummaBtn);
        await tester.tap(readSummaBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        final reader = tester.widget<LibraryReaderScreen>(
          find.byType(LibraryReaderScreen),
        );
        expect(reader.bookItem.id, equals('summa_theologiae'));
        expect(reader.initialVolumeKey, equals('prima_pars'));
        expect(reader.initialSectionId, equals('q_2'));
        expect(reader.initialItemIndex, equals(32));
      },
    );
  });
}
