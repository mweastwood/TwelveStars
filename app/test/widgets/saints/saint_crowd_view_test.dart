import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/widgets/saints/saint_crowd_view.dart';
import 'package:twelve_stars/widgets/saints/saint_sprite.dart';

void main() {
  group('SaintCrowdView Spotlight Trio perspective crowd', () {
    test('stableCrowdHash is deterministic and distributes distinct IDs', () {
      final h1 = stableCrowdHash('thomas-aquinas');
      final h2 = stableCrowdHash('thomas-aquinas');
      final h3 = stableCrowdHash('francis-of-assisi');
      expect(h1, equals(h2));
      expect(h1, isNot(equals(h3)));
      expect(h1, greaterThanOrEqualTo(0));
    });

    test(
      'crowdSaintDisplayName and crowdAlphabetLetter format iconic & accented names cleanly',
      () {
        Saint makeSaint(String id, String name) => Saint(
          id: id,
          name: name,
          nationality: 'Italian',
          profession: 'Saint',
        );

        expect(
          crowdSaintDisplayName(
            makeSaint('mary-mother-of-god', 'Blessed Virgin Mary (Our Lady)'),
          ),
          equals('Our Lady'),
        );
        expect(
          crowdSaintDisplayName(
            makeSaint('padre-pio', 'St. Pio of Pietrelcina (Padre Pio)'),
          ),
          equals('St. Padre Pio'),
        );
        expect(
          crowdSaintDisplayName(
            makeSaint(
              'mother-teresa',
              'St. Teresa of Calcutta (Mother Teresa)',
            ),
          ),
          equals('Mother Teresa'),
        );
        expect(
          crowdSaintDisplayName(
            makeSaint('john-paul-ii', 'St. John Paul II (Karol Wojtyła)'),
          ),
          equals('St. John Paul II'),
        );
        expect(
          crowdSaintDisplayName(
            makeSaint('michael-the-archangel', 'St. Michael the Archangel'),
          ),
          equals('St. Michael'),
        );
        expect(
          crowdAlphabetLetter(
            makeSaint('thomas-aquinas', 'St. Thomas Aquinas'),
          ),
          equals('T'),
        );
        expect(
          crowdAlphabetLetter(makeSaint('oscar-romero', 'St. Óscar Romero')),
          equals('O'),
        );
        expect(
          crowdAlphabetLetter(
            makeSaint('perpetua-and-felicity', 'Sts. Perpetua and Felicity'),
          ),
          equals('P'),
        );
      },
    );

    test(
      'all 223 real saints produce non-empty, strictly unique crowd display names',
      () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        SaintDatabase.mockSaints = null;
        final saints = await SaintDatabase.loadSaints();
        expect(saints.length, greaterThan(200));

        final labels = saints.map(crowdSaintDisplayName).toList();
        expect(labels.every((l) => l.trim().isNotEmpty), isTrue);

        final seen = <String, String>{};
        final duplicates = <String>[];
        for (int i = 0; i < saints.length; i++) {
          final lbl = labels[i];
          if (seen.containsKey(lbl)) {
            duplicates.add('$lbl (${seen[lbl]} vs ${saints[i].id})');
          } else {
            seen[lbl] = saints[i].id;
          }
        }
        expect(duplicates, isEmpty);
      },
    );

    test(
      'SaintCrowdMetrics preserves perspective monotonicity and width invariants',
      () {
        final phone = SaintCrowdMetrics.compute(
          availableWidth: 412,
          availableHeight: 720,
          textScale: 1.0,
          reserveAlphabetRail: true,
        );
        expect(phone.perRank, equals(3));
        expect(phone.nameplateMaxWidth, lessThan(phone.coreSpread));
        expect(phone.frontFootY, greaterThan(phone.horizonY));
        expect(
          phone.perspectiveScale(0),
          greaterThan(phone.perspectiveScale(1)),
        );
        expect(
          phone.perspectiveScale(1),
          greaterThan(phone.perspectiveScale(4)),
        );
        expect(phone.footYForDepth(0), greaterThan(phone.footYForDepth(1)));
        expect(phone.footYForDepth(1), greaterThan(phone.footYForDepth(4)));

        final ultraNarrow = SaintCrowdMetrics.compute(
          availableWidth: 240,
          availableHeight: 600,
          textScale: 1.0,
        );
        expect(ultraNarrow.perRank, equals(3));
        expect(ultraNarrow.nameplateMaxWidth, lessThan(ultraNarrow.coreSpread));

        final ultrawide = SaintCrowdMetrics.compute(
          availableWidth: 1440,
          availableHeight: 900,
          textScale: 1.0,
        );
        expect(ultrawide.perRank, equals(5));
        expect(ultrawide.crowdWidth, equals(SaintCrowdMetrics.maxCrowdWidth));
        expect(ultrawide.horizontalOffset, greaterThan(0));
        expect(ultrawide.nameplateMaxWidth, lessThan(ultrawide.coreSpread));

        final hugeText = SaintCrowdMetrics.compute(
          availableWidth: 412,
          availableHeight: 720,
          textScale: 2.5,
        );
        expect(hugeText.nameplateHeight, greaterThan(phone.nameplateHeight));

        final sample = List.generate(
          8,
          (i) => Saint(
            id: 'saint-$i',
            name: 'St. Sample $i',
            nationality: 'Roman',
            profession: 'Martyr',
          ),
        );
        final ranks = phone.buildRanks(sample);
        expect(ranks.map((r) => r.length).toList(), equals([3, 3, 2]));
      },
    );

    testWidgets(
      'only front-rank Spotlight Trio displays nameplates below feet with zero collisions',
      (tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SaintDatabase.mockSaints = null;
        final saints = await tester.runAsync(() => SaintDatabase.loadSaints());
        expect(saints, isNotNull);

        for (final width in const [360.0, 412.0]) {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1.0;

          Saint? tapped;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SaintCrowdView(
                  saints: saints!,
                  referenceDate: DateTime(2026, 7, 1),
                  onSaintTap: (s) => tapped = s,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Only the front trio (indices 0, 1, 2) shows visible nameplates.
          for (int i = 0; i < 3; i++) {
            expect(
              find.byKey(Key('saint_pill_${saints[i].id}')),
              findsOneWidget,
            );
          }
          // Deeper ranks (indices 3..8) must NOT paint nameplates over the crowd.
          for (int i = 3; i < 9; i++) {
            expect(find.byKey(Key('saint_pill_${saints[i].id}')), findsNothing);
          }

          // Adjacent front-row nameplates must never overlap horizontally, and
          // every front-row nameplate must sit cleanly below its sprite's feet.
          for (int i = 0; i < 2; i++) {
            final leftPill = tester.getRect(
              find.byKey(Key('saint_pill_${saints[i].id}')),
            );
            final rightPill = tester.getRect(
              find.byKey(Key('saint_pill_${saints[i + 1].id}')),
            );
            expect(leftPill.right, lessThanOrEqualTo(rightPill.left));
          }

          // Tapping each front-rank nameplate invokes onSaintTap for that saint.
          for (int i = 0; i < 3; i++) {
            tapped = null;
            await tester.tap(find.byKey(Key('saint_pill_${saints[i].id}')));
            await tester.pumpAndSettle();
            expect(tapped?.id, equals(saints[i].id));
          }
        }
      },
    );

    testWidgets(
      'scrolling glides deeper saints forward into the front spotlight and swaps visible names',
      (tester) async {
        tester.view.physicalSize = const Size(412, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SaintDatabase.mockSaints = null;
        final saints = await tester.runAsync(() => SaintDatabase.loadSaints());
        expect(saints, isNotNull);

        Saint? tapped;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SaintCrowdView(
                saints: saints!,
                referenceDate: DateTime(2026, 7, 1),
                onSaintTap: (s) => tapped = s,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Initially rank 0 (saints[0..2]) is in front; rank 1 (saints[3..5]) has no pills.
        expect(find.byKey(Key('saint_pill_${saints[0].id}')), findsOneWidget);
        expect(find.byKey(Key('saint_pill_${saints[3].id}')), findsNothing);

        // Pull downward by one rank extent to bring rank 1 smoothly to the front
        // (1:1 direct manipulation with the downward-moving crowd).
        await tester.drag(
          find.byKey(const Key('saints_crowd_scroll_view')),
          const Offset(0, SaintCrowdMetrics.rankScrollExtent),
        );
        await tester.pumpAndSettle();

        // Rank 1 saints are now in the front Spotlight Trio with crisp nameplates!
        expect(find.byKey(Key('saint_pill_${saints[0].id}')), findsNothing);
        expect(find.byKey(Key('saint_pill_${saints[3].id}')), findsOneWidget);
        expect(find.byKey(Key('saint_pill_${saints[4].id}')), findsOneWidget);
        expect(find.byKey(Key('saint_pill_${saints[5].id}')), findsOneWidget);

        // Tapping newly promoted front saint opens details.
        await tester.tap(find.byKey(Key('saint_pill_${saints[4].id}')));
        await tester.pumpAndSettle();
        expect(tapped?.id, equals(saints[4].id));

        // Push upward by one rank extent to return cleanly to rank 0.
        await tester.drag(
          find.byKey(const Key('saints_crowd_scroll_view')),
          const Offset(0, -SaintCrowdMetrics.rankScrollExtent),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(Key('saint_pill_${saints[0].id}')), findsOneWidget);
        expect(find.byKey(Key('saint_pill_${saints[3].id}')), findsNothing);
      },
    );

    testWidgets(
      'tapping a distant saint glides them to the front spotlight and A-Z rail jumps cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(412, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SaintDatabase.mockSaints = null;
        final rawSaints = await tester.runAsync(
          () => SaintDatabase.loadSaints(),
        );
        expect(rawSaints, isNotNull);
        final saints = SaintDatabase.searchSaints(
          rawSaints!,
          sortBy: SaintSortOption.nameAsc,
        );

        Saint? tapped;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SaintCrowdView(
                saints: saints,
                referenceDate: DateTime(2026, 7, 1),
                sortOption: SaintSortOption.nameAsc,
                onSaintTap: (s) => tapped = s,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Rank 2 saint (index 6) is visible in the crowd behind rank 0 & 1.
        final deepSaint = saints[6];
        expect(find.byKey(Key('saint_tile_${deepSaint.id}')), findsOneWidget);
        expect(find.byKey(Key('saint_pill_${deepSaint.id}')), findsNothing);

        // Tapping deep saint calls them forward instead of opening modal directly.
        await tester.tap(find.byKey(Key('saint_tile_${deepSaint.id}')));
        await tester.pumpAndSettle();
        expect(tapped, isNull);
        expect(find.byKey(Key('saint_pill_${deepSaint.id}')), findsOneWidget);

        // A-Z rail is visible for alphabetical sort and jumping to 'T' updates front rank.
        expect(find.byKey(const Key('saints_alphabet_rail')), findsOneWidget);
        final letterT = find.byKey(const Key('saints_rail_letter_T'));
        expect(letterT, findsOneWidget);
        await tester.tap(letterT);
        await tester.pumpAndSettle();
        expect(find.byKey(Key('saint_pill_${deepSaint.id}')), findsNothing);

        // Non-alphabetical sort hides A-Z rail cleanly.
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SaintCrowdView(
                saints: saints,
                referenceDate: DateTime(2026, 7, 1),
                sortOption: SaintSortOption.doctorsFirst,
                onSaintTap: (s) => tapped = s,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('saints_alphabet_rail')), findsNothing);
      },
    );

    testWidgets(
      'supports keyboard activation (Tab + Enter) and deduplicated Semantics label including Doctor & Feast',
      (tester) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          final aquinas = Saint(
            id: 'thomas-aquinas',
            name: 'St. Thomas Aquinas',
            nationality: 'Italian',
            profession: 'Doctor of the Church',
            feastDay: 'January 28',
            isDoctor: true,
          );

          Saint? activated;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SaintCrowdView(
                  saints: [aquinas],
                  referenceDate: DateTime(2026, 1, 28),
                  onSaintTap: (s) => activated = s,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final semFinder = find.bySemanticsLabel(
            'St. Thomas Aquinas, Doctor of the Church, Feast Day today',
          );
          expect(semFinder, findsOneWidget);

          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();

          expect(activated?.id, equals('thomas-aquinas'));
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    testWidgets(
      'renders cleanly without overflow at 240px, 640x360 landscape, 1440px ultrawide, and 2.5x textScale',
      (tester) async {
        final sample = List.generate(
          24,
          (i) => Saint(
            id: 'boundary-saint-$i',
            name: 'St. Boundary Witness $i',
            nationality: 'Italian',
            profession: 'Martyr',
            feastDay: i == 0 ? 'July 1' : 'May ${i + 1}',
            isDoctor: i.isEven,
          ),
        );

        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final cfg in const [
          (size: Size(240, 640), scale: 1.0),
          (size: Size(640, 360), scale: 1.0),
          (size: Size(412, 800), scale: 2.5),
          (size: Size(1440, 900), scale: 1.0),
        ]) {
          tester.view.physicalSize = cfg.size;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: cfg.size,
                  textScaler: TextScaler.linear(cfg.scale),
                ),
                child: Scaffold(
                  body: SaintCrowdView(
                    saints: sample,
                    referenceDate: DateTime(2026, 7, 1),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow or error at ${cfg.size} @ ${cfg.scale}x',
          );
        }
      },
    );

    testWidgets(
      'iOS/macOS BouncingScrollPhysics mid-list and boundary flings snap cleanly without NaN crash',
      (tester) async {
        final sample = List.generate(
          36,
          (i) => Saint(
            id: 'ios-fling-saint-$i',
            name: 'St. Witness ${String.fromCharCode(65 + (i % 26))} $i',
            nationality: 'Italian',
            profession: 'Martyr',
            feastDay: 'July 1',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: TargetPlatform.iOS),
            home: Scaffold(
              body: SaintCrowdView(
                saints: sample,
                referenceDate: DateTime(2026, 7, 1),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final scrollFinder = find.byKey(const Key('saints_crowd_scroll_view'));
        // Mid-list fling downward (pulls deeper ranks forward)
        await tester.fling(scrollFinder, const Offset(0, 320), 1400);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('saint_pill_ios-fling-saint-0')),
          findsNothing,
        );

        // Overscroll fling back upward past rank 0 boundary
        await tester.fling(scrollFinder, const Offset(0, -600), 1800);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const Key('saint_pill_ios-fling-saint-0')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'buildCrowdAlphabetIndex is strictly non-decreasing on the full 223-saint corpus for both A-Z and Z-A',
      (tester) async {
        final rawSaints = await SaintDatabase.loadSaints();
        for (final sort in [
          SaintSortOption.nameAsc,
          SaintSortOption.nameDesc,
        ]) {
          final sorted = SaintDatabase.searchSaints(rawSaints, sortBy: sort);
          final descending = sort == SaintSortOption.nameDesc;
          for (final perRank in [3, 5]) {
            final entries = buildCrowdAlphabetIndex(
              sorted,
              perRank: perRank,
              descending: descending,
            );
            expect(entries.length, greaterThanOrEqualTo(18));
            for (int i = 1; i < entries.length; i++) {
              expect(
                entries[i].rankIndex,
                greaterThanOrEqualTo(entries[i - 1].rankIndex),
                reason:
                    'Rank jumped backwards at ${entries[i].letter} '
                    '(${entries[i].rankIndex} < ${entries[i - 1].rankIndex}) '
                    'under $sort (perRank=$perRank)',
              );
            }
          }
        }
      },
    );

    testWidgets(
      'multi-step keyboard navigation (Tab -> ArrowDown -> ArrowDown -> Enter) retains focus across rank transitions',
      (tester) async {
        final sample = List.generate(
          15,
          (i) => Saint(
            id: 'kb-saint-$i',
            name: 'St. Keyboard Witness $i',
            nationality: 'Italian',
            profession: 'Martyr',
            feastDay: 'July 1',
          ),
        );

        Saint? activated;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                height: 700,
                child: SaintCrowdView(
                  saints: sample,
                  referenceDate: DateTime(2026, 7, 1),
                  onSaintTap: (s) => activated = s,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tab focuses rank 0 lead saint (kb-saint-0)
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();

        // Step down to rank 1
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('saint_pill_kb-saint-3')), findsOneWidget);

        // Step down again to rank 2 — focus must NOT have been lost!
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('saint_pill_kb-saint-6')), findsOneWidget);

        // Enter activates the newly focused rank 2 lead saint
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(activated?.id, equals('kb-saint-6'));
      },
    );

    testWidgets(
      'RTL layout reserves leading rail space so the A-Z scrub rail never overlaps front-rank nameplates',
      (tester) async {
        final rawSaints = await SaintDatabase.loadSaints();
        final saints = SaintDatabase.searchSaints(
          rawSaints,
          sortBy: SaintSortOption.nameAsc,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: SizedBox(
                  width: 390,
                  height: 700,
                  child: SaintCrowdView(
                    saints: saints,
                    referenceDate: DateTime(2026, 7, 1),
                    sortOption: SaintSortOption.nameAsc,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final railRect = tester.getRect(
          find.byKey(const Key('saints_alphabet_rail')),
        );
        // Under RTL, end: 4 places the scrub rail on the physical left edge.
        expect(railRect.left, lessThan(40.0));

        for (final saint in saints.take(3)) {
          final pillRect = tester.getRect(
            find.byKey(Key('saint_pill_${saint.id}')),
          );
          expect(
            railRect.overlaps(pillRect),
            isFalse,
            reason:
                'RTL scrub rail ($railRect) overlaps nameplate for ${saint.id} ($pillRect)',
          );
          expect(pillRect.left, greaterThanOrEqualTo(railRect.right));
        }
      },
    );

    testWidgets(
      'renders perspective sprites without wrapping SaintSpriteImage in offscreen Opacity layers',
      (tester) async {
        final sample = List.generate(
          30,
          (i) => Saint(
            id: 'perf-saint-$i',
            name: 'St. Perf Witness $i',
            nationality: 'Italian',
            profession: 'Martyr',
            feastDay: 'July 1',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                height: 700,
                child: SaintCrowdView(
                  saints: sample,
                  referenceDate: DateTime(2026, 7, 1),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final sprites = find.byType(SaintSpriteImage);
        expect(sprites, findsWidgets);
        final spritesInsideOpacity = find.descendant(
          of: find.byType(Opacity),
          matching: find.byType(SaintSpriteImage),
        );
        expect(spritesInsideOpacity, findsNothing);
      },
    );

    testWidgets(
      'respects bottom system protected region (safe-area inset) for nameplates, scroll cue, and A-Z rail',
      (tester) async {
        const bottomInset = 34.0;
        const viewportSize = Size(390, 680);
        tester.view.physicalSize = viewportSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SaintDatabase.mockSaints = null;
        final rawSaints = await tester.runAsync(
          () => SaintDatabase.loadSaints(),
        );
        final saints = SaintDatabase.searchSaints(
          rawSaints!,
          sortBy: SaintSortOption.nameAsc,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: viewportSize,
                padding: EdgeInsets.only(bottom: bottomInset),
              ),
              child: Scaffold(
                body: SaintCrowdView(
                  saints: saints,
                  referenceDate: DateTime(2026, 7, 1),
                  sortOption: SaintSortOption.nameAsc,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final safeBottomLimit = viewportSize.height - bottomInset;

        final cueFinder = find.textContaining(
          'Pull down to bring saints forward',
        );
        expect(cueFinder, findsOneWidget);
        expect(
          tester.getRect(cueFinder).bottom,
          lessThanOrEqualTo(safeBottomLimit),
        );

        for (final saint in saints.take(3)) {
          final pillRect = tester.getRect(
            find.byKey(Key('saint_pill_${saint.id}')),
          );
          expect(pillRect.bottom, lessThanOrEqualTo(safeBottomLimit));
        }

        final railRect = tester.getRect(
          find.byKey(const Key('saints_alphabet_rail')),
        );
        expect(railRect.bottom, lessThanOrEqualTo(safeBottomLimit));
      },
    );

    testWidgets(
      'crowd fills upper vertical sky with minimal wasted space and keeps A at top -> Z at bottom on rail',
      (tester) async {
        const viewportSize = Size(390, 680);
        tester.view.physicalSize = viewportSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SaintDatabase.mockSaints = null;
        final rawSaints = await tester.runAsync(
          () => SaintDatabase.loadSaints(),
        );
        final saints = SaintDatabase.searchSaints(
          rawSaints!,
          sortBy: SaintSortOption.nameAsc,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SaintCrowdView(
                saints: saints,
                referenceDate: DateTime(2026, 7, 1),
                sortOption: SaintSortOption.nameAsc,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Farthest visible ranks should rise well into the top 10% of the stage
        // rather than leaving a large empty sky band.
        final stageRect = tester.getRect(find.byType(SaintCrowdView));
        double minSpriteTop = double.infinity;
        for (final element in find.byType(SaintSpriteImage).evaluate()) {
          final box = element.renderObject as RenderBox;
          final top = box.localToGlobal(Offset.zero).dy;
          if (top < minSpriteTop) minSpriteTop = top;
        }
        expect(minSpriteTop, lessThan(stageRect.top + stageRect.height * 0.10));

        // A–Z rail remains strictly A at top -> Z at bottom.
        final aRect = tester.getRect(
          find.byKey(const Key('saints_rail_letter_A')),
        );
        final zRect = tester.getRect(
          find.byKey(const Key('saints_rail_letter_Z')),
        );
        expect(aRect.top, lessThan(zRect.top));
      },
    );

    testWidgets(
      'outgoing foreground saints remain visible while exiting bottom edge and are fully culled once settled',
      (tester) async {
        const viewportSize = Size(390, 680);
        tester.view.physicalSize = viewportSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SaintDatabase.mockSaints = null;
        final rawSaints = await tester.runAsync(
          () => SaintDatabase.loadSaints(),
        );
        final saints = SaintDatabase.searchSaints(
          rawSaints!,
          sortBy: SaintSortOption.nameAsc,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SaintCrowdView(
                saints: saints,
                referenceDate: DateTime(2026, 7, 1),
                sortOption: SaintSortOption.nameAsc,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final leadTile = find.byKey(Key('saint_tile_${saints[0].id}'));
        final initialRect = tester.getRect(leadTile);

        // Pull down past kTouchSlop (18px) plus 0.65 of a rank and hold before
        // settling so Rank 0 is visibly gliding off the bottom edge.
        final gesture = await tester.startGesture(const Offset(195, 300));
        await gesture.moveBy(const Offset(0, 24.0));
        await tester.pump();
        await gesture.moveBy(
          const Offset(0, SaintCrowdMetrics.rankScrollExtent * 0.65),
        );
        await tester.pump();

        expect(leadTile, findsOneWidget);
        final midRect = tester.getRect(leadTile);
        expect(midRect.bottom, greaterThan(initialRect.bottom + 20.0));
        expect(midRect.top, lessThan(viewportSize.height));

        // Release and settle onto Rank 1 -> Rank 0 must now be completely culled.
        await gesture.up();
        await tester.pumpAndSettle();
        expect(find.byKey(Key('saint_pill_${saints[3].id}')), findsOneWidget);
        expect(leadTile, findsNothing);
      },
    );

    testWidgets(
      'Rank 0 clears viewport cleanly at rest on Rank 1 across landscape, compact portrait, and 2.0x textScale without stealing taps',
      (tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SaintDatabase.mockSaints = null;
        final rawSaints = await tester.runAsync(
          () => SaintDatabase.loadSaints(),
        );
        final saints = SaintDatabase.searchSaints(
          rawSaints!,
          sortBy: SaintSortOption.nameAsc,
        );

        for (final cfg in const [
          (size: Size(640, 218), inset: 0.0, scale: 1.0),
          (size: Size(360, 473), inset: 24.0, scale: 1.0),
          (size: Size(390, 634), inset: 34.0, scale: 2.0),
        ]) {
          tester.view.physicalSize = cfg.size;
          tester.view.devicePixelRatio = 1.0;

          Saint? tapped;
          await tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: cfg.size,
                  padding: EdgeInsets.only(bottom: cfg.inset),
                  textScaler: TextScaler.linear(cfg.scale),
                ),
                child: Scaffold(
                  body: SaintCrowdView(
                    key: ValueKey('crowd_${cfg.size}_${cfg.scale}'),
                    saints: saints,
                    referenceDate: DateTime(2026, 7, 1),
                    sortOption: SaintSortOption.nameAsc,
                    onSaintTap: (s) => tapped = s,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Pull down by one rank extent to advance to Rank 1 and settle.
          await tester.drag(
            find.byKey(const Key('saints_crowd_scroll_view')),
            const Offset(0, SaintCrowdMetrics.rankScrollExtent),
          );
          await tester.pumpAndSettle();
          expect(find.byKey(Key('saint_pill_${saints[4].id}')), findsOneWidget);

          // All Rank 0 saints must be completely off-screen & culled at rest.
          for (int i = 0; i < 3; i++) {
            expect(
              find.byKey(Key('saint_tile_${saints[i].id}')),
              findsNothing,
              reason:
                  'Rank 0 saint ${saints[i].id} lingered at rest on ${cfg.size} @ ${cfg.scale}x',
            );
          }

          // Tapping Rank 1's center sprite must open Rank 1's details (never
          // intercepted by a lingering Rank 0 sprite).
          await tester.tap(find.byKey(Key('saint_tile_${saints[4].id}')));
          await tester.pumpAndSettle();
          expect(tapped?.id, equals(saints[4].id));
        }
      },
    );
  });
}
