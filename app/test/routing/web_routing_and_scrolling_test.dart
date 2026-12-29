import 'dart:convert';
import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/confirmation_discernment.dart';
import 'package:twelve_stars/logic/conscience/examination_guide_data.dart';
import 'package:twelve_stars/logic/conscience/examination_models.dart';
import 'package:twelve_stars/logic/novenas/novena_database.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/logic/search/search_models.dart';
import 'package:twelve_stars/logic/time_helper.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/main.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/routing/web_url_sync.dart';
import 'package:twelve_stars/screens/confirmation_discernment_screen.dart';
import 'package:twelve_stars/screens/home_screen.dart';
import 'package:twelve_stars/screens/missal_tab.dart';
import 'package:twelve_stars/screens/novena_detail_screen.dart';
import 'package:twelve_stars/screens/search_screen.dart';
import 'package:twelve_stars/screens/settings_screen.dart';
import 'package:twelve_stars/screens/text_sources_screen.dart';
import 'package:twelve_stars/widgets/conscience/confession_guide_view.dart';
import 'package:twelve_stars/widgets/conscience/examination_hub_view.dart';
import 'package:twelve_stars/widgets/conscience/examination_questions_view.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_hub_view.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_tournament_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BibleDatabase db;

  setUp(() {
    db = BibleDatabase(NativeDatabase.memory());
    BibleDatabaseHelper.db = db;
    PrayerDatabase.mockPrayers = [
      Prayer(
        prayerId: 'our_father',
        category: 'Basic',
        defaultTitle: 'Our Father',
      ),
    ];
    PrayerDatabase.mockSettings = UserSettings();
    UserSettingsController.instance.resetForTesting();
    WebUrlSync.resetForTesting();
    HomeScreen.useWebHistoryOverrideForTesting = null;
  });

  tearDown(() async {
    PrayerDatabase.mockPrayers = null;
    PrayerDatabase.mockSettings = null;
    NovenaDatabase.resetCache();
    NovenaTrackerController.instance.resetForTesting();
    UserSettingsController.instance.resetForTesting();
    WebUrlSync.resetForTesting();
    HomeScreen.useWebHistoryOverrideForTesting = null;
    TimeHelper.setCustomTime(null);
    await db.close();
    BibleDatabaseHelper.db = null;
  });

  group('AppScrollBehavior & WebUrlSync unit tests', () {
    test('AppScrollBehavior enables mouse and trackpad drag scrolling', () {
      const behavior = AppScrollBehavior();
      expect(behavior.dragDevices, contains(PointerDeviceKind.mouse));
      expect(behavior.dragDevices, contains(PointerDeviceKind.trackpad));
      expect(behavior.dragDevices, contains(PointerDeviceKind.touch));
      expect(behavior.dragDevices, contains(PointerDeviceKind.stylus));
    });

    test(
      'WebUrlSync deduplicates consecutive URLs and validates path prefix',
      () {
        final synced = <String>[];
        WebUrlSync.onSyncForTesting = synced.add;

        WebUrlSync.replaceLocation('');
        WebUrlSync.replaceLocation('relative/path');
        WebUrlSync.replaceLocation('/bible/john/3');
        WebUrlSync.replaceLocation('/bible/john/3');
        WebUrlSync.replaceLocation('/bible/john/4');
        WebUrlSync.clearLastSynced();
        WebUrlSync.replaceLocation('/bible/john/4');

        expect(
          synced,
          equals(['/bible/john/3', '/bible/john/4', '/bible/john/4']),
        );
      },
    );

    test(
      'firebase.json no-cache header regex covers all top-level SPA routes',
      () {
        final raw = File('firebase.json').readAsStringSync();
        final jsonMap = jsonDecode(raw) as Map<String, dynamic>;
        final headers =
            (jsonMap['hosting'] as Map<String, dynamic>)['headers']
                as List<dynamic>;
        final regexEntry = headers.cast<Map<String, dynamic>>().firstWhere(
          (h) => h.containsKey('regex'),
        );
        final pattern = RegExp(regexEntry['regex'] as String);

        for (final path in const [
          '/',
          '/missal',
          '/prayers',
          '/prayers/novenas/st-jude/day/3',
          '/bible/john/3',
          '/notes',
          '/library/book/summa_theologiae',
          '/search',
          '/saints',
          '/examination',
          '/discernment',
          '/confirmation',
          '/settings',
          '/settings/sources',
        ]) {
          expect(
            pattern.hasMatch(path),
            isTrue,
            reason: 'firebase.json no-cache regex should match $path',
          );
        }
      },
    );
  });

  group('Web URL Routing & Redirects', () {
    testWidgets(
      '/settings/sources opens TextSourcesScreen and Settings tile pushes via GoRouter',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.settings);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);

        final tile = find.byKey(const Key('settings_text_sources_tile'));
        await tester.scrollUntilVisible(
          tile,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(tile);
        await tester.pumpAndSettle();

        expect(find.byType(TextSourcesScreen), findsOneWidget);
        expect(
          router.routeInformationProvider.value.uri.path,
          equals(AppRoutes.textSources),
        );
      },
    );

    testWidgets('/confirmation redirects cleanly to /discernment', (
      tester,
    ) async {
      final router = createAppRouter(
        initialLocation: AppRoutes.confirmationAlias,
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(ConfirmationDiscernmentScreen), findsOneWidget);
      expect(
        router.routeInformationProvider.value.uri.path,
        equals(AppRoutes.discernment),
      );
    });

    testWidgets(
      'unknown route redirects URL bar cleanly to /missal instead of staying on invalid URL',
      (tester) async {
        final router = createAppRouter(initialLocation: '/not-a-real-page');
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(
          router.routeInformationProvider.value.uri.path,
          equals(AppRoutes.missal),
        );
      },
    );

    testWidgets(
      '/prayers/novenas/:novenaId/day/:day renders NovenaWebDayScreen and rejects out-of-range days',
      (tester) async {
        const pmnNovena = Novena(
          id: 'st_jude_pmn',
          title: 'St. Jude Novena',
          subtitle: 'Patron of hopeless causes',
          category: NovenaCategory.saints,
          feastLabel: 'October 28',
          sourceLabel: 'Pray More Novenas',
          webUrl: 'https://www.praymorenovenas.com/st-jude-novena',
        );
        NovenaDatabase.setMockNovenas(const [pmnNovena]);

        final validRouter = createAppRouter(
          initialLocation: AppRoutes.novenaDayPath('st_jude_pmn', 3),
        );
        addTearDown(validRouter.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: validRouter));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(NovenaWebDayScreen), findsOneWidget);
        expect(
          find.byKey(const Key('novena_web_sticky_footer')),
          findsOneWidget,
        );
        expect(
          validRouter.routeInformationProvider.value.uri.path,
          equals('/prayers/novenas/st_jude_pmn/day/3'),
        );

        // Out-of-range day redirects cleanly back to the novena detail route.
        final badDayRouter = createAppRouter(
          initialLocation: '/prayers/novenas/st_jude_pmn/day/12',
        );
        addTearDown(badDayRouter.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: badDayRouter));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(NovenaDetailScreen), findsOneWidget);
        expect(
          badDayRouter.routeInformationProvider.value.uri.path,
          equals('/prayers/novenas/st_jude_pmn'),
        );
      },
    );

    testWidgets(
      'HomeScreen delegates tab back history to browser on Web while preserving Drawer PopScope',
      (tester) async {
        HomeScreen.useWebHistoryOverrideForTesting = true;
        final router = createAppRouter(initialLocation: AppRoutes.library);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        PopScope homePopScope() => tester.widget<PopScope>(
          find
              .descendant(
                of: find.byType(HomeScreen),
                matching: find.byWidgetPredicate((w) => w is PopScope),
              )
              .first,
        );

        // On Web, non-Missal tabs do NOT intercept PopScope so Browser Back works natively.
        expect(homePopScope().canPop, isTrue);

        // Opening the drawer still activates PopScope so back closes the drawer.
        final scaffoldState = tester.state<ScaffoldState>(
          find
              .descendant(
                of: find.byType(HomeScreen),
                matching: find.byType(Scaffold),
              )
              .first,
        );
        scaffoldState.openDrawer();
        await tester.pumpAndSettle();
        expect(homePopScope().canPop, isFalse);
      },
    );
  });

  group('Desktop Full-Width Scroll Viewports & PrimaryScrollController Safety', () {
    testWidgets(
      'ConfirmationHubView scrollable spans full 1440px width and scrolls from outer gutter',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            home: ConfirmationHubView(
              saintCount: 223,
              onStartQuiz: () {},
              onOpenQuoteReader: (_) {},
              onOpenBibleLink: (_) {},
              onOpenLibraryLink: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final scrollFinder = find.byKey(const Key('confirmation_hub_scroll'));
        expect(scrollFinder, findsOneWidget);
        final rect = tester.getRect(scrollFinder);
        expect(rect.width, equals(1440.0));

        // Dragging vertically from the far-left desktop margin (x = 40) must scroll!
        final scrollable = tester.state<ScrollableState>(
          find
              .descendant(of: scrollFinder, matching: find.byType(Scrollable))
              .first,
        );
        expect(scrollable.position.pixels, equals(0.0));
        await tester.dragFrom(const Offset(40, 500), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(scrollable.position.pixels, greaterThan(100.0));
      },
    );

    testWidgets(
      'ExaminationHubView, ExaminationQuestionsView, and ConfessionGuideView span full 1440px viewport',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1440, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const draft = ExaminationDraft.empty;
        final guide = ExaminationGuideData.guideById(draft.guideId);

        // 1. ExaminationHubView
        await tester.pumpWidget(
          MaterialApp(
            home: ExaminationHubView(
              draft: draft,
              onStartGuide: (_) {},
              onSelectTimeSince: (_) {},
              onOpenConfessionGuide: () {},
              onRequestErase: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(ListView).first).width,
          equals(1440.0),
        );

        // 2. ExaminationQuestionsView
        await tester.pumpWidget(
          MaterialApp(
            home: ExaminationQuestionsView(
              guide: guide,
              draft: draft,
              initialSectionIndex: 0,
              onSectionChanged: (_) {},
              onBackToHub: () {},
              onOpenConfessionGuide: () {},
              onOpenBibleLink: (_) {},
              onSetResponseStatus: (_, _) {},
              onAdjustResponseCount: (_, _) {},
              onSetResponseNote: (_, _) {},
              onAddCustomItem: (_, _) {},
              onRemoveCustomItem: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(ListView).first).width,
          equals(1440.0),
        );

        // 3. ConfessionGuideView
        await tester.pumpWidget(
          MaterialApp(
            home: ConfessionGuideView(
              draft: draft,
              onBackToHub: () {},
              onEditQuestions: () {},
              onSelectTimeSince: (_) {},
              onToggleItemConfessed: (_) {},
              onAddCustomItem: (_, _) {},
              onRemoveCustomItem: (_) {},
              onSetPenanceNote: (_) {},
              onCompleteAndErase: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(ListView).first).width,
          equals(1440.0),
        );
      },
    );

    testWidgets(
      'ConfirmationTournamentView renders side-by-side matchup scrollables without PrimaryScrollController conflict at 1200px',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1200, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const saintA = Saint(
          id: 'saint-a',
          name: 'St. Thomas Aquinas',
          nationality: 'Italian',
          profession: 'Dominican Friar & Doctor',
          feastDay: 'January 28',
          birthDate: '1225',
          deathDate: '1274',
          summary: 'Angelic Doctor of the Church.',
          categories: [SaintCategory.doctor],
        );
        const saintB = Saint(
          id: 'saint-b',
          name: 'St. Augustine of Hippo',
          nationality: 'North African',
          profession: 'Bishop & Doctor',
          feastDay: 'August 28',
          birthDate: '354',
          deathDate: '430',
          summary: 'Doctor of Grace.',
          categories: [SaintCategory.doctor],
        );

        final seeds = List.generate(
          16,
          (i) => TournamentSeed(
            seed: i + 1,
            saint: i.isEven ? saintA : saintB,
            matchScore: (100 - i) / 100.0,
            primaryHighlight: 'Theologian',
          ),
        );
        final state = TournamentState(
          initialSeeds: seeds,
          rounds: [
            [
              TournamentMatch(
                round: 0,
                matchIndex: 0,
                entrant1: seeds[0],
                entrant2: seeds[1],
              ),
            ],
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: ConfirmationTournamentView(
              tournament: state,
              onSelectWinner: (_) {},
              onBackToHub: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final scrollViews = tester
            .widgetList<SingleChildScrollView>(
              find.byType(SingleChildScrollView),
            )
            .where((s) => s.key is ValueKey<String>);
        expect(scrollViews.length, equals(2));
        for (final sv in scrollViews) {
          expect(sv.primary, isFalse);
        }
      },
    );
  });

  group('Live Browser URL Sync Integration', () {
    testWidgets('SearchScreen syncs query and corpus changes via WebUrlSync', (
      tester,
    ) async {
      final synced = <String>[];
      WebUrlSync.onSyncForTesting = synced.add;

      await tester.pumpWidget(
        MaterialApp(
          home: SearchScreen(
            searchRunnerOverride:
                ({
                  required query,
                  corpusFilter,
                  eraFilter,
                  bookIdFilter,
                  sortMode = SearchSortMode.relevance,
                  activeBibleTranslation = 'CPDV',
                  activePrayerLanguage = 'en',
                  verseSystem = 'vulgate',
                  includePersonalNotes = true,
                }) async => SearchResponse(
                  query: query,
                  results: const [],
                  countsByCorpus: const {SearchCorpus.bible: 2},
                ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'grace');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(synced, contains('/search?q=grace'));

      await tester.tap(find.byKey(const Key('search_corpus_bible_chip')));
      await tester.pumpAndSettle();

      expect(synced.last, equals('/search?q=grace&corpus=bible'));
    });

    testWidgets('MissalTab syncs date changes to /missal?date=YYYY-MM-DD', (
      tester,
    ) async {
      TimeHelper.setCustomTime(DateTime(2026, 3, 25));
      final synced = <String>[];
      WebUrlSync.onSyncForTesting = synced.add;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MissalTab(
              primaryLanguage: PrayerLanguage.english,
              compareLanguage: null,
              fontSize: 16,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Tap next-day chevron in MissalCalendarGrid
      final nextDayBtn = find.byTooltip('Next Day');
      expect(nextDayBtn, findsOneWidget);
      await tester.tap(nextDayBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(synced, contains('/missal?date=2026-03-26'));
    });
  });
}
