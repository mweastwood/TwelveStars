import 'package:flutter_test/flutter_test.dart';
import 'package:twelve_stars/logic/novenas/novena_calendar.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';

void main() {
  Novena makeNovena({
    required String id,
    required String title,
    int? month,
    int? day,
    String? movable,
    String? webUrl,
  }) {
    return Novena(
      id: id,
      title: title,
      subtitle: 'Test',
      category: NovenaCategory.feasts,
      feastLabel: 'Feast',
      feastMonth: month,
      feastDay: day,
      movableFeast: movable,
      sourceLabel: 'Test Source',
      webUrl: webUrl,
    );
  }

  group('NovenaCalendar movable feasts', () {
    test('computes 2026 Easter-linked feasts accurately', () {
      // Easter 2026 is April 5, 2026.
      expect(
        NovenaCalendar.movableFeastDateForYear('divine_mercy', 2026),
        DateTime(2026, 4, 12),
      );
      expect(
        NovenaCalendar.recommendedStartDate(DateTime(2026, 4, 12)),
        DateTime(2026, 4, 3), // Good Friday 2026!
      );
      expect(
        NovenaCalendar.movableFeastDateForYear('pentecost', 2026),
        DateTime(2026, 5, 24),
      );
      expect(
        NovenaCalendar.movableFeastDateForYear('corpus_christi', 2026),
        DateTime(2026, 6, 7),
      );
      expect(
        NovenaCalendar.movableFeastDateForYear('sacred_heart', 2026),
        DateTime(2026, 6, 12),
      );
      expect(
        NovenaCalendar.movableFeastDateForYear('immaculate_heart', 2026),
        DateTime(2026, 6, 13),
      );
      // Christ the King 2026 is November 22, 2026 (1st Sunday of Advent is Nov 29).
      expect(
        NovenaCalendar.movableFeastDateForYear('christ_the_king', 2026),
        DateTime(2026, 11, 22),
      );
      // Holy Family 2026: Dec 25 is Friday -> Sunday Dec 27.
      expect(
        NovenaCalendar.movableFeastDateForYear('holy_family', 2026),
        DateTime(2026, 12, 27),
      );
      // Holy Family 2022: Dec 25 is Sunday -> Friday Dec 30.
      expect(
        NovenaCalendar.movableFeastDateForYear('holy_family', 2022),
        DateTime(2022, 12, 30),
      );
    });

    test('rolls over movable feast to next year after it has passed', () {
      final dm = makeNovena(
        id: 'divine-mercy',
        title: 'Divine Mercy Novena',
        movable: 'divine_mercy',
      );
      // After April 12, 2026 -> resolves to Divine Mercy Sunday 2027 (April 4, 2027).
      expect(
        NovenaCalendar.nextFeastDate(dm, DateTime(2026, 4, 13)),
        DateTime(2027, 4, 4),
      );
    });
  });

  group('NovenaCalendar fixed feasts and upcoming windows', () {
    test('wraps fixed feasts across year boundary cleanly', () {
      final maryMother = makeNovena(
        id: 'mary-mother-of-god',
        title: 'Mary, Mother of God',
        month: 1,
        day: 1,
      );
      final feast = NovenaCalendar.nextFeastDate(
        maryMother,
        DateTime(2026, 12, 26),
      );
      expect(feast, DateTime(2027, 1, 1));
      expect(
        NovenaCalendar.recommendedStartDate(feast!),
        DateTime(2026, 12, 23),
      );
    });

    test(
      'surfaces active-window and starting-soon novenas in priority order',
      () {
        final catalog = [
          makeNovena(
            id: 'st-joseph',
            title: 'Novena to St. Joseph',
            month: 3,
            day: 19,
          ),
          makeNovena(
            id: 'annunciation',
            title: 'Novena of the Annunciation',
            month: 3,
            day: 25,
          ),
          makeNovena(
            id: 'christmas',
            title: 'Christmas Novena',
            month: 12,
            day: 25,
          ),
        ];

        // On March 10, St. Joseph starts TODAY (daysUntilStart == 0),
        // Annunciation starts in 6 days (March 16), Christmas is excluded.
        final upcoming = NovenaCalendar.upcomingNovenas(
          catalog,
          DateTime(2026, 3, 10),
          lookaheadDays: 14,
        );

        expect(upcoming.map((u) => u.novena.id).toList(), [
          'st-joseph',
          'annunciation',
        ]);
        expect(upcoming.first.statusBadge, 'STARTS TODAY');
        expect(upcoming[1].statusBadge, 'STARTS IN 6 DAYS');
      },
    );

    test(
      'computes calendar day deltas accurately across DST spring-forward transitions',
      () {
        final catalog = [
          makeNovena(
            id: 'st-cyril',
            title: 'St. Cyril of Jerusalem',
            month: 3,
            day: 18, // Start: Mar 9
          ),
          makeNovena(
            id: 'st-joseph',
            title: 'Novena to St. Joseph',
            month: 3,
            day: 19, // Start: Mar 10
          ),
        ];

        // March 8, 2026 is US Spring Forward (23-hour day in America/Los_Angeles).
        final upcoming = NovenaCalendar.upcomingNovenas(
          catalog,
          DateTime(2026, 3, 8),
          lookaheadDays: 14,
        );
        expect(upcoming[0].daysUntilStart, 1);
        expect(upcoming[0].statusBadge, 'STARTS TOMORROW');
        expect(upcoming[1].daysUntilStart, 2);
        expect(upcoming[1].statusBadge, 'STARTS IN 2 DAYS');
      },
    );

    test('shows FEAST TODAY badge on the feast day itself', () {
      final stJoseph = makeNovena(
        id: 'st-joseph',
        title: 'Novena to St. Joseph',
        month: 3,
        day: 19,
      );
      final upcoming = NovenaCalendar.upcomingNovenas([
        stJoseph,
      ], DateTime(2026, 3, 19));
      expect(upcoming, hasLength(1));
      expect(upcoming.first.daysUntilStart, -9);
      expect(upcoming.first.statusBadge, 'FEAST TODAY');
    });

    test(
      'clamps Feb 29 feast on non-leap years and preserves it on leap years',
      () {
        final leapNovena = makeNovena(
          id: 'leap',
          title: 'Leap Day Feast',
          month: 2,
          day: 29,
        );
        expect(
          NovenaCalendar.nextFeastDate(leapNovena, DateTime(2026, 2, 1)),
          DateTime(2026, 2, 28),
        );
        expect(
          NovenaCalendar.nextFeastDate(leapNovena, DateTime(2028, 2, 1)),
          DateTime(2028, 2, 29),
        );
      },
    );
  });
}
