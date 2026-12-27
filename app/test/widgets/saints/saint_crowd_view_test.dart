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
      'crowdSaintDisplayName formats iconic, aliased, and long names concisely',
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
            makeSaint('francis-of-assisi', 'St. Francis of Assisi'),
          ),
          equals('St. Francis'),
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
      'SaintCrowdMetrics builds brick-staggered rows and relaxes overlap at high textScale',
      () {
        final phone = SaintCrowdMetrics.compute(
          availableWidth: 412,
          textScale: 1.0,
        );
        expect(phone.wideRowCount, equals(5));
        expect(phone.narrowRowCount, equals(4));
        // Horizontal overlap: tileWidth > pitch.
        expect(phone.tileWidth, greaterThan(phone.pitch));
        // Vertical depth overlap: rowStride < tileHeight.
        expect(phone.rowStride, lessThan(phone.tileHeight));

        final narrowPhone = SaintCrowdMetrics.compute(
          availableWidth: 320,
          textScale: 1.0,
        );
        expect(narrowPhone.wideRowCount, equals(4));
        expect(narrowPhone.narrowRowCount, equals(3));

        final tablet = SaintCrowdMetrics.compute(
          availableWidth: 1024,
          textScale: 1.0,
        );
        expect(tablet.wideRowCount, greaterThanOrEqualTo(10));
        expect(tablet.narrowRowCount, equals(tablet.wideRowCount - 1));

        final largeText = SaintCrowdMetrics.compute(
          availableWidth: 412,
          textScale: 2.0,
        );
        expect(largeText.pillHeight, greaterThan(phone.pillHeight));
        expect(largeText.verticalOverlap, lessThan(phone.verticalOverlap));

        final sample = List.generate(
          11,
          (i) => Saint(
            id: 'saint-$i',
            name: 'St. Sample $i',
            nationality: 'Roman',
            profession: 'Martyr',
          ),
        );
        final rows = phone.buildRows(sample);
        expect(rows.map((r) => r.length).toList(), equals([5, 4, 2]));
      },
    );

    testWidgets(
      'renders real 223-saint corpus in lazy overlapping bands and invokes onSaintTap accurately',
      (tester) async {
        SaintDatabase.mockSaints = null;
        final saints = await tester.runAsync(() => SaintDatabase.loadSaints());
        expect(saints, isNotNull);
        expect(saints!.length, greaterThan(200));

        Saint? tapped;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SaintCrowdView(
                saints: saints,
                referenceDate: DateTime(2026, 12, 26),
                onSaintTap: (s) => tapped = s,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('saints_crowd_band_0')), findsOneWidget);

        // Tap a saint in row 0 and a saint in staggered row 1.
        await tester.tap(find.byKey(Key('saint_tile_${saints[0].id}')));
        await tester.pumpAndSettle();
        expect(tapped?.id, equals(saints[0].id));

        await tester.tap(find.byKey(Key('saint_tile_${saints[5].id}')));
        await tester.pumpAndSettle();
        expect(tapped?.id, equals(saints[5].id));
      },
    );
  });
}
