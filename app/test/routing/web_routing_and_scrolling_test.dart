import 'dart:convert';
import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/confirmation_discernment.dart';
import 'package:twelve_stars/logic/conscience/examination_draft_controller.dart';
import 'package:twelve_stars/logic/conscience/examination_guide_data.dart';
import 'package:twelve_stars/logic/conscience/examination_models.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/novenas/novena_database.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/logic/time_helper.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/main.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/routing/web_url_sync.dart';
import 'package:twelve_stars/screens/bible_tab.dart';
import 'package:twelve_stars/screens/confirmation_discernment_screen.dart';
import 'package:twelve_stars/screens/examination_of_conscience_screen.dart';
import 'package:twelve_stars/screens/home_screen.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/novena_detail_screen.dart';
import 'package:twelve_stars/screens/search_screen.dart';
import 'package:twelve_stars/screens/settings_screen.dart';
import 'package:twelve_stars/screens/text_sources_screen.dart';
import 'package:twelve_stars/screens/thematic_quote_browser_screen.dart';
import 'package:twelve_stars/widgets/conscience/confession_guide_view.dart';
import 'package:twelve_stars/widgets/conscience/examination_hub_view.dart';
import 'package:twelve_stars/widgets/conscience/examination_questions_view.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_hub_view.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_tournament_view.dart';
import 'package:twelve_stars/widgets/library/library_bookshelf_row.dart';
import 'package:twelve_stars/widgets/mouse_drag_scroll_configuration.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BibleDatabase db;

  setUpAll(() async {
    final baltimore = LibraryDatabase.findBookById('baltimore_catechism')!;
    final vol1 = baltimore.volumes!.firstWhere((v) => v.volumeKey == 'no1');
    final vol2 = baltimore.volumes!.firstWhere((v) => v.volumeKey == 'no2');
    await LibraryDatabase.loadBookData(vol1.assetPath);
    await LibraryDatabase.loadBookData(vol2.assetPath);
  });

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
    ExaminationDraftController.instance.resetForTesting();
    WebUrlSync.resetForTesting();
    HomeScreen.useWebHistoryOverrideForTesting = null;
  });

  tearDown(() async {
    PrayerDatabase.mockPrayers = null;
    PrayerDatabase.mockSettings = null;
    NovenaDatabase.resetCache();
    NovenaTrackerController.instance.resetForTesting();
    UserSettingsController.instance.resetForTesting();
    ExaminationDraftController.instance.resetForTesting();
    ThematicHelper.clearCache();
    WebUrlSync.resetForTesting();
    HomeScreen.useWebHistoryOverrideForTesting = null;
    TimeHelper.setCustomTime(null);
    await db.close();
    BibleDatabaseHelper.db = null;
  });

  group('ScrollBehavior, Text Selection Safety & Firebase SPA Config', () {
    test(
      'AppScrollBehavior excludes mouse globally while MouseDragScrollBehavior enables mouse drag locally',
      () {
        const globalBehavior = AppScrollBehavior();
        expect(
          globalBehavior.dragDevices,
          isNot(contains(PointerDeviceKind.mouse)),
        );
        expect(
          globalBehavior.dragDevices,
          contains(PointerDeviceKind.trackpad),
        );
        expect(globalBehavior.dragDevices, contains(PointerDeviceKind.touch));
        expect(globalBehavior.dragDevices, contains(PointerDeviceKind.stylus));

        const localBehavior = MouseDragScrollBehavior();
        expect(localBehavior.dragDevices, contains(PointerDeviceKind.mouse));
        expect(localBehavior.dragDevices, contains(PointerDeviceKind.trackpad));
        expect(localBehavior.dragDevices, contains(PointerDeviceKind.touch));
      },
    );

    testWidgets(
      'Global AppScrollBehavior preserves desktop mouse drag selection inside vertical SelectableText without hijacking scroll',
      (tester) async {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        TextSelection? lastSelection;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: TargetPlatform.linux),
            scrollBehavior: const AppScrollBehavior(),
            home: Scaffold(
              body: ListView(
                controller: controller,
                children: [
                  SelectableText(
                    'O Lord, open my lips, and my mouth shall declare your praise.\n'
                    'Glory be to the Father, and to the Son, and to the Holy Spirit.',
                    onSelectionChanged: (sel, _) => lastSelection = sel,
                  ),
                  const SizedBox(height: 1500),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final textRect = tester.getRect(find.byType(SelectableText));
        final gesture = await tester.startGesture(
          Offset(textRect.left + 12, textRect.top + 8),
          kind: PointerDeviceKind.mouse,
        );
        await gesture.moveTo(Offset(textRect.left + 120, textRect.top + 28));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(controller.offset, equals(0.0));
        expect(lastSelection, isNotNull);
        expect(lastSelection!.isCollapsed, isFalse);
      },
    );

    testWidgets(
      'LibraryBookshelfRow scopes MouseDragScrollConfiguration for desktop mouse drag',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            scrollBehavior: const AppScrollBehavior(),
            home: Scaffold(
              body: LibraryBookshelfRow(
                title: 'Patristics',
                icon: Icons.menu_book,
                countLabel: '8 works',
                children: List.generate(
                  10,
                  (i) =>
                      SizedBox(width: 90, height: 120, child: Text('Book $i')),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MouseDragScrollConfiguration), findsOneWidget);
        final scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        expect(scrollable.position.pixels, equals(0.0));

        final center = tester.getCenter(find.byType(SingleChildScrollView));
        final gesture = await tester.startGesture(
          center,
          kind: PointerDeviceKind.mouse,
        );
        await gesture.moveBy(const Offset(-180, 0));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(scrollable.position.pixels, greaterThan(50.0));
      },
    );

    test(
      'firebase.json no-cache header regex matches all top-level SPA routes and excludes static assets',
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

        for (final assetPath in const [
          '/main.dart.js',
          '/flutter.js',
          '/assets/novenas.json',
          '/marketing-assets/hero.png',
          '/canvaskit/canvaskit.wasm',
        ]) {
          expect(
            pattern.hasMatch(assetPath),
            isFalse,
            reason: 'firebase.json no-cache regex must NOT match $assetPath',
          );
        }
      },
    );
  });

  group('Web URL Routing, Redirects & NovenaWebDayScreen', () {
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
      '/prayers/novenas/:novenaId/day/:day handles valid web day checkoff, invalid days (0/12/abc), built-in classic fallback, and unknown novena',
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
        const classicNovena = Novena(
          id: 'classic_mercy',
          title: 'Divine Mercy Novena',
          subtitle: 'Built-in classic',
          category: NovenaCategory.feasts,
          feastLabel: 'Divine Mercy Sunday',
          sourceLabel: 'Built-in',
        );
        NovenaDatabase.setMockNovenas(const [pmnNovena, classicNovena]);

        // 1. Valid PMN day route & tapping "Mark Day 3 Done" persists day 3 and returns to NovenaDetailScreen.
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
        await tester.tap(find.byKey(const Key('novena_web_mark_done_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          NovenaTrackerController
              .instance
              .trackers
              .value['st_jude_pmn']
              ?.completedDays,
          contains(3),
        );
        expect(find.byType(NovenaDetailScreen), findsOneWidget);

        // 2. Out-of-range / non-integer days (0, 12, abc) redirect back to detail route.
        for (final badPath in const [
          '/prayers/novenas/st_jude_pmn/day/0',
          '/prayers/novenas/st_jude_pmn/day/12',
          '/prayers/novenas/st_jude_pmn/day/abc',
        ]) {
          validRouter.go(badPath);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          expect(
            validRouter.routeInformationProvider.value.uri.path,
            equals('/prayers/novenas/st_jude_pmn'),
          );
        }

        // 3. Built-in classic novena (no webUrl) shows "Back to Novena".
        validRouter.go(AppRoutes.novenaDayPath('classic_mercy', 2));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Back to Novena'), findsOneWidget);

        // 4. Unknown novena ID shows "Back to Novenas".
        validRouter.go(AppRoutes.novenaDayPath('does_not_exist', 1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Back to Novenas'), findsOneWidget);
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

        expect(homePopScope().canPop, isTrue);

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
      'ConfirmationHubView scrollable spans full 1440px width, scrolls from gutter, and jump bar fits 320px @ 2.0x textScale',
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
        expect(tester.getRect(scrollFinder).width, equals(1440.0));

        final scrollable = tester.state<ScrollableState>(
          find
              .descendant(of: scrollFinder, matching: find.byType(Scrollable))
              .first,
        );
        expect(scrollable.position.pixels, equals(0.0));
        await tester.dragFrom(const Offset(40, 500), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(scrollable.position.pixels, greaterThan(100.0));

        // Narrow mobile viewport with 2.0x text scale must not overflow jump bar.
        await tester.binding.setSurfaceSize(const Size(320, 640));
        await tester.pumpWidget(
          MaterialApp(
            builder: (ctx, child) => MediaQuery(
              data: MediaQuery.of(
                ctx,
              ).copyWith(textScaler: const TextScaler.linear(2.0)),
              child: child!,
            ),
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
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('confirmation_jump_bar')), findsOneWidget);
      },
    );

    testWidgets(
      'ExaminationHubView, ExaminationQuestionsView, ConfessionGuideView, and Completion view span full 1440px viewport',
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

        // 4. ExaminationOfConscienceScreen Go in Peace completion stage
        await tester.pumpWidget(
          const MaterialApp(
            home: ExaminationOfConscienceScreen(
              initialStage: ExaminationStage.complete,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Go in Peace'), findsWidgets);
        expect(
          tester.getRect(find.byType(SingleChildScrollView).first).width,
          equals(1440.0),
        );
      },
    );

    testWidgets(
      'ConfirmationTournamentView renders side-by-side desktop Scrollbars without PrimaryScrollController conflict on TargetPlatform.linux',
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
            theme: ThemeData(platform: TargetPlatform.linux),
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

  group('GoRouter-Integrated Live Browser URL Sync', () {
    testWidgets(
      'MissalTab syncs date via Router.neglect and preserves URL across push/pop',
      (tester) async {
        TimeHelper.setCustomTime(DateTime(2026, 3, 25));
        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final nextDayBtn = find.byTooltip('Next Day');
        expect(nextDayBtn, findsOneWidget);
        await tester.tap(nextDayBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/missal?date=2026-03-26'),
        );

        // Pushing Settings and popping must restore /missal?date=2026-03-26 (NOT revert to /missal).
        router.push(AppRoutes.settings);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(SettingsScreen), findsOneWidget);

        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(SettingsScreen), findsNothing);
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/missal?date=2026-03-26'),
        );

        // Stepping back to Today clears ?date=.
        await tester.tap(find.byTooltip('Previous Day'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/missal'),
        );
      },
    );

    testWidgets(
      'SearchScreen syncs query & corpus through GoRouter while preserving underlying HomeScreen across push/pop and re-open',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        router.push(AppRoutes.search);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(SearchScreen), findsOneWidget);
        expect(router.canPop(), isTrue);

        await tester.enterText(find.byType(TextField).first, 'grace');
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 250));

        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/search?q=grace'),
        );
        // HomeScreen underneath must still be intact!
        expect(router.canPop(), isTrue);

        // Push a child screen (Settings) and pop: SearchScreen and /search?q=grace stay intact.
        router.push(AppRoutes.settings);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(SearchScreen), findsOneWidget);
        expect(router.canPop(), isTrue);
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/search?q=grace'),
        );

        // Pop back to HomeScreen, re-open Search, and type 'grace' again: URL MUST update (no stale dedup cache).
        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(HomeScreen), findsOneWidget);

        router.push(AppRoutes.search);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/search'),
        );

        await tester.enterText(find.byType(TextField).first, 'grace');
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/search?q=grace'),
        );
      },
    );

    testWidgets(
      'BibleTab preserves ?v= and &end= on deep links, updates on same-chapter verse jump, and clears ?v= when moving to another chapter',
      (tester) async {
        final router = createAppRouter(
          initialLocation: '/bible/john/3?v=16&end=18',
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/bible/john/3?v=16&end=18'),
        );

        final bibleState = tester.state<BibleTabState>(find.byType(BibleTab));
        final john = catholicBooks.firstWhere((b) => b.abbrev == 'JHN');

        // Same-chapter verse jump updates ?v= without needing a page turn.
        bibleState.navigateToChapter(john, 3, verse: 5);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/bible/john/3?v=5'),
        );

        // Navigating to chapter 4 clears ?v= cleanly.
        bibleState.navigateToChapter(john, 4);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/bible/john/4'),
        );

        // Push & pop preserves /bible/john/4.
        router.push(AppRoutes.settings);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/bible/john/4'),
        );
      },
    );

    testWidgets(
      'LibraryReaderScreen syncs sectionId on page turn and volume switch while keeping underlying route intact',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.library);
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        final baltimore = LibraryDatabase.findBookById('baltimore_catechism')!;
        final vol2 = baltimore.volumes!.firstWhere((v) => v.volumeKey == 'no2');

        router.push(
          AppRoutes.libraryBookPath(baltimore.id, volumeKey: 'no1'),
          extra: LibraryReaderRouteExtra(
            bookItem: baltimore,
            initialVolumeKey: 'no1',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(LibraryReaderScreen), findsOneWidget);
        expect(router.canPop(), isTrue);

        // Swipe to the second section via PageView inside LibraryReaderScreen.
        final pageViewFinder = find.descendant(
          of: find.byType(LibraryReaderScreen),
          matching: find.byType(PageView),
        );
        expect(pageViewFinder, findsOneWidget);
        final pageView = tester.widget<PageView>(pageViewFinder);
        pageView.controller!.jumpToPage(1);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        final uriAfterSwipe = router.routeInformationProvider.value.uri;
        expect(
          uriAfterSwipe.path,
          equals('/library/book/baltimore_catechism/no1'),
        );
        expect(uriAfterSwipe.queryParameters['section'], isNotNull);
        expect(uriAfterSwipe.queryParameters['section']!.isNotEmpty, isTrue);
        expect(router.canPop(), isTrue);

        // Switch volume via the edition selector bar -> URL must include new volume AND resolved ?section=.
        final vol2Chip = find.text(vol2.shortName);
        expect(vol2Chip, findsOneWidget);
        await tester.tap(vol2Chip);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final uriAfterVolSwitch = router.routeInformationProvider.value.uri;
        expect(
          uriAfterVolSwitch.path,
          equals('/library/book/baltimore_catechism/no2'),
        );
        expect(uriAfterVolSwitch.queryParameters['section'], isNotNull);
        expect(
          uriAfterVolSwitch.queryParameters['section']!.isNotEmpty,
          isTrue,
        );
        expect(router.canPop(), isTrue);
      },
    );

    testWidgets(
      'ThematicQuoteBrowserScreen does not sync URL when embedded, and syncs/restores curated stream URL when standalone',
      (tester) async {
        final synced = <String>[];
        WebUrlSync.onSyncForTesting = synced.add;

        final curated = [
          ThematicPassage(
            bookId: 'scripture',
            bookTitle: 'Acts of the Apostles',
            author: 'St. Luke',
            sectionId: 'acts_8',
            sectionTitle: 'Acts 8:17',
            itemIndex: 0,
            primaryTheme: 'sacraments',
            keyExcerpt:
                'Then they laid their hands on them and they received the Holy Spirit.',
            oneSentenceSummary: 'Laying on of hands in Confirmation.',
            fullText:
                'Then they laid their hands on them and they received the Holy Spirit.',
            bibleLink: const BiblePassageLink(
              bookName: 'Acts',
              chapter: 8,
              startVerse: 17,
            ),
          ),
        ];

        // 1. Embedded mode: switching themes must NOT trigger WebUrlSync.
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ThematicQuoteBrowserScreen(
                embedded: true,
                initialThemeId: 'sacraments',
                curatedPassages: curated,
                customStreamTitle: 'Confirmation Quotes',
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        await tester.tap(find.byKey(const Key('thematic_stream_selector')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('theme_picker_all_passages')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(synced, isEmpty);

        // 2. Standalone pushed mode syncs URL on theme change and restores curated theme URL when returning.
        final router = createAppRouter(initialLocation: AppRoutes.library);
        addTearDown(router.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        router.push(
          AppRoutes.libraryThemePath('sacraments'),
          extra: ThematicBrowserRouteExtra(
            curatedPassages: curated,
            customStreamTitle: 'Confirmation Quotes',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(ThematicQuoteBrowserScreen), findsOneWidget);
        expect(router.canPop(), isTrue);
        expect(
          router.routeInformationProvider.value.uri.path,
          equals('/library/themes/sacraments'),
        );

        // Switch away to All Passages -> URL updates to /library/themes/all while keeping HomeScreen underneath.
        await tester.tap(find.byKey(const Key('thematic_stream_selector')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.tap(find.byKey(const Key('theme_picker_all_passages')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          router.routeInformationProvider.value.uri.path,
          equals('/library/themes/all'),
        );
        expect(router.canPop(), isTrue);

        // Switch back to curated stream -> URL MUST restore to /library/themes/sacraments!
        await tester.tap(find.byKey(const Key('thematic_stream_selector')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.tap(find.byKey(const Key('theme_picker_curated_stream')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          router.routeInformationProvider.value.uri.path,
          equals('/library/themes/sacraments'),
        );
        expect(router.canPop(), isTrue);
      },
    );

    testWidgets(
      'router.push Future completes cleanly on pop after multiple ThematicQuoteBrowserScreen theme switches and LibraryReaderScreen page/volume switches',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.library);
        addTearDown(router.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        // 1. Push ThematicQuoteBrowserScreen, switch theme twice (2x router.replace), then pop.
        bool thematicCompleted = false;
        Object? thematicResult;
        final thematicFuture = router
            .push<Object?>(AppRoutes.libraryThemePath('sacraments'))
            .then((val) {
              thematicCompleted = true;
              thematicResult = val;
            });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        await tester.tap(find.byKey(const Key('thematic_stream_selector')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.tap(find.byKey(const Key('theme_picker_all_passages')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(thematicCompleted, isFalse);

        router.pop('thematic_done');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await thematicFuture;
        expect(thematicCompleted, isTrue);
        expect(thematicResult, equals('thematic_done'));

        // 2. Push LibraryReaderScreen, swipe section + switch volume (2x router.replace), then pop.
        final baltimore = LibraryDatabase.findBookById('baltimore_catechism')!;
        final vol2 = baltimore.volumes!.firstWhere((v) => v.volumeKey == 'no2');
        bool readerCompleted = false;
        Object? readerResult;
        final readerFuture = router
            .push<Object?>(
              AppRoutes.libraryBookPath(baltimore.id, volumeKey: 'no1'),
              extra: LibraryReaderRouteExtra(
                bookItem: baltimore,
                initialVolumeKey: 'no1',
              ),
            )
            .then((val) {
              readerCompleted = true;
              readerResult = val;
            });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final pageView = tester.widget<PageView>(
          find.descendant(
            of: find.byType(LibraryReaderScreen),
            matching: find.byType(PageView),
          ),
        );
        pageView.controller!.jumpToPage(1);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        await tester.tap(find.text(vol2.shortName));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(readerCompleted, isFalse);

        router.pop('reader_done');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await readerFuture;
        expect(readerCompleted, isTrue);
        expect(readerResult, equals('reader_done'));
      },
    );

    testWidgets(
      'SearchScreen continued typing during debounced router.replace is never overwritten by didUpdateWidget echo',
      (tester) async {
        final router = createAppRouter(initialLocation: AppRoutes.missal);
        addTearDown(router.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        router.push(AppRoutes.search);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        final textFieldFinder = find.byType(TextField).first;
        await tester.enterText(textFieldFinder, 'grace');
        // Advance just enough for the 180ms debounce to fire router.replace('/search?q=grace'),
        // then immediately type 'graces' before settling.
        await tester.pump(const Duration(milliseconds: 190));
        await tester.enterText(textFieldFinder, 'graces');
        await tester.pump();

        final controller = tester
            .widget<TextField>(textFieldFinder)
            .controller!;
        expect(controller.text, equals('graces'));

        await tester.pump(const Duration(milliseconds: 250));
        expect(controller.text, equals('graces'));
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/search?q=graces'),
        );
      },
    );

    testWidgets(
      'Cold deep link /library/book/:bookId for multi-volume series canonicalizes to /:volumeKey and preserves LibraryReaderScreen State on page turn',
      (tester) async {
        final router = createAppRouter(
          initialLocation: '/library/book/baltimore_catechism',
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(
          router.routeInformationProvider.value.uri.path,
          equals('/library/book/baltimore_catechism/no1'),
        );
        final stateBefore = tester.state(find.byType(LibraryReaderScreen));

        final pageView = tester.widget<PageView>(
          find.descendant(
            of: find.byType(LibraryReaderScreen),
            matching: find.byType(PageView),
          ),
        );
        pageView.controller!.jumpToPage(1);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        final stateAfter = tester.state(find.byType(LibraryReaderScreen));
        expect(identical(stateBefore, stateAfter), isTrue);
        expect(
          router.routeInformationProvider.value.uri.queryParameters['section'],
          isNotNull,
        );
      },
    );

    testWidgets(
      'BibleTab rapid consecutive chapter swipes do not snap backward and external navigation still works',
      (tester) async {
        final router = createAppRouter(initialLocation: '/bible/genesis/1');
        addTearDown(router.dispose);

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        final pageViewFinder = find.descendant(
          of: find.byType(BibleTab),
          matching: find.byType(PageView),
        );
        expect(pageViewFinder, findsOneWidget);
        final controller = tester.widget<PageView>(pageViewFinder).controller!;

        // Rapidly jump Genesis 1 -> Genesis 2 -> Genesis 3 before post-frame echoes settle.
        controller.jumpToPage(1);
        await tester.pump();
        controller.jumpToPage(2);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(controller.page?.round(), equals(2));
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/bible/genesis/3'),
        );

        // External navigation back to Genesis 1 (e.g., Browser Back) must still work cleanly.
        router.go('/bible/genesis/1');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(controller.page?.round(), equals(0));
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/bible/genesis/1'),
        );
      },
    );
  });
}
