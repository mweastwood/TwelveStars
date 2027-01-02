import 'dart:ui' show PointerDeviceKind, Tristate;

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoAlertDialog, CupertinoIcons, CupertinoSlider, CupertinoSwitch;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/confirmation_discernment.dart';
import 'package:twelve_stars/logic/conscience/examination_models.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/liturgical_calendar.dart';
import 'package:twelve_stars/logic/novenas/novena_database.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/logic/search/recent_searches_store.dart';
import 'package:twelve_stars/logic/search/search_models.dart';
import 'package:twelve_stars/logic/time_helper.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/main.dart';
import 'package:twelve_stars/screens/home_screen.dart';
import 'package:twelve_stars/screens/novenas_screen.dart';
import 'package:twelve_stars/screens/search_screen.dart';
import 'package:twelve_stars/screens/settings_screen.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';
import 'package:twelve_stars/widgets/anima_christi_sheet.dart';
import 'package:twelve_stars/widgets/conscience/examination_hub_view.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_tournament_view.dart';
import 'package:twelve_stars/widgets/library/library_annotations_list_shell.dart';
import 'package:twelve_stars/widgets/prayers/devotions_speed_dial_fab.dart';
import 'package:twelve_stars/widgets/reader/bible_verse_modals.dart';
import 'package:twelve_stars/widgets/reader/reader_text_options_sheet.dart';
import 'package:twelve_stars/widgets/saint_card.dart';
import 'package:twelve_stars/widgets/saints/saints_sort_sheet.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

class _FailingUrlLauncherPlatform extends UrlLauncherPlatform {
  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('flutter_app_fundamentals integration', () {
    testWidgets(
      'TwelveStarsApp wires DynamicThemeBuilder across Marian Blue, Liturgical, and System modes',
      (tester) async {
        UserSettingsController.instance.resetForTesting();
        PrayerDatabase.mockSettings = UserSettings();
        addTearDown(() {
          TwelveStarsApp.themeNotifier.value = AppThemeMode.marianBlue;
          TimeHelper.setCustomTime(null);
          PrayerDatabase.mockSettings = null;
          UserSettingsController.instance.resetForTesting();
        });

        TimeHelper.setCustomTime(DateTime(2026, 7, 6, 12, 0));
        TwelveStarsApp.themeNotifier.value = AppThemeMode.marianBlue;

        await tester.pumpWidget(const TwelveStarsApp());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(DynamicThemeBuilder), findsOneWidget);
        final dynamicBuilder = tester.widget<DynamicThemeBuilder>(
          find.byType(DynamicThemeBuilder),
        );
        expect(dynamicBuilder.useDynamicColor, isFalse);
        expect(dynamicBuilder.seedColor, const Color(0xFF1E3A8A));

        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.debugShowCheckedModeBanner, isFalse);
        expect(app.scrollBehavior, isA<AppScrollBehavior>());
        expect(
          app.scrollBehavior!.dragDevices,
          isNot(contains(PointerDeviceKind.mouse)),
        );
        expect(app.theme?.extension<SemanticColors>(), isNotNull);
        expect(app.darkTheme?.extension<SemanticColors>(), isNotNull);
        expect(
          app.theme?.extension<FundamentalsStyle>()?.platformStyle,
          FundamentalsPlatformStyle.adaptive,
        );
        expect(
          app.darkTheme?.extension<FundamentalsStyle>()?.platformStyle,
          FundamentalsPlatformStyle.adaptive,
        );
        expect(app.theme?.cupertinoOverrideTheme, isNotNull);
        expect(app.darkTheme?.cupertinoOverrideTheme, isNotNull);
        expect(app.theme?.bottomSheetTheme.showDragHandle, isTrue);

        // Switching to liturgical mode resolves the seed color from LiturgicalCalendar.
        final expectedLiturgicalColor = LiturgicalCalendar.computeDay(
          TimeHelper.now(),
        ).colorWidget;
        TwelveStarsApp.themeNotifier.value = AppThemeMode.liturgical;
        await tester.pump();
        final liturgicalBuilder = tester.widget<DynamicThemeBuilder>(
          find.byType(DynamicThemeBuilder),
        );
        expect(liturgicalBuilder.useDynamicColor, isFalse);
        expect(liturgicalBuilder.seedColor, expectedLiturgicalColor);

        // Switching to system theme enables dynamic color on DynamicThemeBuilder.
        TwelveStarsApp.themeNotifier.value = AppThemeMode.system;
        await tester.pump();
        final systemBuilder = tester.widget<DynamicThemeBuilder>(
          find.byType(DynamicThemeBuilder),
        );
        expect(systemBuilder.useDynamicColor, isTrue);
      },
    );

    group('HomeScreen adaptive navigation', () {
      late BibleDatabase testDb;

      setUp(() async {
        testDb = BibleDatabase(NativeDatabase.memory());
        BibleDatabaseHelper.db = testDb;
        await testDb.ensurePopulated();
        PrayerDatabase.mockPrayers = const [];
        PrayerDatabase.mockSettings = null;
        PrayerDatabase.resetCache();
      });

      tearDown(() async {
        TimeHelper.setCustomTime(null);
        PrayerDatabase.mockPrayers = null;
        PrayerDatabase.mockSettings = null;
        PrayerDatabase.resetCache();
        UserSettingsController.instance.resetForTesting();
        BibleDatabaseHelper.db = null;
        await testDb.close();
      });

      testWidgets(
        'HomeScreen uses AdaptiveNavigationScaffold, AppNavigationDrawer, and strips rail-edge display cutout padding automatically on wide viewports',
        (tester) async {
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          // Compact viewport -> NavigationBar + AppNavigationDrawer with section headers.
          tester.view.physicalSize = const Size(400, 800);
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              theme: FundamentalsTheme.light(
                seedColor: const Color(0xFF1E3A8A),
              ),
              home: HomeScreen(initialDate: DateTime(2026, 7, 6)),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(find.byType(AdaptiveNavigationScaffold), findsOneWidget);
          expect(find.byType(NavigationBar), findsOneWidget);
          expect(find.byType(NavigationRail), findsNothing);

          final scaffoldState = tester.state<ScaffoldState>(
            find.byType(Scaffold).first,
          );
          scaffoldState.openDrawer();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(find.byType(AppNavigationDrawer), findsOneWidget);
          expect(find.byType(AppDrawerSectionHeader), findsNWidgets(2));
          expect(find.byKey(const Key('drawer_version_tile')), findsOneWidget);

          // Close drawer and verify wide landscape with display cutouts (LTR + RTL).
          Navigator.of(tester.element(find.byType(AppNavigationDrawer))).pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          tester.view.physicalSize = const Size(844, 390);
          await tester.pumpWidget(
            MaterialApp(
              theme: FundamentalsTheme.light(
                seedColor: const Color(0xFF1E3A8A),
              ),
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(844, 390),
                  padding: EdgeInsets.fromLTRB(59, 0, 59, 21),
                ),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(find.byType(NavigationRail), findsOneWidget);
          final ltrScaffold = tester.widget<AdaptiveNavigationScaffold>(
            find.byType(AdaptiveNavigationScaffold),
          );
          final ltrBodyPadding = MediaQuery.paddingOf(
            tester.element(find.byWidget(ltrScaffold.body)),
          );
          expect(ltrBodyPadding.left, 0.0);
          expect(ltrBodyPadding.right, 59.0);

          // RTL mirrors the rail-occupied edge to the right.
          await tester.pumpWidget(
            MaterialApp(
              theme: FundamentalsTheme.light(
                seedColor: const Color(0xFF1E3A8A),
              ),
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(844, 390),
                  padding: EdgeInsets.fromLTRB(59, 0, 59, 21),
                ),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: HomeScreen(initialDate: DateTime(2026, 7, 6)),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          final rtlScaffold = tester.widget<AdaptiveNavigationScaffold>(
            find.byType(AdaptiveNavigationScaffold),
          );
          final rtlBodyPadding = MediaQuery.paddingOf(
            tester.element(find.byWidget(rtlScaffold.body)),
          );
          expect(rtlBodyPadding.left, 59.0);
          expect(rtlBodyPadding.right, 0.0);
        },
      );

      testWidgets(
        'HomeScreen renders iOS Liquid Glass pill tab bar with Cupertino icons on TargetPlatform.iOS',
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
        (tester) async {
          tester.view.physicalSize = const Size(560, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            MaterialApp(
              theme: FundamentalsTheme.light(
                seedColor: const Color(0xFF1E3A8A),
              ),
              home: HomeScreen(initialDate: DateTime(2026, 7, 6)),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          final glassBar = find.byKey(const Key('cupertino_glass_tab_bar'));
          expect(glassBar, findsOneWidget);
          expect(find.byType(NavigationBar), findsNothing);
          expect(find.byIcon(CupertinoIcons.calendar_today), findsOneWidget);
          expect(find.byIcon(CupertinoIcons.heart), findsOneWidget);
          expect(find.byIcon(CupertinoIcons.book), findsOneWidget);
          expect(find.byIcon(CupertinoIcons.collections), findsOneWidget);

          // Switching to Prayers updates to filled heart icon.
          await tester.tap(
            find.descendant(of: glassBar, matching: find.text('Prayers')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byIcon(CupertinoIcons.heart_fill), findsOneWidget);
          expect(find.byIcon(CupertinoIcons.heart), findsNothing);

          // Switching to Bible updates to filled book icon and restores heart outline.
          await tester.tap(
            find.descendant(of: glassBar, matching: find.text('Bible')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byIcon(CupertinoIcons.book_fill), findsOneWidget);
          expect(find.byIcon(CupertinoIcons.book), findsNothing);
          expect(find.byIcon(CupertinoIcons.heart), findsOneWidget);

          // Switching to Library updates to filled collections icon.
          await tester.tap(
            find.descendant(of: glassBar, matching: find.text('Library')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byIcon(CupertinoIcons.collections_solid), findsOneWidget);
          expect(find.byIcon(CupertinoIcons.collections), findsNothing);
        },
      );
    });

    testWidgets(
      'ExaminationHubView uses ResponsiveScrollPadding on narrow and wide viewports',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        Widget buildHub() => MaterialApp(
          theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
          home: ExaminationHubView(
            draft: ExaminationDraft.empty,
            onStartGuide: (_) {},
            onSelectTimeSince: (_) {},
            onOpenConfessionGuide: () {},
            onRequestErase: () {},
          ),
        );

        await tester.pumpWidget(buildHub());
        await tester.pumpAndSettle();

        expect(find.byType(ResponsiveScrollPadding), findsOneWidget);
        final narrowListView = tester.widget<ListView>(find.byType(ListView));
        final narrowPadding = narrowListView.padding! as EdgeInsets;
        expect(narrowPadding.left, 16.0);
        expect(narrowPadding.right, 16.0);

        tester.view.physicalSize = const Size(1200, 800);
        await tester.pumpWidget(buildHub());
        await tester.pumpAndSettle();

        final wideListView = tester.widget<ListView>(find.byType(ListView));
        final widePadding = wideListView.padding! as EdgeInsets;
        expect(widePadding.left, (1200.0 - 688.0) / 2);
        expect(widePadding.right, widePadding.left);
      },
    );

    testWidgets(
      'Custom-handle and compact-header modal sheets disable Material showDragHandle under FundamentalsTheme',
      (tester) async {
        UserSettingsController.instance.resetForTesting();
        PrayerDatabase.mockSettings = UserSettings();
        addTearDown(() {
          PrayerDatabase.mockSettings = null;
          UserSettingsController.instance.resetForTesting();
        });

        final prayer = Prayer(
          prayerId: 'anima_christi',
          defaultTitle: 'Anima Christi',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => AnimaChristiSheet.show(
                        context,
                        prayer: prayer,
                        primaryLanguage: PrayerLanguage.english,
                      ),
                      child: const Text('Open Anima'),
                    ),
                    ElevatedButton(
                      onPressed: () => SaintsSortSheet.show(
                        context,
                        selectedOption: SaintSortOption.nameAsc,
                        onOptionSelected: (_) {},
                      ),
                      child: const Text('Open Sort'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Anima'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<BottomSheet>(find.byType(BottomSheet)).showDragHandle,
          isFalse,
        );
        Navigator.of(tester.element(find.byType(AnimaChristiSheet))).pop();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Sort'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<BottomSheet>(find.byType(BottomSheet)).showDragHandle,
          isFalse,
        );
      },
    );

    testWidgets(
      'WebsiteViewerScreen migrated AppSnackBar renders info and errorContainer toasts under FundamentalsTheme',
      (tester) async {
        final originalLauncher = UrlLauncherPlatform.instance;
        UrlLauncherPlatform.instance = _FailingUrlLauncherPlatform();
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async => null,
        );
        addTearDown(() {
          UrlLauncherPlatform.instance = originalLauncher;
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          );
        });

        final theme = FundamentalsTheme.light(
          seedColor: const Color(0xFF1E3A8A),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const WebsiteViewerScreen(
              title: 'Vatican Archive',
              url: 'https://www.vatican.va',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Trigger migrated AppSnackBar.show via Copy Link button on desktop fallback.
        await tester.tap(find.text('Copy Link'));
        await tester.pumpAndSettle();
        expect(find.text('URL copied to clipboard'), findsOneWidget);
        final infoMaterial = tester.widget<Material>(
          find
              .ancestor(
                of: find.text('URL copied to clipboard'),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(infoMaterial.color, theme.colorScheme.inverseSurface);

        // Trigger migrated AppSnackBar.showError via failed external browser launch.
        await tester.tap(find.text('Open in External Browser'));
        await tester.pumpAndSettle();
        expect(find.text('Could not open external browser'), findsOneWidget);
        final errorMaterial = tester.widget<Material>(
          find
              .ancestor(
                of: find.text('Could not open external browser'),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(errorMaterial.color, theme.colorScheme.errorContainer);
      },
    );

    testWidgets(
      'SettingsScreen hides System dynamic color on iOS and falls back persisted system setting cleanly',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        UserSettingsController.instance.resetForTesting();
        PrayerDatabase.mockSettings = UserSettings(appThemeModeCode: 'system');
        addTearDown(() {
          PrayerDatabase.mockSettings = null;
          UserSettingsController.instance.resetForTesting();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
            home: const SettingsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final themeTile = find.byKey(const Key('settings_theme_tile'));
        expect(
          find.descendant(of: themeTile, matching: find.text('System Theme')),
          findsNothing,
        );
        expect(
          find.descendant(of: themeTile, matching: find.text('Marian Blue')),
          findsWidgets,
        );

        await tester.tap(find.byKey(const Key('settings_theme_dropdown')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('settings_theme_option_system')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'SettingsScreen offers System dynamic color option on Android',
      variant: TargetPlatformVariant.only(TargetPlatform.android),
      (tester) async {
        UserSettingsController.instance.resetForTesting();
        PrayerDatabase.mockSettings = UserSettings(
          appThemeModeCode: 'marian_blue',
        );
        addTearDown(() {
          PrayerDatabase.mockSettings = null;
          UserSettingsController.instance.resetForTesting();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
            home: const SettingsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('settings_theme_dropdown')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('settings_theme_option_system')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'SearchScreen KeyboardDismissScope dismisses focus on background tap while preserving clear button taps',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        RecentSearchesStore.setTestOverride(const []);
        UserSettingsController.instance.resetForTesting();
        PrayerDatabase.mockSettings = UserSettings();
        addTearDown(() {
          RecentSearchesStore.setTestOverride(null);
          PrayerDatabase.mockSettings = null;
          UserSettingsController.instance.resetForTesting();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
            home: SearchScreen(
              autofocus: false,
              searchRunnerOverride:
                  ({
                    required String query,
                    SearchCorpus? corpusFilter,
                    SearchEra? eraFilter,
                    String? bookIdFilter,
                    SearchSortMode sortMode = SearchSortMode.relevance,
                    String activeBibleTranslation = 'cpdv',
                    String activePrayerLanguage = 'english',
                    String verseSystem = 'vulgate',
                    bool includePersonalNotes = true,
                  }) async => SearchResponse(query: query),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(KeyboardDismissScope), findsOneWidget);

        // Focus search field and verify interactive clear button still works.
        final searchField = find.byKey(const Key('unified_search_field'));
        await tester.tap(searchField);
        await tester.enterText(searchField, 'faith');
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pump();
        expect(FocusManager.instance.primaryFocus?.hasPrimaryFocus, isTrue);

        await tester.tap(find.byKey(const Key('unified_search_clear_button')));
        await tester.pump();
        expect(tester.widget<TextField>(searchField).controller?.text, isEmpty);

        // Tap outside on zero-query body background to dismiss keyboard focus.
        await tester.tapAt(const Offset(20, 400));
        await tester.pump();
        expect(
          FocusManager.instance.primaryFocus is FocusScopeNode ||
              FocusManager.instance.primaryFocus == null,
          isTrue,
        );
      },
    );

    testWidgets(
      'ConfirmationTournamentView uses adaptive back chevron on iOS and Material arrow on Android',
      variant: TargetPlatformVariant(const {
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
      (tester) async {
        const saintA = Saint(
          id: 'st_thomas',
          name: 'St. Thomas Aquinas',
          nationality: 'Italian',
          profession: 'Theologian',
        );
        const saintB = Saint(
          id: 'st_augustine',
          name: 'St. Augustine',
          nationality: 'Roman',
          profession: 'Bishop',
        );
        const seedA = TournamentSeed(
          seed: 1,
          saint: saintA,
          matchScore: 0.95,
          primaryHighlight: 'Theology',
        );
        const seedB = TournamentSeed(
          seed: 2,
          saint: saintB,
          matchScore: 0.91,
          primaryHighlight: 'Philosophy',
        );
        final tournament = TournamentState(
          initialSeeds: const [seedA, seedB],
          rounds: [
            [
              TournamentMatch(
                round: 0,
                matchIndex: 0,
                entrant1: seedA,
                entrant2: seedB,
              ),
            ],
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
            home: ConfirmationTournamentView(
              tournament: tournament,
              onSelectWinner: (_) {},
              onBackToHub: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final isCupertino =
            Theme.of(
              tester.element(find.byType(ConfirmationTournamentView)),
            ).platform ==
            TargetPlatform.iOS;
        if (isCupertino) {
          expect(find.byIcon(CupertinoIcons.back), findsOneWidget);
          expect(find.byIcon(Icons.arrow_back), findsNothing);
        } else {
          expect(find.byIcon(Icons.arrow_back), findsOneWidget);
          expect(find.byIcon(CupertinoIcons.back), findsNothing);
        }
      },
    );

    testWidgets(
      'showDeleteConfirmationDialog renders CupertinoAlertDialog and resolves confirm/cancel on iOS',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        bool? result;
        await tester.pumpWidget(
          MaterialApp(
            theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
            home: Scaffold(
              body: Builder(
                builder: (context) => FilledButton(
                  onPressed: () async {
                    result = await showDeleteConfirmationDialog(
                      context: context,
                      title: 'Delete Note?',
                      content: 'This removes the note permanently.',
                    );
                  },
                  child: const Text('Trigger Delete'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Trigger Delete'));
        await tester.pumpAndSettle();
        expect(find.byType(CupertinoAlertDialog), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(result, isFalse);

        await tester.tap(find.text('Trigger Delete'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(result, isTrue);
      },
    );

    testWidgets(
      'ReaderTextOptionsSheet renders glass AppBottomSheet and updates CupertinoSlider on iOS',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        double latestSize = 18.0;
        await tester.pumpWidget(
          MaterialApp(
            theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
            home: Scaffold(
              body: Builder(
                builder: (context) => FilledButton(
                  onPressed: () => ReaderTextOptionsSheet.show(
                    context,
                    fontSize: latestSize,
                    onFontSizeChanged: (v) => latestSize = v,
                  ),
                  child: const Text('Text Options'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Text Options'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('app_bottom_sheet_glass_surface')),
          findsOneWidget,
        );
        expect(find.byType(CupertinoSlider), findsOneWidget);
        expect(find.byType(Slider), findsNothing);
        expect(find.text('Font Size: 18 pt'), findsOneWidget);

        final sliderWidget = tester.widget<CupertinoSlider>(
          find.byType(CupertinoSlider),
        );
        final sliderBox = tester.getRect(find.byType(CupertinoSlider));
        final fraction =
            (sliderWidget.value - sliderWidget.min) /
            (sliderWidget.max - sliderWidget.min);
        final thumbCenter = Offset(
          sliderBox.left + 16 + fraction * (sliderBox.width - 32),
          sliderBox.center.dy,
        );
        await tester.dragFrom(thumbCenter, const Offset(120, 0));
        await tester.pumpAndSettle();

        expect(latestSize, greaterThan(18.0));
        expect(
          find.text('Font Size: ${latestSize.round()} pt'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'SettingsScreen renders and toggles CupertinoSwitch and WebsiteViewerScreen/SaintCard use Cupertino icons on iOS',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        UserSettingsController.instance.resetForTesting();
        PrayerDatabase.mockSettings = UserSettings(
          hapticsEnabled: true,
          rosaryReminderEnabled: false,
          novenaReminderEnabled: false,
        );
        addTearDown(() {
          PrayerDatabase.mockSettings = null;
          UserSettingsController.instance.resetForTesting();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
            home: const SettingsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        final hapticsTile = find.byKey(const Key('settings_haptics_tile'));
        await tester.scrollUntilVisible(hapticsTile, 400);
        final hapticsCupertinoSwitch = find.descendant(
          of: hapticsTile,
          matching: find.byType(CupertinoSwitch),
        );
        expect(hapticsCupertinoSwitch, findsOneWidget);
        expect(
          tester.widget<CupertinoSwitch>(hapticsCupertinoSwitch).value,
          isTrue,
        );
        await tester.tap(hapticsTile);
        await tester.pumpAndSettle();
        expect(
          tester.widget<CupertinoSwitch>(hapticsCupertinoSwitch).value,
          isFalse,
        );
        expect(PrayerDatabase.mockSettings!.hapticsEnabled, isFalse);

        final novenaSwitch = find.byKey(
          const Key('settings_novena_reminder_switch'),
        );
        await tester.scrollUntilVisible(novenaSwitch, 400);
        final novenaCupertinoSwitch = find.descendant(
          of: novenaSwitch,
          matching: find.byType(CupertinoSwitch),
        );
        expect(novenaCupertinoSwitch, findsOneWidget);
        expect(find.byType(Switch), findsNothing);
        expect(
          tester.widget<CupertinoSwitch>(novenaCupertinoSwitch).value,
          isFalse,
        );
        await tester.tap(novenaSwitch);
        await tester.pumpAndSettle();
        expect(
          tester.widget<CupertinoSwitch>(novenaCupertinoSwitch).value,
          isTrue,
        );
        expect(PrayerDatabase.mockSettings!.novenaReminderEnabled, isTrue);

        await tester.pumpWidget(
          MaterialApp(
            theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
            home: const WebsiteViewerScreen(
              title: 'Vatican Archive',
              url: 'https://www.vatican.va',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byIcon(CupertinoIcons.back), findsOneWidget);
        expect(find.byIcon(CupertinoIcons.ellipsis), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
            home: Scaffold(
              body: SaintCard(
                saint: const Saint(
                  id: 'st-joseph',
                  name: 'St. Joseph',
                  feastDay: 'March 19',
                  profession: 'Carpenter',
                  nationality: 'Israel',
                  patronage: 'Fathers and workers',
                ),
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byIcon(CupertinoIcons.forward), findsOneWidget);
        expect(find.byIcon(Icons.chevron_right), findsNothing);
      },
    );

    testWidgets(
      'DevotionsSpeedDialFab renders iOS Liquid Glass AppGlassSurface action pills and SettingsScreen uses v0.3.0 primitives',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        final dialKey = GlobalKey<DevotionsSpeedDialFabState>();
        await tester.pumpWidget(
          MaterialApp(
            theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
            home: Scaffold(
              floatingActionButton: DevotionsSpeedDialFab(
                key: dialKey,
                onOpenRosary: () {},
                onOpenNovenas: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AppSpeedDialFab), findsOneWidget);
        expect(dialKey.currentState!.isExpanded, isFalse);

        await tester.tap(find.byKey(const Key('devotions_speed_dial_fab')));
        await tester.pumpAndSettle();

        expect(dialKey.currentState!.isExpanded, isTrue);
        expect(
          find.descendant(
            of: find.byType(AppSpeedDialFab),
            matching: find.byType(AppGlassSurface),
          ),
          findsNWidgets(2),
        );
        expect(dialKey.currentState!.collapse(), isTrue);
        await tester.pumpAndSettle();
        expect(dialKey.currentState!.isExpanded, isFalse);

        UserSettingsController.instance.resetForTesting();
        PrayerDatabase.mockSettings = UserSettings();
        addTearDown(() {
          PrayerDatabase.mockSettings = null;
          UserSettingsController.instance.resetForTesting();
        });
        await tester.pumpWidget(
          MaterialApp(
            theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
            home: const SettingsScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(SettingsSectionHeader), findsWidgets);
        expect(find.byType(SettingsSwitchTile), findsWidgets);
      },
    );

    testWidgets(
      'DevotionsSpeedDialFab supports PopScope back-to-collapse, semantics, and live NovenaTrackerController badge reactivity',
      (tester) async {
        NovenaTrackerController.instance.resetForTesting();
        addTearDown(() {
          NovenaTrackerController.instance.resetForTesting();
        });

        final semantics = tester.ensureSemantics();
        try {
          final dialKey = GlobalKey<DevotionsSpeedDialFabState>();
          await tester.pumpWidget(
            MaterialApp(
              theme: FundamentalsTheme.light(
                seedColor: const Color(0xFF1E3A8A),
              ),
              home: Scaffold(
                floatingActionButton: DevotionsSpeedDialFab(
                  key: dialKey,
                  registerPopScope: true,
                  onOpenRosary: () {},
                  onOpenNovenas: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Initially no active novenas: no active dot, collapsed semantics.
          expect(
            find.byKey(const Key('devotions_fab_active_dot')),
            findsNothing,
          );
          expect(find.bySemanticsLabel('Devotions'), findsWidgets);

          // Push an active novena live into NovenaTrackerController.
          final now = DateTime(2026, 7, 6);
          NovenaTrackerController.instance.trackers.value = {
            'st_joseph': NovenaProgress(
              novenaId: 'st_joseph',
              intention: 'For peace',
              completedDays: const {1, 2},
              currentDay: 3,
              startedAt: now,
              updatedAt: now,
            ),
          };
          await tester.pump();

          expect(
            find.byKey(const Key('devotions_fab_active_dot')),
            findsOneWidget,
          );
          expect(
            find.bySemanticsLabel('Devotions, 1 active novenas'),
            findsOneWidget,
          );

          // Expand the speed dial and verify expanded semantics + active badge.
          await tester.tap(find.byKey(const Key('devotions_speed_dial_fab')));
          await tester.pumpAndSettle();

          expect(dialKey.currentState!.isExpanded, isTrue);
          expect(find.text('1 active'), findsOneWidget);
          expect(find.bySemanticsLabel('Close devotions menu'), findsWidgets);
          final expandedNode = tester.getSemantics(
            find.byKey(const Key('devotions_speed_dial_fab')),
          );
          expect(
            expandedNode.getSemanticsData().flagsCollection.isExpanded,
            Tristate.isTrue,
          );

          // System back press via PopScope collapses the speed dial instead of popping route.
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();

          expect(dialKey.currentState!.isExpanded, isFalse);
          expect(find.byType(DevotionsSpeedDialFab), findsOneWidget);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'SettingsScreen exposes SettingsSectionHeader header semantics and UserSettingsController syncs AppHaptics.enabled',
      (tester) async {
        UserSettingsController.instance.resetForTesting();
        PrayerDatabase.mockSettings = UserSettings(hapticsEnabled: true);
        addTearDown(() {
          PrayerDatabase.mockSettings = null;
          UserSettingsController.instance.resetForTesting();
        });

        expect(AppHaptics.enabled, isTrue);

        await UserSettingsController.instance.mutate(
          (s) => s.hapticsEnabled = false,
        );
        expect(AppHaptics.enabled, isFalse);

        await UserSettingsController.instance.update(
          UserSettings(hapticsEnabled: true),
        );
        expect(AppHaptics.enabled, isTrue);

        await UserSettingsController.instance.mutate(
          (s) => s.hapticsEnabled = false,
        );
        expect(AppHaptics.enabled, isFalse);

        UserSettingsController.instance.resetForTesting();
        expect(AppHaptics.enabled, isTrue);

        PrayerDatabase.mockSettings = UserSettings(hapticsEnabled: true);
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            MaterialApp(
              theme: FundamentalsTheme.light(
                seedColor: const Color(0xFF1E3A8A),
              ),
              home: const SettingsScreen(),
            ),
          );
          await tester.pumpAndSettle();

          for (final headerTitle in ['Prayer Reminders', 'About']) {
            final headerFinder = find.text(headerTitle);
            await tester.scrollUntilVisible(headerFinder, 300);
            final node = tester.getSemantics(headerFinder);
            expect(node.getSemanticsData().flagsCollection.isHeader, isTrue);
          }
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'NovenasScreen retries via AppErrorState.onRetry and toggles reminder SettingsSwitchTile',
      (tester) async {
        final testDb = BibleDatabase(NativeDatabase.memory());
        BibleDatabaseHelper.db = testDb;
        UserSettingsController.instance.resetForTesting();
        NovenaTrackerController.instance.resetForTesting();
        NovenaDatabase.resetCache();
        PrayerDatabase.mockSettings = UserSettings(
          novenaReminderEnabled: false,
        );
        // Simulate initial novenas catalog load failure.
        tester.binding.defaultBinaryMessenger.setMockMessageHandler(
          'flutter/assets',
          (message) async => null,
        );
        addTearDown(() async {
          tester.binding.defaultBinaryMessenger.setMockMessageHandler(
            'flutter/assets',
            null,
          );
          NovenaDatabase.resetCache();
          NovenaTrackerController.instance.resetForTesting();
          PrayerDatabase.mockSettings = null;
          UserSettingsController.instance.resetForTesting();
          BibleDatabaseHelper.db = null;
          await testDb.close();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
            home: NovenasScreen(referenceDate: DateTime(2026, 7, 6)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AppErrorState), findsOneWidget);
        expect(find.text('Could not load novenas.'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);

        // Provide mock novenas and tap Retry.
        NovenaDatabase.setMockNovenas(const [
          Novena(
            id: 'st_joseph',
            title: 'Novena to St. Joseph',
            subtitle: 'Patron of the Universal Church',
            category: NovenaCategory.saints,
            feastLabel: 'March 19',
            sourceLabel: 'Classic',
          ),
        ]);
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();

        expect(find.byType(AppErrorState), findsNothing);
        expect(find.byKey(const Key('novenas_hub_list')), findsOneWidget);

        // Open reminder bottom sheet and toggle SettingsSwitchTile.
        await tester.tap(find.byKey(const Key('novenas_reminder_chip')));
        await tester.pumpAndSettle();

        final reminderSwitch = find.byKey(
          const Key('novenas_reminder_sheet_switch'),
        );
        expect(reminderSwitch, findsOneWidget);
        expect(
          find.byKey(const Key('novenas_reminder_sheet_time_tile')),
          findsNothing,
        );

        await tester.tap(reminderSwitch);
        await tester.pumpAndSettle();

        expect(
          UserSettingsController.instance.value.novenaReminderEnabled,
          isTrue,
        );
        expect(
          find.byKey(const Key('novenas_reminder_sheet_time_tile')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'LibraryAnnotationsListShell attaches DraggableScrollableSheet scrollController during loading and empty states',
      (tester) async {
        ScrollController? capturedController;
        bool isLoading = true;

        Widget buildSheet() => MaterialApp(
          theme: FundamentalsTheme.light(seedColor: const Color(0xFF1E3A8A)),
          home: Scaffold(
            body: DraggableScrollableSheet(
              initialChildSize: 0.6,
              builder: (context, scrollController) {
                capturedController = scrollController;
                return LibraryAnnotationsListShell<String>(
                  catalog: const <LibraryBookItem>[],
                  scrollController: scrollController,
                  items: const <String>[],
                  isLoading: isLoading,
                  emptyIcon: Icons.bookmark_border,
                  emptyTitle: 'No saved bookmarks',
                  emptySubtitle: 'Bookmarks will appear here.',
                  documentIdOf: (s) => s,
                  itemBuilder: (context, item, catalog) => Text(item),
                );
              },
            ),
          ),
        );

        await tester.pumpWidget(buildSheet());
        await tester.pump();

        expect(find.byType(AppProgressIndicator), findsOneWidget);
        expect(capturedController, isNotNull);
        expect(capturedController!.hasClients, isTrue);

        isLoading = false;
        await tester.pumpWidget(buildSheet());
        await tester.pump();

        expect(find.text('No saved bookmarks'), findsOneWidget);
        expect(capturedController!.hasClients, isTrue);
      },
    );
  });
}
