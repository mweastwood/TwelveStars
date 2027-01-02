import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/conscience/examination_models.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/main.dart';
import 'package:twelve_stars/widgets/anima_christi_sheet.dart';
import 'package:twelve_stars/widgets/conscience/examination_hub_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('flutter_app_fundamentals integration', () {
    testWidgets(
      'TwelveStarsApp wires DynamicThemeBuilder, FundamentalsTheme, and AppScrollBehavior',
      (tester) async {
        TwelveStarsApp.themeNotifier.value = AppThemeMode.marianBlue;

        await tester.pumpWidget(const TwelveStarsApp());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(DynamicThemeBuilder), findsOneWidget);
        final dynamicBuilder = tester.widget<DynamicThemeBuilder>(
          find.byType(DynamicThemeBuilder),
        );
        expect(dynamicBuilder.useDynamicColor, isFalse);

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

        // Switching to system theme enables dynamic color on DynamicThemeBuilder.
        TwelveStarsApp.themeNotifier.value = AppThemeMode.system;
        await tester.pump();
        final updatedBuilder = tester.widget<DynamicThemeBuilder>(
          find.byType(DynamicThemeBuilder),
        );
        expect(updatedBuilder.useDynamicColor, isTrue);
      },
    );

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
      'Custom-handle modal sheets disable Material showDragHandle under FundamentalsTheme',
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
                body: ElevatedButton(
                  onPressed: () => AnimaChristiSheet.show(
                    context,
                    prayer: prayer,
                    primaryLanguage: PrayerLanguage.english,
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
        expect(sheet.showDragHandle, isFalse);
      },
    );

    testWidgets(
      'AppSnackBar renders floating info and error surfaces under FundamentalsTheme',
      (tester) async {
        final theme = FundamentalsTheme.light(
          seedColor: const Color(0xFF1E3A8A),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => AppSnackBar.show(
                        context,
                        content: const Text('Saved to Favorites'),
                      ),
                      child: const Text('Info'),
                    ),
                    ElevatedButton(
                      onPressed: () => AppSnackBar.showError(
                        context,
                        clearExisting: true,
                        content: const Text('Failed to update'),
                      ),
                      child: const Text('Error'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Info'));
        await tester.pump();
        expect(find.text('Saved to Favorites'), findsOneWidget);

        await tester.tap(find.text('Error'));
        await tester.pump();
        expect(find.text('Failed to update'), findsOneWidget);
        final errorMaterial = tester.widget<Material>(
          find
              .ancestor(
                of: find.text('Failed to update'),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(errorMaterial.color, theme.colorScheme.errorContainer);
      },
    );
  });
}
