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
final RegExp _singleRangeRegex = RegExp(
  r'^(\d+)([a-zA-Z]*)\s*[-–—]\s*(\d+)([a-zA-Z]*)$',
);

/// Returns the standardized display book name for Responsorial Psalm headers
/// and response banners (`"Psalm"` singular for Book 21, otherwise [bookName]).
String standardizedPsalmBookName(int bookNumber, String bookName) {
  return bookNumber == 21 ? 'Psalm' : bookName;
}

String _formatNonPsalmChapterSegment({
  required int bookNumber,
  required int chapter,
  required String versePart,
  required BibleNumberingSystem numberingSystem,
}) {
  final trimmedVerses = versePart.trim();
  final isWholeChapter =
      trimmedVerses.isEmpty || trimmedVerses.toLowerCase() == 'all';
  if (isWholeChapter) {
    return '$chapter';
  }

  // Resolve each verse number in the lectionary citation to Vulgate and Modern
  // coordinates so shifted canticles (e.g., Jonah 2) match their banner & rows.
  final vulgateVerses = trimmedVerses.replaceAllMapped(_verseIntegerRegex, (m) {
    final v = int.parse(m.group(0)!);
    final mapped = BibleVerseResolver.mapLectionaryToVulgateRanges(
      bookNumber: bookNumber,
      chapter: chapter,
      verses: [v],
    ).first;
    return '${mapped.verses.first}';
  });
  final modernVerses = trimmedVerses.replaceAllMapped(_verseIntegerRegex, (m) {
    final v = int.parse(m.group(0)!);
    final vul = BibleVerseResolver.mapLectionaryToVulgateRanges(
      bookNumber: bookNumber,
      chapter: chapter,
      verses: [v],
    ).first;
    final mod = BibleVerseResolver.vulgateToMasoreticVerse(
      bookNumber: bookNumber,
      chapter: vul.chapter,
      verse: vul.verses.first,
    );
    return '${mod.verse}';
  });

  switch (numberingSystem) {
    case BibleNumberingSystem.vulgate:
      return '$chapter:$vulgateVerses';
    case BibleNumberingSystem.modern:
      return '$chapter:$modernVerses';
    case BibleNumberingSystem.dual:
      if (vulgateVerses == modernVerses) {
        return '$chapter:$vulgateVerses';
      }
      return '$chapter:$vulgateVerses ($modernVerses)';
  }
}

/// Formats a single Modern Psalm segment whose verses span two Vulgate chapters
/// (specifically Modern Psalm 116 crossing v.9/10 -> Vulgate 114/115, or
/// Modern Psalm 147 crossing v.11/12 -> Vulgate 146/147).
String _formatSplitPsalmSegment({
  required int modernChapter,
  required String trimmedVerses,
  required BibleNumberingSystem numberingSystem,
}) {
  final splitThreshold = modernChapter == 116 ? 9 : 11;
  final groupsByVulChap = <int, List<String>>{};

  void addGroup(String group) {
    final g = group.trim();
    if (g.isEmpty) return;
    final rangeMatch = _singleRangeRegex.firstMatch(g);
    if (rangeMatch != null) {
      final start = int.parse(rangeMatch.group(1)!);
      final startSuffix = rangeMatch.group(2)!;
      final end = int.parse(rangeMatch.group(3)!);
      final endSuffix = rangeMatch.group(4)!;
      if (start <= splitThreshold && end > splitThreshold) {
        addGroup('$start$startSuffix-$splitThreshold');
        addGroup('${splitThreshold + 1}-$end$endSuffix');
        return;
      }
    }
    int? targetVulChap;
    final mappedGroup = g.replaceAllMapped(_verseIntegerRegex, (m) {
      final v = int.parse(m.group(0)!);
      final mapped = BibleVerseResolver.mapLectionaryToVulgateRanges(
        bookNumber: 21,
        chapter: modernChapter,
        verses: [v],
      ).first;
      targetVulChap ??= mapped.chapter;
      return '${mapped.verses.first}';
    });
    final chap =
        targetVulChap ??
        BibleVerseResolver.masoreticToVulgatePsalm(modernChapter);
    groupsByVulChap.putIfAbsent(chap, () => []).add(mappedGroup);
  }

  for (final rawGroup in trimmedVerses.split(',')) {
    addGroup(rawGroup);
  }

  final vulgateStr = [
    for (final entry in groupsByVulChap.entries)
      '${entry.key}:${entry.value.join(', ')}',
  ].join('; ');

  if (numberingSystem == BibleNumberingSystem.vulgate) {
    return vulgateStr;
  }
  return '$vulgateStr ($modernChapter:$trimmedVerses)';
}

String _formatPsalmChapterSegment({
  required int modernChapter,
  required String versePart,
  required BibleNumberingSystem numberingSystem,
}) {
  final trimmedVerses = versePart.trim();
  final isWholeChapter =
      trimmedVerses.isEmpty || trimmedVerses.toLowerCase() == 'all';

  if (isWholeChapter) {
    if (numberingSystem == BibleNumberingSystem.modern) {
      return '$modernChapter';
    }
    final vulChap = BibleVerseResolver.masoreticToVulgatePsalm(modernChapter);
    if (numberingSystem == BibleNumberingSystem.vulgate ||
        vulChap == modernChapter) {
      return '$vulChap';
    }
    return '$vulChap ($modernChapter)';
  }

  if (numberingSystem == BibleNumberingSystem.modern) {
    return '$modernChapter:$trimmedVerses';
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

  if (mappedChapters.length > 1 &&
      (modernChapter == 116 || modernChapter == 147)) {
    return _formatSplitPsalmSegment(
      modernChapter: modernChapter,
      trimmedVerses: trimmedVerses,
      numberingSystem: numberingSystem,
    );
  }

  final vulChap = mappedChapters.length == 1
      ? mappedChapters.first
      : BibleVerseResolver.masoreticToVulgatePsalm(modernChapter);
  final chapterDiffers = vulChap != modernChapter;
  final versesDiffer = vulgateVerses != trimmedVerses;

  if (numberingSystem == BibleNumberingSystem.vulgate) {
    return '$vulChap:$vulgateVerses';
  }

  // Dual mode: 4-way compact Vulgate (Modern) notation matching response banners
  if (!chapterDiffers && !versesDiffer) {
    return '$vulChap:$vulgateVerses';
  }
  if (chapterDiffers && !versesDiffer) {
    return '$vulChap ($modernChapter):$vulgateVerses';
  }
  if (!chapterDiffers && versesDiffer) {
    return '$vulChap:$vulgateVerses ($trimmedVerses)';
  }
  return '$vulChap:$vulgateVerses ($modernChapter:$trimmedVerses)';
}

/// Formats a Responsorial Psalm or Canticle header citation according to
/// [numberingSystem], standardizing Psalm citations to singular `"Psalm"` and
/// mapping Modern/Lectionary chapter and verse numbers consistently with
/// Vulgate, Modern, or compact Dual notation (e.g., `Psalm 83 (84):3, 4, 5-6a`
/// or `Psalm 115:3-4, 6-7, 8-9 (116:12-13, 15-16, 17-18)`).
String formatLectionaryPsalmCitation({
  required int bookNumber,
  required String bookName,
  required int defaultChapter,
  required String defaultVerseRange,
  required String citation,
  required BibleNumberingSystem numberingSystem,
}) {
  final orIndex = citation.toLowerCase().indexOf(' or ');
  final trimmed = (orIndex != -1 ? citation.substring(0, orIndex) : citation)
      .trim();
  final displayBook = standardizedPsalmBookName(bookNumber, bookName);

  if (bookNumber != 21) {
    final colonIdx = trimmed.indexOf(':');
    if (colonIdx != -1) {
      final beforeColon = trimmed.substring(0, colonIdx).trim();
      final chapMatch = _trailingDigitsRegex.firstMatch(beforeColon);
      if (chapMatch != null) {
        final chap = int.tryParse(chapMatch.group(0)!) ?? defaultChapter;
        final versePart = trimmed.substring(colonIdx + 1).trim();
        final formatted = _formatNonPsalmChapterSegment(
          bookNumber: bookNumber,
          chapter: chap,
          versePart: versePart,
          numberingSystem: numberingSystem,
        );
        return '$displayBook $formatted';
      }
    }
    return trimmed;
  }

  final body = trimmed.replaceFirst(_psalmPrefixRegex, '').trim();
  if (body.isEmpty) {
    return trimmed;
  }

  // Handle dash-crossing multi-chapter citations (e.g. "Psalm 42:2-43:4")
  final crossingMatch = _chapterCrossingRegex.firstMatch(body);
  if (crossingMatch != null && !body.contains(';')) {
    final left = body.substring(0, crossingMatch.start).trim();
    final right = body.substring(crossingMatch.start + 1).trim();
    final leftColon = left.indexOf(':');
    final rightColon = right.indexOf(':');
    if (leftColon != -1 && rightColon != -1) {
      final startChap =
          int.tryParse(left.substring(0, leftColon).trim()) ?? defaultChapter;
      final startVerses = left.substring(leftColon + 1).trim();
      final endChap = int.tryParse(crossingMatch.group(1)!) ?? startChap;
      final endVerses = right.substring(rightColon + 1).trim();

      if (numberingSystem == BibleNumberingSystem.modern) {
        return '$displayBook $startChap:$startVerses-$endChap:$endVerses';
      }
      final leftVul = _formatPsalmChapterSegment(
        modernChapter: startChap,
        versePart: startVerses,
        numberingSystem: BibleNumberingSystem.vulgate,
      );
      final rightVul = _formatPsalmChapterSegment(
        modernChapter: endChap,
        versePart: endVerses,
        numberingSystem: BibleNumberingSystem.vulgate,
      );
      final vulCombined = '$leftVul-$rightVul';
      if (numberingSystem == BibleNumberingSystem.vulgate) {
        return '$displayBook $vulCombined';
      }
      final modCombined = '$startChap:$startVerses-$endChap:$endVerses';
      if (vulCombined == modCombined) {
        return '$displayBook $vulCombined';
      }
      return '$displayBook $vulCombined ($modCombined)';
    }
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
    return '$displayBook $body';
  }
  return '$displayBook ${formattedSegments.join('; ')}';
}

/// Formats one or more resolved response verses (in canonical Vulgate
/// coordinates) for the Responsorial Psalm `R.` banner using the same singular
/// `"Psalm"` naming and Vulgate/Modern/Dual convention as
/// [formatLectionaryPsalmCitation].
///
/// When [modernCoordsOverride] is supplied (for example when Modern Psalm 56
/// shifts to Vulgate Psalm 55 with a non-invertible CPDV superscription
/// offset), those exact Modern coordinates are used instead of inverting
/// [vulgateCoords] via [BibleVerseResolver.vulgateToMasoreticVerse].
String formatPsalmResponseCitation({
  required int bookNumber,
  required String bookName,
  required List<({int chapter, int verse})> vulgateCoords,
  required BibleNumberingSystem numberingSystem,
  List<({int chapter, int verse})>? modernCoordsOverride,
}) {
  if (vulgateCoords.isEmpty) return '';

  final displayBook = standardizedPsalmBookName(bookNumber, bookName);

  List<({int chapter, int verse})> sortAndDedupe(
    Iterable<({int chapter, int verse})> coords,
  ) {
    final sorted = coords.toList()
      ..sort((a, b) {
        final chapCmp = a.chapter.compareTo(b.chapter);
        return chapCmp != 0 ? chapCmp : a.verse.compareTo(b.verse);
      });
    final unique = <({int chapter, int verse})>[];
    for (final c in sorted) {
      if (unique.isEmpty ||
          unique.last.chapter != c.chapter ||
          unique.last.verse != c.verse) {
        unique.add(c);
      }
    }
    return unique;
  }

  Map<int, List<List<({int chapter, int verse})>>> groupRunsByChapter(
    List<({int chapter, int verse})> uniqueSorted,
  ) {
    final byChap = <int, List<List<({int chapter, int verse})>>>{};
    for (final coord in uniqueSorted) {
      final list = byChap.putIfAbsent(coord.chapter, () => []);
      if (list.isNotEmpty && coord.verse == list.last.last.verse + 1) {
        list.last.add(coord);
      } else {
        list.add([coord]);
      }
    }
    return byChap;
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

  String formatChapterMap(
    Map<int, List<List<({int chapter, int verse})>>> byChap,
  ) {
    return [
      for (final entry in byChap.entries)
        '${entry.key}:${formatVerseRuns(entry.value)}',
    ].join('; ');
  }

  final uniqueVulgate = sortAndDedupe(vulgateCoords);
  final runsByVulgateChapter = groupRunsByChapter(uniqueVulgate);

  if (numberingSystem == BibleNumberingSystem.vulgate) {
    return '$displayBook ${formatChapterMap(runsByVulgateChapter)}';
  }

  final hasOverride =
      modernCoordsOverride != null && modernCoordsOverride.isNotEmpty;
  final allModernCoords = hasOverride
      ? sortAndDedupe(modernCoordsOverride)
      : sortAndDedupe([
          for (final c in uniqueVulgate)
            BibleVerseResolver.vulgateToMasoreticVerse(
              bookNumber: bookNumber,
              chapter: c.chapter,
              verse: c.verse,
            ),
        ]);
  final allModernByChapter = groupRunsByChapter(allModernCoords);

  if (numberingSystem == BibleNumberingSystem.modern) {
    return '$displayBook ${formatChapterMap(allModernByChapter)}';
  }

  // Dual mode: if both Vulgate and Modern reside in a single chapter each,
  // use the 4-way compact notation; otherwise show full Vulgate (Modern).
  if (runsByVulgateChapter.length == 1 && allModernByChapter.length == 1) {
    final vulChap = runsByVulgateChapter.keys.first;
    final vulVerseStr = formatVerseRuns(runsByVulgateChapter.values.first);
    final modChap = allModernByChapter.keys.first;
    final modVerseStr = formatVerseRuns(allModernByChapter.values.first);

    final chapterDiffers = vulChap != modChap;
    final versesDiffer = vulVerseStr != modVerseStr;
    if (!chapterDiffers && !versesDiffer) {
      return '$displayBook $vulChap:$vulVerseStr';
    }
    if (chapterDiffers && !versesDiffer) {
      return '$displayBook $vulChap ($modChap):$vulVerseStr';
    }
    if (!chapterDiffers && versesDiffer) {
      return '$displayBook $vulChap:$vulVerseStr ($modVerseStr)';
    }
    return '$displayBook $vulChap:$vulVerseStr ($modChap:$modVerseStr)';
  }

  final vulStr = formatChapterMap(runsByVulgateChapter);
  final modStr = formatChapterMap(allModernByChapter);
  if (vulStr == modStr) {
    return '$displayBook $vulStr';
  }
  return '$displayBook $vulStr ($modStr)';
}

/// Canonical Vulgate coordinates for jumping from a Mass lectionary reading
/// to its full chapter context in the Bible reader.
class LectionaryBibleTarget {
  final int bookNumber;
  final int chapter;
  final int? startVerse;
  final int? endVerse;

  const LectionaryBibleTarget({
    required this.bookNumber,
    required this.chapter,
    this.startVerse,
    this.endVerse,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LectionaryBibleTarget &&
          runtimeType == other.runtimeType &&
          bookNumber == other.bookNumber &&
          chapter == other.chapter &&
          startVerse == other.startVerse &&
          endVerse == other.endVerse;

  @override
  int get hashCode => Object.hash(bookNumber, chapter, startVerse, endVerse);

  @override
  String toString() =>
      'LectionaryBibleTarget(bookNumber: $bookNumber, chapter: $chapter, startVerse: $startVerse, endVerse: $endVerse)';
}

/// Resolves a lectionary reading into canonical Vulgate coordinates for the
/// Bible reader, highlighting the first contiguous verse run in the starting
/// chapter so omitted verses are not highlighted.
LectionaryBibleTarget resolveReadingBibleTarget({
  required int bookNumber,
  required int defaultChapter,
  required String defaultVerseRange,
  required String citation,
}) {
  final ranges = resolveReadingRanges(
    bookNumber: bookNumber,
    defaultChapter: defaultChapter,
    defaultVerseRange: defaultVerseRange,
    citation: citation,
  );
  if (ranges.isEmpty) {
    final mapped = BibleVerseResolver.mapLectionaryToVulgateRanges(
      bookNumber: bookNumber,
      chapter: defaultChapter,
      verses: const [],
    );
    final targetChapter = mapped.isNotEmpty
        ? mapped.first.chapter
        : defaultChapter;
    return LectionaryBibleTarget(
      bookNumber: bookNumber,
      chapter: targetChapter,
    );
  }

  final first = ranges.first;
  final verses = first.verses;
  if (verses != null && verses.isNotEmpty) {
    final start = verses.first;
    var end = start;
    for (int i = 1; i < verses.length; i++) {
      if (verses[i] == end) {
        continue;
      }
      if (verses[i] == end + 1) {
        end = verses[i];
      } else {
        break;
      }
    }
    if (first.startVerseLimit != null && first.startVerseLimit == end + 1) {
      end = first.startVerseLimit!;
    }
    return LectionaryBibleTarget(
      bookNumber: bookNumber,
      chapter: first.chapter,
      startVerse: start,
      endVerse: end,
    );
  }

  if (first.startVerseLimit != null) {
    return LectionaryBibleTarget(
      bookNumber: bookNumber,
      chapter: first.chapter,
      startVerse: first.startVerseLimit,
      endVerse: first.startVerseLimit,
    );
  }

  if (first.endVerseLimit != null) {
    return LectionaryBibleTarget(
      bookNumber: bookNumber,
      chapter: first.chapter,
      startVerse: 1,
      endVerse: first.endVerseLimit,
    );
  }

  return LectionaryBibleTarget(bookNumber: bookNumber, chapter: first.chapter);
}
