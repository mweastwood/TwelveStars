import 'bible_numbering_mapper.dart';

class BibleReference {
  final int bookNumber;
  final int chapter;
  final List<int> verses;

  BibleReference({
    required this.bookNumber,
    required this.chapter,
    required this.verses,
  });
}

List<int> parseVerseRange(String rangeStr) {
  final trimmed = rangeStr.trim();
  if (trimmed.isEmpty || trimmed.toLowerCase() == 'all') {
    return const [];
  }
  final orIndex = trimmed.toLowerCase().indexOf(' or ');
  final primary = orIndex != -1
      ? trimmed.substring(0, orIndex).trim()
      : trimmed;
  final List<int> verses = [];
  final parts = primary.split(',');
  for (final part in parts) {
    final cleanPart = part.trim().replaceAll('–', '-').replaceAll('—', '-');
    if (cleanPart.contains('-')) {
      final subParts = cleanPart
          .split('-')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (subParts.length >= 2) {
        final start = int.tryParse(subParts.first);
        final end = int.tryParse(subParts.last);
        if (start != null && end != null && start <= end) {
          for (int i = start; i <= end; i++) {
            verses.add(i);
          }
        }
      }
    } else {
      final val = int.tryParse(cleanPart);
      if (val != null) {
        verses.add(val);
      }
    }
  }
  return verses;
}

final RegExp _alphaRegex = RegExp(r'[a-zA-Z]');
final RegExp _andRegex = RegExp(r'\s+and\s+|\band\b', caseSensitive: false);
final RegExp _digitAlphaDigitRegex = RegExp(r'(\d)[a-zA-Z]+(\d)');
final RegExp _nonVerseCharsRegex = RegExp(r'[^0-9,\-\s–—]');
final RegExp _trailingDigitsRegex = RegExp(r'\d+$');
final RegExp _nonDigitsRegex = RegExp(r'[^\d]');
final RegExp _chapterCrossingRegex = RegExp(r'[\—\–\-]\s*(\d+)\s*\:');

String cleanVerseStr(String str) {
  final orIndex = str.toLowerCase().indexOf(' or ');
  final primary = orIndex != -1 ? str.substring(0, orIndex).trim() : str.trim();
  final clean = primary
      .replaceAll(_andRegex, ',')
      .replaceAll('&', ',')
      .replaceAll(';', ',')
      .replaceAllMapped(_digitAlphaDigitRegex, (m) => '${m[1]}-${m[2]}');
  return clean.replaceAll(_alphaRegex, '').replaceAll(_nonVerseCharsRegex, '');
}

BibleReference mapModernToVulgate(
  int bookNumber,
  int chapter,
  List<int> verses,
) {
  final mapped = BibleVerseResolver.mapLectionaryToVulgate(
    bookNumber: bookNumber,
    chapter: chapter,
    verses: verses,
  );
  return BibleReference(
    bookNumber: bookNumber,
    chapter: mapped.chapter,
    verses: mapped.verses,
  );
}

class ChapterVerseRange {
  final int chapter;

  /// Specific verses to include. If null, means the whole chapter,
  /// unless [startVerseLimit] or [endVerseLimit] is set.
  final List<int>? verses;

  /// If set, include all verses >= [startVerseLimit].
  final int? startVerseLimit;

  /// If set, include all verses <= [endVerseLimit].
  final int? endVerseLimit;

  const ChapterVerseRange({
    required this.chapter,
    this.verses,
    this.startVerseLimit,
    this.endVerseLimit,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChapterVerseRange &&
          runtimeType == other.runtimeType &&
          chapter == other.chapter &&
          _listEquals(verses, other.verses) &&
          startVerseLimit == other.startVerseLimit &&
          endVerseLimit == other.endVerseLimit;

  @override
  int get hashCode =>
      chapter.hashCode ^
      (verses != null ? Object.hashAll(verses!) : 0) ^
      startVerseLimit.hashCode ^
      endVerseLimit.hashCode;

  @override
  String toString() {
    return 'ChapterVerseRange(chapter: $chapter, verses: $verses, startVerseLimit: $startVerseLimit, endVerseLimit: $endVerseLimit)';
  }
}

bool _listEquals<T>(List<T>? a, List<T>? b) {
  if (a == null) return b == null;
  if (b == null) return false;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

List<ChapterVerseRange> resolveReadingRanges({
  required int bookNumber,
  required int defaultChapter,
  required String defaultVerseRange,
  required String citation,
}) {
  final orIndex = citation.toLowerCase().indexOf(' or ');
  final primaryCitation = orIndex != -1
      ? citation.substring(0, orIndex).trim()
      : citation;

  // Semicolon-separated cross-chapter citations (e.g., "Isaiah 63:16b-17, 19b; 64:2-7")
  if (primaryCitation.contains(';')) {
    final parts = primaryCitation.split(';');
    final List<ChapterVerseRange> result = [];
    int? lastChapter;
    bool lastWasCrossChapterSplit = false;

    void appendMappedRanges(int sourceChapter, List<int> rawVerses) {
      final mappedRanges = BibleVerseResolver.mapLectionaryToVulgateRanges(
        bookNumber: bookNumber,
        chapter: sourceChapter,
        verses: rawVerses,
      );
      for (final mapped in mappedRanges) {
        if (lastWasCrossChapterSplit &&
            result.isNotEmpty &&
            result.last.chapter == mapped.chapter &&
            result.last.verses != null) {
          final mergedVerses = <int>[...result.last.verses!];
          for (final v in mapped.verses) {
            if (!mergedVerses.contains(v)) {
              mergedVerses.add(v);
            }
          }
          result[result.length - 1] = ChapterVerseRange(
            chapter: mapped.chapter,
            verses: mergedVerses,
          );
        } else {
          result.add(
            ChapterVerseRange(
              chapter: mapped.chapter,
              verses: mapped.verses.isNotEmpty ? mapped.verses : null,
            ),
          );
        }
        lastWasCrossChapterSplit = mapped.chapter != sourceChapter;
      }
    }

    // Process the first part
    final part1 = parts[0].trim();
    final colonIndex1 = part1.indexOf(':');
    if (colonIndex1 != -1) {
      final chapterPart = part1.substring(0, colonIndex1);
      final chapterMatch = _trailingDigitsRegex.firstMatch(chapterPart.trim());
      if (chapterMatch != null) {
        final ch1 = int.parse(chapterMatch.group(0)!);
        lastChapter = ch1;
        final versesStr1 = part1.substring(colonIndex1 + 1);
        final rawVerses1 = parseVerseRange(cleanVerseStr(versesStr1));
        appendMappedRanges(ch1, rawVerses1);
      }
    }

    // Process subsequent parts
    for (int i = 1; i < parts.length; i++) {
      final part2 = parts[i].trim();
      final colonIndex2 = part2.indexOf(':');
      if (colonIndex2 != -1) {
        final ch2Str = part2
            .substring(0, colonIndex2)
            .replaceAll(_nonDigitsRegex, '');
        final ch2 = int.tryParse(ch2Str);
        if (ch2 != null) {
          lastChapter = ch2;
          final versesStr2 = part2.substring(colonIndex2 + 1);
          final rawVerses2 = parseVerseRange(cleanVerseStr(versesStr2));
          appendMappedRanges(ch2, rawVerses2);
        }
      } else if (lastChapter != null) {
        final rawVerses2 = parseVerseRange(cleanVerseStr(part2));
        if (rawVerses2.isNotEmpty) {
          appendMappedRanges(lastChapter, rawVerses2);
        }
      }
    }

    if (result.isNotEmpty) {
      return result;
    }
  }

  // Multi-chapter crossings (e.g. "Exodus 11:10—12:14", "2 Corinthians 3:15 - 4:1, 3-6")
  final crossingMatch = _chapterCrossingRegex.firstMatch(primaryCitation);
  if (crossingMatch != null) {
    final leftPart = primaryCitation.substring(0, crossingMatch.start).trim();
    final rightPart = primaryCitation.substring(crossingMatch.start + 1).trim();

    final colonIndex = rightPart.indexOf(':');
    if (colonIndex != -1) {
      final endChapterVal = int.tryParse(crossingMatch.group(1)!);

      if (endChapterVal != null) {
        // Parse start chapter and verses from leftPart of the citation
        int startChapterVal = defaultChapter;
        List<int> initialVersesList = const [];
        final leftColonIndex = leftPart.indexOf(':');
        if (leftColonIndex != -1) {
          final leftChapterPart = leftPart.substring(0, leftColonIndex);
          final leftChapterMatch = _trailingDigitsRegex.firstMatch(
            leftChapterPart.trim(),
          );
          if (leftChapterMatch != null) {
            startChapterVal = int.parse(leftChapterMatch.group(0)!);
          }
          final leftVersesStr = leftPart.substring(leftColonIndex + 1);
          initialVersesList = parseVerseRange(cleanVerseStr(leftVersesStr));
        } else {
          final cleanRange = cleanVerseStr(defaultVerseRange);
          initialVersesList = parseVerseRange(cleanRange);
        }

        final mappedRef = BibleVerseResolver.mapLectionaryToVulgateRanges(
          bookNumber: bookNumber,
          chapter: startChapterVal,
          verses: initialVersesList,
        ).first;

        final endVersesPart = rightPart.substring(colonIndex + 1);
        String endVerseStr = cleanVerseStr(endVersesPart);
        if (endVerseStr.contains(',')) {
          final commaIndex = endVerseStr.indexOf(',');
          final firstSegment = endVerseStr
              .substring(0, commaIndex)
              .trim()
              .replaceAll('–', '-')
              .replaceAll('—', '-');
          if (firstSegment.isNotEmpty && !firstSegment.contains('-')) {
            endVerseStr = '1-$firstSegment${endVerseStr.substring(commaIndex)}';
          }
        }
        final rawEndVerses = parseVerseRange(endVerseStr);
        final mappedEndVerseRef =
            BibleVerseResolver.mapLectionaryToVulgateRanges(
              bookNumber: bookNumber,
              chapter: endChapterVal,
              verses: rawEndVerses,
            ).last;
        final endChapter = mappedEndVerseRef.chapter;

        if (endChapter != mappedRef.chapter) {
          final endVerses = mappedEndVerseRef.verses;

          final startVerses = mappedRef.verses;
          final List<ChapterVerseRange> result = [];

          // 1. Add first chapter verses
          if (startVerses.isNotEmpty) {
            final startVerseLimit = startVerses.last;
            final specificVerses = startVerses.sublist(
              0,
              startVerses.length - 1,
            );
            result.add(
              ChapterVerseRange(
                chapter: mappedRef.chapter,
                verses: specificVerses.isNotEmpty ? specificVerses : null,
                startVerseLimit: startVerseLimit,
              ),
            );
          }

          // 2. Add intermediate chapters
          for (int c = mappedRef.chapter + 1; c < endChapter; c++) {
            result.add(ChapterVerseRange(chapter: c));
          }

          // 3. Add second chapter verses
          if (endVerses.isNotEmpty) {
            final hasCommaOrMultiple =
                endVerseStr.contains(',') ||
                (rawEndVerses.length > 1 && rawEndVerses.first != 1);
            if (hasCommaOrMultiple) {
              result.add(
                ChapterVerseRange(chapter: endChapter, verses: endVerses),
              );
            } else {
              final endVerseLimit = endVerses.last;
              result.add(
                ChapterVerseRange(
                  chapter: endChapter,
                  endVerseLimit: endVerseLimit,
                ),
              );
            }
          }

          return result;
        } else if (startChapterVal != endChapterVal &&
            mappedRef.verses.isNotEmpty &&
            mappedEndVerseRef.verses.isNotEmpty) {
          // A Modern multi-chapter crossing that collapses into a single
          // Vulgate chapter (e.g., "Isaiah 8:23—9:3" -> Vulgate 9:1-4, or
          // "Mark 8:34—9:1" -> Vulgate 8:34-39).
          final startVerses = mappedRef.verses;
          final endVerses = mappedEndVerseRef.verses;
          final List<int> combinedVerses = [
            if (startVerses.length > 1)
              ...startVerses.sublist(0, startVerses.length - 1),
            for (int v = startVerses.last; v <= endVerses.first; v++) v,
            if (endVerses.length > 1) ...endVerses.sublist(1),
          ];
          return [
            ChapterVerseRange(
              chapter: mappedRef.chapter,
              verses: combinedVerses,
            ),
          ];
        }
      }
    }
  }

  // Single chapter case:
  final cleanRange = cleanVerseStr(defaultVerseRange);
  final initialVersesList = parseVerseRange(cleanRange);
  final mappedRanges = BibleVerseResolver.mapLectionaryToVulgateRanges(
    bookNumber: bookNumber,
    chapter: defaultChapter,
    verses: initialVersesList,
  );
  return [
    for (final mappedRef in mappedRanges)
      ChapterVerseRange(
        chapter: mappedRef.chapter,
        verses: mappedRef.verses.isNotEmpty ? mappedRef.verses : null,
      ),
  ];
}

List<int> _parseStanzaVerses(String segment) {
  final cleaned = cleanVerseStr(segment);
  final raw = parseVerseRange(cleaned);
  final result = <int>[];
  for (final v in raw) {
    if (!result.contains(v)) {
      result.add(v);
    }
  }
  return result;
}

/// Resolves a Responsorial Psalm or Canticle into ordered stanzas, preserving
/// the comma-separated stanza boundaries from the lectionary citation while
/// mapping Modern/NABRE references to Vulgate chapter/verse ranges.
///
/// Conjunctions inside a stanza (`and`, `&`) stay within the same stanza, while
/// boundary-split half-verses (e.g. `1-3a, 3b-4`) are intentionally preserved
/// in both adjacent stanzas so each stanza reflects its full citation range.
List<List<ChapterVerseRange>> resolvePsalmStanzas({
  required int bookNumber,
  required int defaultChapter,
  required String defaultVerseRange,
  required String citation,
}) {
  final orIndex = citation.toLowerCase().indexOf(' or ');
  final primaryCitation = orIndex != -1
      ? citation.substring(0, orIndex).trim()
      : citation.trim();

  final List<List<ChapterVerseRange>> stanzas = [];

  void addChapterStanzas(int chapterNum, String verseListStr) {
    for (final rawGroup in verseListStr.split(',')) {
      final trimmed = rawGroup.trim();
      if (trimmed.isEmpty) continue;
      final verses = _parseStanzaVerses(trimmed);
      if (verses.isEmpty) continue;
      final mapped = BibleVerseResolver.mapLectionaryToVulgateRanges(
        bookNumber: bookNumber,
        chapter: chapterNum,
        verses: verses,
      );
      final ranges = [
        for (final m in mapped)
          if (m.verses.isNotEmpty)
            ChapterVerseRange(chapter: m.chapter, verses: m.verses),
      ];
      if (ranges.isNotEmpty) {
        stanzas.add(ranges);
      }
    }
  }

  // Semicolon-separated cross-chapter citations (e.g., "Psalm 42:2-3; 43:3, 4")
  if (primaryCitation.contains(';')) {
    final parts = primaryCitation.split(';');
    int? lastChapter;
    for (int i = 0; i < parts.length; i++) {
      final part = parts[i].trim();
      final colonIndex = part.indexOf(':');
      if (colonIndex != -1) {
        final chapterStr = part.substring(0, colonIndex).trim();
        final ch = int.tryParse(
          _trailingDigitsRegex.firstMatch(chapterStr)?.group(0) ?? '',
        );
        if (ch != null) {
          lastChapter = ch;
          addChapterStanzas(ch, part.substring(colonIndex + 1));
        }
      } else if (lastChapter != null) {
        addChapterStanzas(lastChapter, part);
      }
    }
    if (stanzas.isNotEmpty) {
      return stanzas;
    }
  }

  // Dash-crossing multi-chapter citations (e.g., "Psalm 42:2-43:4") delegate to
  // standard resolveReadingRanges rather than stripping colons.
  if (_chapterCrossingRegex.hasMatch(primaryCitation)) {
    final fallback = resolveReadingRanges(
      bookNumber: bookNumber,
      defaultChapter: defaultChapter,
      defaultVerseRange: defaultVerseRange,
      citation: citation,
    );
    return fallback.isNotEmpty ? [fallback] : const [];
  }

  // Standard single-chapter psalm using defaultVerseRange
  final vrOrIndex = defaultVerseRange.toLowerCase().indexOf(' or ');
  final primaryVerseRange = vrOrIndex != -1
      ? defaultVerseRange.substring(0, vrOrIndex).trim()
      : defaultVerseRange.trim();

  if (primaryVerseRange.isNotEmpty &&
      primaryVerseRange.toLowerCase() != 'all') {
    addChapterStanzas(defaultChapter, primaryVerseRange);
    if (stanzas.isNotEmpty) {
      return stanzas;
    }
  }

  // Fallback to a single stanza using standard resolveReadingRanges
  final fallback = resolveReadingRanges(
    bookNumber: bookNumber,
    defaultChapter: defaultChapter,
    defaultVerseRange: defaultVerseRange,
    citation: citation,
  );
  return fallback.isNotEmpty ? [fallback] : const [];
}

final RegExp _psalmPrefixRegex = RegExp(
  r'^(?:Psalms?|Ps\.?)\s+',
  caseSensitive: false,
);
final RegExp _verseIntegerRegex = RegExp(r'\d+');

/// Returns the standardized display book name for Responsorial Psalm headers
/// and response banners (`"Psalm"` singular for Book 21, otherwise [bookName]).
String standardizedPsalmBookName(int bookNumber, String bookName) {
  return bookNumber == 21 ? 'Psalm' : bookName;
}

String _formatPsalmChapterSegment({
  required int modernChapter,
  required String versePart,
  required BibleNumberingSystem numberingSystem,
}) {
  final trimmedVerses = versePart.trim();
  if (numberingSystem == BibleNumberingSystem.modern) {
    return trimmedVerses.isEmpty
        ? '$modernChapter'
        : '$modernChapter:$trimmedVerses';
  }

  if (trimmedVerses.isEmpty || trimmedVerses.toLowerCase() == 'all') {
    final vulChap = BibleVerseResolver.masoreticToVulgatePsalm(modernChapter);
    if (numberingSystem == BibleNumberingSystem.vulgate ||
        vulChap == modernChapter) {
      return '$vulChap';
    }
    return '$vulChap ($modernChapter)';
  }

  final mappedChapters = <int>{};
  final vulgateVerses = trimmedVerses.replaceAllMapped(_verseIntegerRegex, (m) {
    final v = int.parse(m.group(0)!);
    final mapped = BibleVerseResolver.mapLectionaryToVulgateRanges(
      bookNumber: 21,
      chapter: modernChapter,
      verses: [v],
    ).first;
    mappedChapters.add(mapped.chapter);
    return '${mapped.verses.first}';
  });

  final vulChap = mappedChapters.length == 1
      ? mappedChapters.first
      : BibleVerseResolver.masoreticToVulgatePsalm(modernChapter);
  final chapterDiffers = vulChap != modernChapter;
  final versesDiffer = vulgateVerses != trimmedVerses;

  if (numberingSystem == BibleNumberingSystem.vulgate) {
    return '$vulChap:$vulgateVerses';
  }

  // Dual mode: compact Vulgate (Modern) notation matching response banners
  if (!chapterDiffers && !versesDiffer) {
    return '$vulChap:$vulgateVerses';
  }
  if (chapterDiffers) {
    return '$vulChap ($modernChapter):$vulgateVerses';
  }
  return '$vulChap:$vulgateVerses ($trimmedVerses)';
}

/// Formats a Responsorial Psalm or Canticle header citation according to
/// [numberingSystem], standardizing Psalm citations to singular `"Psalm"` and
/// mapping Modern/Lectionary chapter and verse numbers consistently with
/// Vulgate, Modern, or compact Dual notation (e.g., `Psalm 83 (84):3, 4, 5-6a`).
String formatLectionaryPsalmCitation({
  required int bookNumber,
  required String bookName,
  required int defaultChapter,
  required String defaultVerseRange,
  required String citation,
  required BibleNumberingSystem numberingSystem,
}) {
  final trimmed = citation.trim();
  if (bookNumber != 21) {
    final colonIdx = trimmed.indexOf(':');
    if (colonIdx != -1) {
      final beforeColon = trimmed.substring(0, colonIdx).trim();
      final chapMatch = _trailingDigitsRegex.firstMatch(beforeColon);
      if (chapMatch != null) {
        final prefix = beforeColon.substring(0, chapMatch.start).trim();
        if (prefix.isNotEmpty &&
            prefix.toLowerCase() != bookName.toLowerCase()) {
          return '$bookName ${beforeColon.substring(chapMatch.start)}${trimmed.substring(colonIdx)}';
        }
      }
    }
    return trimmed;
  }

  final body = trimmed.replaceFirst(_psalmPrefixRegex, '').trim();
  if (body.isEmpty) {
    return trimmed;
  }

  final segments = body.split(';');
  final formattedSegments = <String>[];
  int? lastModernChapter;

  for (int i = 0; i < segments.length; i++) {
    final seg = segments[i].trim();
    if (seg.isEmpty) continue;
    final colonIdx = seg.indexOf(':');
    int modernChap;
    String versePart;
    if (colonIdx != -1) {
      final chapStr = seg.substring(0, colonIdx).trim();
      modernChap =
          int.tryParse(
            _trailingDigitsRegex.firstMatch(chapStr)?.group(0) ?? '',
          ) ??
          defaultChapter;
      versePart = seg.substring(colonIdx + 1).trim();
    } else if (lastModernChapter != null) {
      modernChap = lastModernChapter;
      versePart = seg;
    } else {
      modernChap = defaultChapter;
      versePart = defaultVerseRange.trim();
    }
    lastModernChapter = modernChap;

    formattedSegments.add(
      _formatPsalmChapterSegment(
        modernChapter: modernChap,
        versePart: versePart,
        numberingSystem: numberingSystem,
      ),
    );
  }

  if (formattedSegments.isEmpty) {
    return 'Psalm $body';
  }
  return 'Psalm ${formattedSegments.join('; ')}';
}

/// Formats one or more resolved response verses (in canonical Vulgate
/// coordinates) for the Responsorial Psalm `R.` banner using the same singular
/// `"Psalm"` naming and Vulgate/Modern/Dual convention as
/// [formatLectionaryPsalmCitation].
String formatPsalmResponseCitation({
  required int bookNumber,
  required String bookName,
  required List<({int chapter, int verse})> vulgateCoords,
  required BibleNumberingSystem numberingSystem,
}) {
  if (vulgateCoords.isEmpty) return '';

  final displayBook = standardizedPsalmBookName(bookNumber, bookName);
  final sorted = List<({int chapter, int verse})>.from(vulgateCoords)
    ..sort((a, b) {
      final chapCmp = a.chapter.compareTo(b.chapter);
      return chapCmp != 0 ? chapCmp : a.verse.compareTo(b.verse);
    });

  // Group into contiguous runs within each Vulgate chapter
  final runs = <List<({int chapter, int verse})>>[];
  for (final coord in sorted) {
    if (runs.isNotEmpty) {
      final prev = runs.last.last;
      if (prev.chapter == coord.chapter && coord.verse == prev.verse + 1) {
        runs.last.add(coord);
        continue;
      }
    }
    runs.add([coord]);
  }

  String formatVerseRuns(List<List<({int chapter, int verse})>> chapterRuns) {
    return chapterRuns
        .map(
          (r) => r.length == 1
              ? '${r.first.verse}'
              : '${r.first.verse}-${r.last.verse}',
        )
        .join(', ');
  }

  // Group runs by Vulgate chapter so same-chapter disjoint runs collapse cleanly
  final runsByVulgateChapter = <int, List<List<({int chapter, int verse})>>>{};
  for (final run in runs) {
    runsByVulgateChapter.putIfAbsent(run.first.chapter, () => []).add(run);
  }

  final segmentStrings = <String>[];
  for (final entry in runsByVulgateChapter.entries) {
    final vulChap = entry.key;
    final chapterRuns = entry.value;
    final vulVerseStr = formatVerseRuns(chapterRuns);

    if (numberingSystem == BibleNumberingSystem.vulgate) {
      segmentStrings.add('$vulChap:$vulVerseStr');
      continue;
    }

    // Map each coordinate in this Vulgate chapter to Modern coordinates
    final modernCoords = [
      for (final r in chapterRuns)
        for (final c in r)
          BibleVerseResolver.vulgateToMasoreticVerse(
            bookNumber: bookNumber,
            chapter: c.chapter,
            verse: c.verse,
          ),
    ];
    final modernRunsByChapter = <int, List<List<({int chapter, int verse})>>>{};
    for (final mc in modernCoords) {
      final list = modernRunsByChapter.putIfAbsent(mc.chapter, () => []);
      if (list.isNotEmpty && mc.verse == list.last.last.verse + 1) {
        list.last.add(mc);
      } else {
        list.add([mc]);
      }
    }

    final modernSegments = [
      for (final mEntry in modernRunsByChapter.entries)
        '${mEntry.key}:${formatVerseRuns(mEntry.value)}',
    ];
    final modernStr = modernSegments.join('; ');

    if (numberingSystem == BibleNumberingSystem.modern) {
      segmentStrings.add(modernStr);
      continue;
    }

    // Dual mode
    if (modernRunsByChapter.length == 1) {
      final modChap = modernRunsByChapter.keys.first;
      final modVerseStr = formatVerseRuns(modernRunsByChapter.values.first);
      final chapterDiffers = vulChap != modChap;
      final versesDiffer = vulVerseStr != modVerseStr;
      if (!chapterDiffers && !versesDiffer) {
        segmentStrings.add('$vulChap:$vulVerseStr');
      } else if (chapterDiffers && !versesDiffer) {
        segmentStrings.add('$vulChap ($modChap):$vulVerseStr');
      } else if (!chapterDiffers && versesDiffer) {
        segmentStrings.add('$vulChap:$vulVerseStr ($modVerseStr)');
      } else {
        segmentStrings.add('$vulChap:$vulVerseStr ($modChap:$modVerseStr)');
      }
    } else {
      segmentStrings.add('$vulChap:$vulVerseStr ($modernStr)');
    }
  }

  return '$displayBook ${segmentStrings.join('; ')}';
}
