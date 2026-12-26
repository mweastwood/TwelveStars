import 'package:flutter/foundation.dart';
import 'package:twelve_stars/logic/liturgical_calendar_core.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';

/// Represents an upcoming liturgical novena window relative to a reference date.
@immutable
class UpcomingNovena {
  final Novena novena;
  final DateTime feastDate;
  final DateTime recommendedStartDate;

  /// Negative means the recommended 9-day window has already begun (`-3` = Day 4);
  /// `0` means start today; positive means days until recommended start.
  final int daysUntilStart;

  const UpcomingNovena({
    required this.novena,
    required this.feastDate,
    required this.recommendedStartDate,
    required this.daysUntilStart,
  });

  bool get isInWindowNow => daysUntilStart <= 0;

  /// Friendly uppercase liturgical badge label, e.g. `STARTS TODAY`, `STARTS IN 3 DAYS`,
  /// `PRAYING NOW`, or `FEAST TODAY`.
  String get statusBadge {
    if (daysUntilStart == 0) return 'STARTS TODAY';
    if (daysUntilStart <= -Novena.kTotalDays) return 'FEAST TODAY';
    if (daysUntilStart < 0) return 'PRAYING NOW';
    if (daysUntilStart == 1) return 'STARTS TOMORROW';
    return 'STARTS IN $daysUntilStart DAYS';
  }
}

/// Computes fixed and movable liturgical feast dates and recommended 9-day
/// novena start windows using [LiturgicalCalendar.calculateEaster].
class NovenaCalendar {
  const NovenaCalendar._();

  /// DST-immune calendar day difference (`to - from`) using UTC midnights.
  static int _daysBetween(DateTime from, DateTime to) {
    final a = DateTime.utc(from.year, from.month, from.day);
    final b = DateTime.utc(to.year, to.month, to.day);
    return b.difference(a).inDays;
  }

  static const List<String> _monthShort = [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Formats a [DateTime] concisely as e.g. `Mar 19`.
  static String formatShortDate(DateTime date) {
    final m = date.month.clamp(1, 12);
    return '${_monthShort[m]} ${date.day}';
  }

  /// Resolves the movable feast date for [movableKey] in calendar [year].
  static DateTime? movableFeastDateForYear(String movableKey, int year) {
    final easter = LiturgicalCalendar.calculateEaster(year);
    switch (movableKey) {
      case 'divine_mercy':
        // Divine Mercy Sunday (2nd Sunday of Easter, Easter + 7 days);
        // Novena starts on Good Friday (feast - 9 days).
        return DateTime(easter.year, easter.month, easter.day + 7);
      case 'pentecost':
        return DateTime(easter.year, easter.month, easter.day + 49);
      case 'corpus_christi':
        // Transferred Sunday observance (Easter + 63 days), matching LiturgicalCalendar.
        return DateTime(easter.year, easter.month, easter.day + 63);
      case 'sacred_heart':
        return DateTime(easter.year, easter.month, easter.day + 68);
      case 'immaculate_heart':
        return DateTime(easter.year, easter.month, easter.day + 69);
      case 'christ_the_king':
        // Last Sunday of Ordinary Time: the Sunday before the 1st Sunday of Advent.
        final dec25 = DateTime(year, 12, 25);
        final daysBackToSunday = dec25.weekday % 7;
        final fourthAdvent = DateTime(
          year,
          12,
          25 - (daysBackToSunday == 0 ? 7 : daysBackToSunday),
        );
        final firstAdvent = DateTime(
          fourthAdvent.year,
          fourthAdvent.month,
          fourthAdvent.day - 21,
        );
        return DateTime(
          firstAdvent.year,
          firstAdvent.month,
          firstAdvent.day - 7,
        );
      case 'holy_family':
        // Sunday within the Octave of Christmas, or Dec 30 when Dec 25 is Sunday.
        final dec25 = DateTime(year, 12, 25);
        if (dec25.weekday == DateTime.sunday) {
          return DateTime(year, 12, 30);
        }
        return DateTime(year, 12, 25 + 7 - (dec25.weekday % 7));
      default:
        return null;
    }
  }

  /// Resolves the next occurrence of [novena]'s feast on or after [referenceDate]
  /// (date-only comparison, local calendar date).
  static DateTime? nextFeastDate(Novena novena, DateTime referenceDate) {
    final today = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );

    if (novena.movableFeast != null && novena.movableFeast!.isNotEmpty) {
      final thisYear = movableFeastDateForYear(
        novena.movableFeast!,
        today.year,
      );
      if (thisYear == null) return null;
      if (!thisYear.isBefore(today)) return thisYear;
      return movableFeastDateForYear(novena.movableFeast!, today.year + 1);
    }

    final month = novena.feastMonth;
    final day = novena.feastDay;
    if (month == null || day == null) return null;

    DateTime safeDate(int y, int m, int d) {
      // Clamp Feb 29 on non-leap years to Feb 28 cleanly.
      final lastDay = DateTime(y, m + 1, 0).day;
      return DateTime(y, m, d > lastDay ? lastDay : d);
    }

    final thisYear = safeDate(today.year, month, day);
    if (!thisYear.isBefore(today)) return thisYear;
    return safeDate(today.year + 1, month, day);
  }

  /// Traditional 9-day start date for [feastDate] (ending on the Vigil).
  static DateTime recommendedStartDate(DateTime feastDate) {
    return DateTime(feastDate.year, feastDate.month, feastDate.day - 9);
  }

  /// Returns novenas whose traditional 9-day start window is either currently
  /// active (today is between start date and feast day) or begins within
  /// [lookaheadDays] days, prioritized by proximity and classics/major feasts.
  static List<UpcomingNovena> upcomingNovenas(
    List<Novena> catalog,
    DateTime referenceDate, {
    int lookaheadDays = 21,
    int maxItems = 12,
  }) {
    final today = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    final results = <UpcomingNovena>[];

    for (final novena in catalog) {
      final feast = nextFeastDate(novena, today);
      if (feast == null) continue;
      final start = recommendedStartDate(feast);
      final daysUntilStart = _daysBetween(today, start);
      final daysUntilFeast = _daysBetween(today, feast);

      // Include if currently inside the 9-day window (up to feast day) OR starting soon.
      if (daysUntilFeast >= 0 && daysUntilStart <= lookaheadDays) {
        results.add(
          UpcomingNovena(
            novena: novena,
            feastDate: feast,
            recommendedStartDate: start,
            daysUntilStart: daysUntilStart,
          ),
        );
      }
    }

    results.sort((a, b) {
      // Prioritize items starting today or currently in window, then earliest start date,
      // with classics & Marian/feast novenas gently preferred on ties.
      final aBucket = a.daysUntilStart == 0
          ? 0
          : (a.daysUntilStart < 0 ? 1 : 2);
      final bBucket = b.daysUntilStart == 0
          ? 0
          : (b.daysUntilStart < 0 ? 1 : 2);
      if (aBucket != bBucket) return aBucket.compareTo(bBucket);
      final cmpStart = a.recommendedStartDate.compareTo(b.recommendedStartDate);
      if (cmpStart != 0) return cmpStart;
      if (a.novena.isClassic != b.novena.isClassic) {
        return a.novena.isClassic ? -1 : 1;
      }
      return a.novena.title.compareTo(b.novena.title);
    });

    if (results.length > maxItems) {
      return results.sublist(0, maxItems);
    }
    return results;
  }
}
