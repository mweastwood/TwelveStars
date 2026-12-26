import 'package:flutter/foundation.dart';

/// Broad browse categories for the Novenas catalog.
enum NovenaCategory {
  feasts('feasts', 'Feasts'),
  marian('marian', 'Marian'),
  saints('saints', 'Saints');

  final String code;
  final String label;
  const NovenaCategory(this.code, this.label);

  static NovenaCategory fromCode(String? code) {
    return NovenaCategory.values.firstWhere(
      (c) => c.code == code,
      orElse: () => NovenaCategory.feasts,
    );
  }
}

/// Historical origin, authorship, and liturgical context for classic novenas.
@immutable
class NovenaOrigin {
  final String author;
  final String era;
  final String timing;
  final String story;

  const NovenaOrigin({
    required this.author,
    required this.era,
    required this.timing,
    required this.story,
  });

  factory NovenaOrigin.fromJson(Map<String, dynamic> json) {
    return NovenaOrigin(
      author: (json['author'] as String? ?? '').trim(),
      era: (json['era'] as String? ?? '').trim(),
      timing: (json['timing'] as String? ?? '').trim(),
      story: (json['story'] as String? ?? '').trim(),
    );
  }
}

/// Single day's prayer & meditation inside a built-in classic novena.
@immutable
class NovenaDay {
  final int day;
  final String title;
  final String meditation;
  final String? practice;
  final String prayer;
  final String? aspiration;

  const NovenaDay({
    required this.day,
    required this.title,
    required this.meditation,
    this.practice,
    required this.prayer,
    this.aspiration,
  });

  factory NovenaDay.fromJson(Map<String, dynamic> json) {
    return NovenaDay(
      day: (json['day'] as num?)?.toInt() ?? 1,
      title: (json['title'] as String? ?? '').trim(),
      meditation: (json['meditation'] as String? ?? '').trim(),
      practice: (json['practice'] as String?)?.trim(),
      prayer: (json['prayer'] as String? ?? '').trim(),
      aspiration: (json['aspiration'] as String?)?.trim(),
    );
  }
}

/// A nine-day Catholic novena — either a built-in classic (with full daily
/// meditations, prayers, and historical origin) or a Pray More Novenas entry.
@immutable
class Novena {
  static const int kTotalDays = 9;

  final String id;
  final String title;
  final String subtitle;
  final NovenaCategory category;
  final String? saintId;
  final String? spriteAssetPath;
  final String? emblem;
  final String feastLabel;
  final int? feastMonth;
  final int? feastDay;
  final String? movableFeast;
  final String sourceLabel;
  final NovenaOrigin? origin;
  final String? closingNote;
  final List<NovenaDay> days;
  final String? webUrl;
  final String? dayAnchorPattern;

  const Novena({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    this.saintId,
    this.spriteAssetPath,
    this.emblem,
    required this.feastLabel,
    this.feastMonth,
    this.feastDay,
    this.movableFeast,
    required this.sourceLabel,
    this.origin,
    this.closingNote,
    this.days = const [],
    this.webUrl,
    this.dayAnchorPattern,
  });

  bool get isWeb => webUrl != null && webUrl!.isNotEmpty;
  bool get isClassic => !isWeb;
  int get totalDays => days.isNotEmpty ? days.length : kTotalDays;

  /// Returns the direct Pray More Novenas URL anchored to [day] (1..9).
  String? urlForDay(int day) {
    final base = webUrl;
    if (base == null || base.isEmpty) return null;
    final clamped = day.clamp(1, totalDays);
    final pattern = dayAnchorPattern;
    if (pattern == null || pattern.isEmpty) return base;
    final fragment = pattern.replaceAll('{day}', '$clamped');
    return '$base#$fragment';
  }

  /// Returns the [NovenaDay] for 1-based [day], or null for web-linked novenas.
  NovenaDay? dayContent(int day) {
    if (days.isEmpty) return null;
    for (final d in days) {
      if (d.day == day) return d;
    }
    final idx = (day - 1).clamp(0, days.length - 1);
    return days[idx];
  }

  factory Novena.fromJson(Map<String, dynamic> json) {
    final rawOrigin = json['origin'];
    final rawDays = json['days'] as List<dynamic>? ?? const [];
    return Novena(
      id: (json['id'] as String? ?? '').trim(),
      title: (json['title'] as String? ?? '').trim(),
      subtitle: (json['subtitle'] as String? ?? '').trim(),
      category: NovenaCategory.fromCode(json['category'] as String?),
      saintId: (json['saintId'] as String?)?.trim(),
      spriteAssetPath: (json['spriteAssetPath'] as String?)?.trim(),
      emblem: (json['emblem'] as String?)?.trim(),
      feastLabel: (json['feastLabel'] as String? ?? '').trim(),
      feastMonth: (json['feastMonth'] as num?)?.toInt(),
      feastDay: (json['feastDay'] as num?)?.toInt(),
      movableFeast: (json['movableFeast'] as String?)?.trim(),
      sourceLabel: (json['sourceLabel'] as String? ?? '').trim(),
      origin: rawOrigin is Map<String, dynamic>
          ? NovenaOrigin.fromJson(rawOrigin)
          : null,
      closingNote: (json['closingNote'] as String?)?.trim(),
      days: rawDays
          .whereType<Map<String, dynamic>>()
          .map(NovenaDay.fromJson)
          .toList(growable: false),
      webUrl: (json['webUrl'] as String?)?.trim(),
      dayAnchorPattern: (json['dayAnchorPattern'] as String?)?.trim(),
    );
  }
}

/// User progress for an active or completed novena (never date-locked).
@immutable
class NovenaProgress {
  final String novenaId;
  final String intention;
  final Set<int> completedDays;
  final int currentDay;
  final DateTime startedAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  const NovenaProgress({
    required this.novenaId,
    required this.intention,
    required this.completedDays,
    required this.currentDay,
    required this.startedAt,
    required this.updatedAt,
    this.completedAt,
  });

  bool get isComplete => completedDays.length >= Novena.kTotalDays;
  bool get isActive => !isComplete;
  int get completedCount => completedDays.length;

  /// Returns the lowest day in 1..9 not yet completed, or 9 if all are done.
  int get nextIncompleteDay {
    for (int d = 1; d <= Novena.kTotalDays; d++) {
      if (!completedDays.contains(d)) return d;
    }
    return Novena.kTotalDays;
  }

  static Set<int> parseCompletedDays(String raw) {
    if (raw.trim().isEmpty) return <int>{};
    final result = <int>{};
    for (final part in raw.split(',')) {
      final parsed = int.tryParse(part.trim());
      if (parsed != null && parsed >= 1 && parsed <= Novena.kTotalDays) {
        result.add(parsed);
      }
    }
    return result;
  }

  static String serializeCompletedDays(Iterable<int> days) {
    final sorted =
        days.where((d) => d >= 1 && d <= Novena.kTotalDays).toSet().toList()
          ..sort();
    return sorted.join(',');
  }

  NovenaProgress copyWith({
    String? intention,
    Set<int>? completedDays,
    int? currentDay,
    DateTime? startedAt,
    DateTime? updatedAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return NovenaProgress(
      novenaId: novenaId,
      intention: intention ?? this.intention,
      completedDays: completedDays ?? this.completedDays,
      currentDay: currentDay ?? this.currentDay,
      startedAt: startedAt ?? this.startedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }
}
