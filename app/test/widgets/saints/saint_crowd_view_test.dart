import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/widgets/saints/saint_crowd_view.dart';

void main() {
  group('SaintCrowdView helpers & layout math', () {
    test('stableCrowdHash is deterministic and distributes distinct IDs', () {
      final h1 = stableCrowdHash('thomas-aquinas');
      final h2 = stableCrowdHash('thomas-aquinas');
      final h3 = stableCrowdHash('francis-of-assisi');
      expect(h1, equals(h2));
      expect(h1, isNot(equals(h3)));
      expect(h1, greaterThanOrEqualTo(0));
    });

    test(
      'crowdSaintDisplayName formats iconic, group, and aliased names concisely',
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
          crowdSaintDisplayName(makeSaint('joan-of-arc', 'St. Joan of Arc')),
          equals('St. Joan of Arc'),
        );
        expect(
          crowdSaintDisplayName(
            makeSaint('michael-the-archangel', 'St. Michael the Archangel'),
          ),
          equals('St. Michael'),
        );
        expect(
          crowdSaintDisplayName(
            makeSaint(
              'korean-martyrs',
              'St. Andrew Kim Taegon & the Korean Martyrs',
            ),
          ),
          equals('Korean Martyrs'),
        );
        expect(
          crowdSaintDisplayName(
            makeSaint('thomas-aquinas', 'St. Thomas Aquinas'),
          ),
          equals('St. Thomas Aquinas'),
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
      'SaintCrowdMetrics preserves invariants across 240px, 412px, 1440px, and 2.5x textScale',
      () {
        final phone = SaintCrowdMetrics.compute(
          availableWidth: 412,
          textScale: 1.0,
        );
        expect(phone.wideRowCount, equals(6));
        expect(phone.narrowRowCount, equals(5));
        expect(phone.tileWidth, greaterThan(phone.pitch));
        expect(phone.pillMaxWidth, lessThan(phone.pitch));
        expect(phone.rowStride, lessThan(phone.tileHeight));

        // Ultra-narrow 240px viewport keeps pillMaxWidth <= pitch & tileWidth.
        final ultraNarrow = SaintCrowdMetrics.compute(
          availableWidth: 240,
          textScale: 1.0,
        );
        expect(ultraNarrow.wideRowCount, equals(4));
        expect(ultraNarrow.pillMaxWidth, lessThanOrEqualTo(ultraNarrow.pitch));
        expect(
          ultraNarrow.pillMaxWidth,
          lessThanOrEqualTo(ultraNarrow.tileWidth),
        );

        // Ultrawide 1440px centers crowd within maxCrowdWidth so saints stay overlapping.
        final ultrawide = SaintCrowdMetrics.compute(
          availableWidth: 1440,
          textScale: 1.0,
        );
        expect(ultrawide.crowdWidth, equals(SaintCrowdMetrics.maxCrowdWidth));
        expect(ultrawide.horizontalOffset, greaterThan(0));
        expect(ultrawide.tileWidth, greaterThan(ultrawide.pitch));
        expect(ultrawide.pillMaxWidth, lessThan(ultrawide.pitch));

        // High textScale relaxes vertical overlap and caps pillHeight cleanly.
        final hugeText = SaintCrowdMetrics.compute(
          availableWidth: 412,
          textScale: 2.5,
        );
        expect(hugeText.pillHeight, greaterThan(phone.pillHeight));
        expect(hugeText.verticalOverlap, lessThan(phone.verticalOverlap));

        final sample = List.generate(
          13,
          (i) => Saint(
            id: 'saint-$i',
            name: 'St. Sample $i',
            nationality: 'Roman',
            profession: 'Martyr',
          ),
        );
        final rows = phone.buildRows(sample);
        expect(rows.map((r) => r.length).toList(), equals([6, 5, 2]));
      },
    );

    testWidgets(
      'tapping visible name pills across dense overlapping rows hits exact saints (no hijacking)',
      (tester) async {
        tester.view.physicalSize = const Size(412, 892);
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

        // Tap the visible name pill of every saint in rows 0, 1, and 2
        // (6 + 5 + 6 = 17 saints); each must resolve to that exact saint.
        for (int i = 0; i < 17; i++) {
          tapped = null;
          final pillFinder = find.byKey(Key('saint_pill_${saints[i].id}'));
          expect(pillFinder, findsOneWidget);
          await tester.tap(pillFinder);
          await tester.pumpAndSettle();
          expect(
            tapped?.id,
            equals(saints[i].id),
            reason:
                'Tapping pill of ${saints[i].id} (index $i) was hijacked by ${tapped?.id}',
          );
        }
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

          // Verify clean, deduplicated Semantics label.
          final semFinder = find.bySemanticsLabel(
            'St. Thomas Aquinas, Doctor of the Church, Feast Day today',
          );
          expect(semFinder, findsOneWidget);

          // Verify keyboard Tab focuses the tile and Enter activates it.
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
      'renders cleanly without overflow at 240px width, 1440px ultrawide, and 2.5x textScale',
      (tester) async {
        final sample = List.generate(
          10,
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
      'row-1 FEAST badge renders in Layer 2 without intersecting any row-0 name pills',
      (tester) async {
        tester.view.physicalSize = const Size(412, 892);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // 6 saints in row 0 + 5 saints in row 1; index 8 (row 1, col 2) has feast today.
        final sample = List.generate(
          11,
          (i) => Saint(
            id: 'feast-row-test-$i',
            name: 'St. Witness $i of Alexandria',
            nationality: 'Italian',
            profession: 'Bishop',
            feastDay: i == 8 ? 'July 1' : 'May ${i + 1}',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SaintCrowdView(
                saints: sample,
                referenceDate: DateTime(2026, 7, 1),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final badgeFinder = find.byKey(
          const Key('saint_feast_badge_feast-row-test-8'),
        );
        expect(badgeFinder, findsOneWidget);
        final badgeRect = tester.getRect(badgeFinder);

        for (int i = 0; i < 6; i++) {
          final row0PillRect = tester.getRect(
            find.byKey(Key('saint_pill_feast-row-test-$i')),
          );
          expect(
            badgeRect.overlaps(row0PillRect),
            isFalse,
            reason:
                'Row-1 FEAST badge $badgeRect intersected row-0 pill $i $row0PillRect',
          );
        }
      },
    );

    testWidgets(
      'adjacent same-row name pills never collide horizontally on 360px and 412px widths',
      (tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        SaintDatabase.mockSaints = null;
        final saints = await tester.runAsync(() => SaintDatabase.loadSaints());
        expect(saints, isNotNull);

        for (final width in const [360.0, 412.0]) {
          tester.view.physicalSize = Size(width, 892);
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SaintCrowdView(
                  saints: saints!,
                  referenceDate: DateTime(2026, 7, 1),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final metrics = SaintCrowdMetrics.compute(
            availableWidth: width,
            textScale: 1.0,
          );
          final rows = metrics.buildRows(saints);

          // Check every adjacent same-row pair in rows 0, 1, and 2.
          for (int r = 0; r < 3; r++) {
            final row = rows[r];
            for (int c = 0; c < row.length - 1; c++) {
              final leftRect = tester.getRect(
                find.byKey(Key('saint_pill_${row[c].id}')),
              );
              final rightRect = tester.getRect(
                find.byKey(Key('saint_pill_${row[c + 1].id}')),
              );
              expect(
                leftRect.right,
                lessThanOrEqualTo(rightRect.left),
                reason:
                    'Row $r pills ${row[c].id} ($leftRect) and ${row[c + 1].id} ($rightRect) collided horizontally at ${width}px',
              );
            }
          }
        }
      },
    );
  });
}
