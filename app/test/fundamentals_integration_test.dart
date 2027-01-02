import 'dart:ui' show PointerDeviceKind;

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/conscience/examination_models.dart';
import 'package:twelve_stars/logic/liturgical_calendar.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/logic/time_helper.dart';
import 'package:twelve_stars/main.dart';
import 'package:twelve_stars/screens/home_screen.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';
import 'package:twelve_stars/widgets/anima_christi_sheet.dart';
import 'package:twelve_stars/widgets/conscience/examination_hub_view.dart';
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
        addTearDown(() {
          TwelveStarsApp.themeNotifier.value = AppThemeMode.marianBlue;
          TimeHelper.setCustomTime(null);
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
        await testDb.close();
      });

      testWidgets(
        'HomeScreen uses AdaptiveNavigationScaffold, AppNavigationDrawer, and avoids double horizontal SafeArea inset on wide cutout viewports',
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
          final ltrSafeArea = ltrScaffold.body as SafeArea;
          expect(ltrSafeArea.left, isFalse);
          expect(ltrSafeArea.right, isTrue);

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
          final rtlSafeArea = rtlScaffold.body as SafeArea;
          expect(rtlSafeArea.left, isTrue);
          expect(rtlSafeArea.right, isFalse);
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
  });
}
