import '../bible_citation_parser.dart';
import 'library_models.dart';

/// The display kind of a row produced by [LibraryPassageSegmenter].
enum LibraryDisplayRowKind { heading, qa, passage }

/// A single display row rendered inside `LibrarySectionView`.
///
/// Prose `'text'` [ContentItem]s are deterministically segmented into 1 or more
/// digestible thought-unit [LibraryDisplayRowKind.passage] rows, while
/// `'heading'` and `'qa'` items remain 1-to-1 with their source [ContentItem].
class LibraryDisplayRow {
  /// 0-based index in [SegmentedBookSection.rows].
  final int displayIndex;

  /// Original 0-based index into `BookSection.content`.
  final int sourceItemIndex;

  /// 0-based sub-passage index within `BookSection.content[sourceItemIndex]`.
  /// Always `0` for `heading`, `qa`, and unsplit `passage` rows.
  final int subIndex;

  /// Total number of display rows emitted for `BookSection.content[sourceItemIndex]`.
  final int subCount;

  /// Source [ContentItem] from `BookSection.content[sourceItemIndex]`.
  final ContentItem sourceItem;

  /// Whether this row renders as a heading, Q&A entry, or numbered prose passage.
  final LibraryDisplayRowKind kind;

  /// 1-based sequential verse-style passage number within the section for
  /// [LibraryDisplayRowKind.passage] rows; `null` for headings and Q&A rows.
  final int? passageNumber;

  /// Whether this passage starts a new paragraph (renders with a `¶` pilcrow
  /// and extra top paragraph spacing).
  final bool isParagraphStart;

  /// Cleaned text for `passage` and `heading` rows (empty string for `qa`).
  final String text;

  const LibraryDisplayRow({
    required this.displayIndex,
    required this.sourceItemIndex,
    required this.subIndex,
    required this.subCount,
    required this.sourceItem,
    required this.kind,
    required this.passageNumber,
    required this.isParagraphStart,
    required this.text,
  });
}

/// Deterministic segmented view of a [BookSection], preserving full round-trip
/// mapping between display rows and legacy `BookSection.content` item indices.
class SegmentedBookSection {
  final BookSection section;
  final List<ContentItem> contentSnapshot;
  final List<LibraryDisplayRow> rows;
  final int passageCount;
  final int paragraphCount;
  final int estimatedMinutes;

  /// Whether paragraph pilcrow (`¶`) markers and two-tier paragraph spacing
  /// should be shown for this section.
  ///
  /// `true` only when the section contains multi-row prose paragraphs with at
  /// least one mid-flow paragraph break and a moderate paragraph-to-passage
  /// ratio (`<= 70%`), avoiding pilcrow clutter on pre-versified texts (such
  /// as *1 Clement*, *The Didache*, or short aphoristic chapters).
  final bool showParagraphMarkers;

  /// Whether sequential paragraph prefixes (`1. `, `2. `, ...) were stripped
  /// from prose rows during segmentation.
  final bool strippedSequentialPrefixes;

  final Map<int, int> firstDisplayIndexBySourceItem;
  final Map<int, ({int start, int end})> displayRangeBySourceItem;
  final Map<int, int> firstDisplayIndexByQuestionNumber;

  const SegmentedBookSection._({
    required this.section,
    required this.contentSnapshot,
    required this.rows,
    required this.passageCount,
    required this.paragraphCount,
    required this.estimatedMinutes,
    required this.showParagraphMarkers,
    required this.strippedSequentialPrefixes,
    required this.firstDisplayIndexBySourceItem,
    required this.displayRangeBySourceItem,
    required this.firstDisplayIndexByQuestionNumber,
  });

  bool get _isValidForSection {
    final current = section.content;
    if (current.length != contentSnapshot.length) return false;
    for (int i = 0; i < current.length; i++) {
      if (!identical(current[i], contentSnapshot[i])) return false;
    }
    return true;
  }

  /// Returns the exact [displayIndex] for `(sourceItemIndex, subIndex)`,
  /// clamping [subIndex] safely to the valid sub-passage range of that item.
  int? displayIndexFor({int? itemIndex, int? subIndex, int? questionNumber}) {
    if (itemIndex != null) {
      final range = displayRangeBySourceItem[itemIndex];
      if (range != null) {
        if (subIndex == null || subIndex <= 0) {
          return range.start;
        }
        final target = range.start + subIndex;
        return target <= range.end ? target : range.end;
      }
    }
    if (questionNumber != null) {
      return firstDisplayIndexByQuestionNumber[questionNumber];
    }
    return null;
  }

  /// Resolves the inclusive display highlight range `[start, end]` for a
  /// navigation target.
  ///
  /// When [subIndex] is explicitly specified (e.g. a saved passage bookmark or
  /// comment on a specific sub-passage), only that single passage is
  /// highlighted. When [subIndex] is omitted and [highlightText] is provided
  /// (e.g. a thematic quote excerpt or search snippet), resolves the exact
  /// segmented sub-passage(s) containing [highlightText]—checking within
  /// [itemIndex] first and falling back to a strict match across the section
  /// when the excerpt comes from an adjacent item. Otherwise falls back to the
  /// full range of rows belonging to [itemIndex] or [questionNumber].
  ({int start, int end})? resolveHighlightRange({
    int? itemIndex,
    int? subIndex,
    int? questionNumber,
    String? highlightText,
  }) {
    final qIdx = questionNumber != null
        ? firstDisplayIndexByQuestionNumber[questionNumber]
        : null;

    // When a Q&A question number is explicitly requested (e.g. Baltimore
    // Catechism) and resolves to a canonical Q&A row in this section, lock
    // onto that exact row unless an explicit subIndex targets itemIndex.
    if (qIdx != null && subIndex == null) {
      return (start: qIdx, end: qIdx);
    }

    if (itemIndex != null) {
      final range = displayRangeBySourceItem[itemIndex];
      if (range != null) {
        if (subIndex != null) {
          final clamped = (range.start + subIndex).clamp(
            range.start,
            range.end,
          );
          return (start: clamped, end: clamped);
        }

        if (highlightText != null && highlightText.trim().isNotEmpty) {
          // Stage 1: Exact / punctuation-insensitive / ellipsis match inside itemIndex.
          final strictInItem = _matchHighlightRangeStrict(
            range.start,
            range.end,
            highlightText,
            minQueryLength: 3,
          );
          if (strictInItem != null) return strictInItem;

          // Stage 2: Strict match across the whole section (handles multi-paragraph
          // thematic windows where keyExcerpt comes from an adjacent itemIndex),
          // preferring the match closest to itemIndex if a phrase repeats.
          if (rows.length > (range.end - range.start + 1)) {
            final strictInSection = _matchHighlightRangeStrict(
              0,
              rows.length - 1,
              highlightText,
              minQueryLength: 20,
              preferredRow: range.start,
            );
            if (strictInSection != null) return strictInSection;
          }

          // Stage 3: Best word-overlap row within itemIndex.
          final fuzzyInItem = _matchHighlightRowByWords(
            range.start,
            range.end,
            highlightText,
          );
          if (fuzzyInItem != null) {
            return (start: fuzzyInItem, end: fuzzyInItem);
          }
        }
        return range;
      }
    }

    if (qIdx != null) {
      return (start: qIdx, end: qIdx);
    }

    if (highlightText != null &&
        highlightText.trim().isNotEmpty &&
        rows.isNotEmpty) {
      final strictInSection = _matchHighlightRangeStrict(
        0,
        rows.length - 1,
        highlightText,
        minQueryLength: 20,
      );
      if (strictInSection != null) return strictInSection;
    }

    return null;
  }

  static final RegExp _htmlTagRegex = RegExp(r'<[^>]+>');
  static final RegExp _edgeEllipsisRegex = RegExp(
    r'^(?:(?:\.\.\.|…)\s*)+|(?:\s*(?:\.\.\.|…))+$',
  );
  static final RegExp _internalEllipsisRegex = RegExp(r'(?:\.\.\.|…)');
  static final RegExp _whitespaceCollapseRegex = RegExp(r'\s+');
  static final RegExp _combiningMarksRegex = RegExp(
    r'[\u0300-\u036F\u1DC0-\u1DFF]',
  );
  static final RegExp _nonAlnumRegex = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
  static final RegExp _leadingNumericPrefixRegex = RegExp(r'^\d+\.\s+');

  static const Set<String> _fuzzyStopWords = {
    'that',
    'this',
    'with',
    'from',
    'they',
    'them',
    'their',
    'there',
    'these',
    'those',
    'which',
    'what',
    'when',
    'where',
    'have',
    'hath',
    'been',
    'were',
    'will',
    'shall',
    'should',
    'would',
    'could',
    'into',
    'unto',
    'upon',
    'also',
    'then',
    'than',
    'such',
    'more',
    'most',
    'some',
    'only',
    'very',
    'even',
    'both',
    'each',
    'much',
    'many',
    'other',
    'being',
    'through',
  };

  static String _stripHtmlAndEdgeEllipses(String input) {
    return input
        .replaceAll(_htmlTagRegex, ' ')
        .replaceAll('\u00A0', ' ')
        .trim()
        .replaceAll(_edgeEllipsisRegex, '')
        .replaceAll(_whitespaceCollapseRegex, ' ')
        .trim();
  }

  static String _foldLatinDiacriticsAndLigatures(String input) {
    final withoutCombining = input.replaceAll(_combiningMarksRegex, '');
    final sb = StringBuffer();
    for (int i = 0; i < withoutCombining.length; i++) {
      final ch = withoutCombining[i];
      switch (ch) {
        case 'æ':
          sb.write('ae');
        case 'œ':
          sb.write('oe');
        case 'ß':
          sb.write('ss');
        case 'à':
        case 'á':
        case 'â':
        case 'ã':
        case 'ä':
        case 'å':
        case 'ā':
          sb.write('a');
        case 'è':
        case 'é':
        case 'ê':
        case 'ë':
        case 'ē':
          sb.write('e');
        case 'ì':
        case 'í':
        case 'î':
        case 'ï':
        case 'ī':
          sb.write('i');
        case 'ò':
        case 'ó':
        case 'ô':
        case 'õ':
        case 'ö':
        case 'ø':
        case 'ō':
          sb.write('o');
        case 'ù':
        case 'ú':
        case 'û':
        case 'ü':
        case 'ū':
          sb.write('u');
        case 'ç':
          sb.write('c');
        case 'ñ':
          sb.write('n');
        case 'ý':
        case 'ÿ':
          sb.write('y');
        default:
          sb.write(ch);
      }
    }
    return sb.toString();
  }

  static String _normalizeForMatching(String input) {
    return _stripHtmlAndEdgeEllipses(input)
        .replaceAll('\u2018', "'")
        .replaceAll('\u2019', "'")
        .replaceAll('\u201C', '"')
        .replaceAll('\u201D', '"')
        .replaceAll('\u2013', '-')
        .replaceAll('\u2014', '-')
        .toLowerCase();
  }

  static String _normalizeAlnum(String input) {
    return _foldLatinDiacriticsAndLigatures(_normalizeForMatching(input))
        .replaceAll(_nonAlnumRegex, ' ')
        .replaceAll(_whitespaceCollapseRegex, ' ')
        .trim();
  }

  String _rowSearchText(LibraryDisplayRow row) {
    if (row.kind == LibraryDisplayRowKind.qa) {
      final parts = <String>[
        if (row.sourceItem.question != null) row.sourceItem.question!,
        if (row.sourceItem.answer != null) row.sourceItem.answer!,
        if (row.sourceItem.explanation != null) row.sourceItem.explanation!,
        row.text,
      ];
      return parts.join(' ');
    }
    return row.text;
  }

  _NormalizedRowBuffer _buildNormalizedBuffer(
    int startRow,
    int endRow,
    String Function(String) normalizer,
  ) {
    final spans = <({int rowIdx, int charStart, int charEnd})>[];
    final buffer = StringBuffer();
    for (int d = startRow; d <= endRow; d++) {
      final normRow = normalizer(_rowSearchText(rows[d]));
      if (normRow.isEmpty) continue;
      if (buffer.isNotEmpty) buffer.write(' ');
      final cStart = buffer.length;
      buffer.write(normRow);
      spans.add((rowIdx: d, charStart: cStart, charEnd: buffer.length));
    }
    return _NormalizedRowBuffer(buffer.toString(), spans);
  }

  List<String> _buildQueryCandidates(String highlightText) {
    final cleaned = _stripHtmlAndEdgeEllipses(highlightText);
    if (cleaned.isEmpty) return const [];
    final candidates = <String>[cleaned];
    if (strippedSequentialPrefixes) {
      final match = _leadingNumericPrefixRegex.firstMatch(cleaned);
      if (match != null && match.end < cleaned.length) {
        final withoutPrefix = cleaned.substring(match.end).trimLeft();
        if (withoutPrefix.isNotEmpty && withoutPrefix != cleaned) {
          candidates.add(withoutPrefix);
        }
      }
    }
    return candidates;
  }

  ({int start, int end})? _matchHighlightRangeStrict(
    int startRow,
    int endRow,
    String highlightText, {
    int minQueryLength = 1,
    int? preferredRow,
  }) {
    final candidates = _buildQueryCandidates(highlightText);
    if (candidates.isEmpty) return null;

    // Pass 1: Normalized text contiguous match (built once across startRow..endRow).
    final exactBuffer = _buildNormalizedBuffer(
      startRow,
      endRow,
      _normalizeForMatching,
    );
    for (final candidate in candidates) {
      final normQuery = _normalizeForMatching(candidate);
      final exact = exactBuffer.findMatch(
        normQuery,
        minQueryLength: minQueryLength,
        preferredRow: preferredRow,
      );
      if (exact != null) return exact;
    }

    // Pass 2: Punctuation-insensitive Unicode/diacritic-folded contiguous match
    // (buffer built once and reused for Pass 3).
    final alnumBuffer = _buildNormalizedBuffer(
      startRow,
      endRow,
      _normalizeAlnum,
    );
    for (final candidate in candidates) {
      final normQuery = _normalizeAlnum(candidate);
      final alnum = alnumBuffer.findMatch(
        normQuery,
        minQueryLength: minQueryLength,
        preferredRow: preferredRow,
      );
      if (alnum != null) return alnum;
    }

    // Pass 3: Snippets with genuine internal ellipses ("..."), reusing alnumBuffer.
    final chunkMinLen = minQueryLength > 12 ? minQueryLength : 12;
    for (final candidate in candidates) {
      if (!_internalEllipsisRegex.hasMatch(candidate)) continue;
      final chunks = candidate
          .split(_internalEllipsisRegex)
          .map(_normalizeAlnum)
          .where((c) => c.length >= chunkMinLen)
          .toList(growable: false);
      if (chunks.length < 2) continue;

      int? firstRow;
      int? lastRow;
      for (final chunk in chunks) {
        final m = alnumBuffer.findMatch(
          chunk,
          minQueryLength: chunkMinLen,
          minRow: lastRow ?? startRow,
          preferredRow: firstRow == null ? preferredRow : lastRow,
        );
        if (m != null) {
          firstRow ??= m.start;
          lastRow = (lastRow == null || m.end > lastRow) ? m.end : lastRow;
        }
      }
      if (firstRow != null && lastRow != null) {
        if (lastRow - firstRow <= 5) {
          return (start: firstRow, end: lastRow);
        }
        // If separate chunks matched far apart across a long section,
        // anchor on the longest chunk instead of highlighting a huge span.
        final sortedByLength = List<String>.from(chunks)
          ..sort((a, b) => b.length.compareTo(a.length));
        for (final chunk in sortedByLength) {
          final m = alnumBuffer.findMatch(
            chunk,
            minQueryLength: chunkMinLen,
            preferredRow: preferredRow,
          );
          if (m != null) return m;
        }
      }
    }

    return null;
  }

  int? _matchHighlightRowByWords(
    int startRow,
    int endRow,
    String highlightText,
  ) {
    if (startRow >= endRow) return null;
    final allTokens = _normalizeAlnum(
      highlightText,
    ).split(' ').where((w) => w.isNotEmpty).toList();
    final contentTokens = allTokens
        .where((w) => w.length >= 4 && !_fuzzyStopWords.contains(w))
        .toSet();
    final longTokens = allTokens.where((w) => w.length >= 4).toSet();
    final queryWords = contentTokens.length >= 2
        ? contentTokens
        : (longTokens.length >= 2 ? longTokens : allTokens.toSet());
    if (queryWords.isEmpty) return null;

    int? bestRow;
    int bestScore = 0;
    for (int d = startRow; d <= endRow; d++) {
      final rowWords = _normalizeAlnum(
        _rowSearchText(rows[d]),
      ).split(' ').toSet();
      int score = 0;
      for (final w in queryWords) {
        if (rowWords.contains(w)) score++;
      }
      if (score > bestScore) {
        bestScore = score;
        bestRow = d;
      }
    }
    final minMatches = queryWords.length == 1
        ? 1
        : (queryWords.length * 0.4).ceil().clamp(2, queryWords.length);
    if (bestRow != null && bestScore >= minMatches) {
      return bestRow;
    }
    return null;
  }

  /// Finds the best matching [subIndex] within [sourceItemIndex] for a search
  /// query composed of lowercase [queryWords], or `0` if none matches better.
  int findMatchingSubIndex(int sourceItemIndex, List<String> queryWords) {
    final range = displayRangeBySourceItem[sourceItemIndex];
    if (range == null || range.start == range.end || queryWords.isEmpty) {
      return 0;
    }
    int bestSub = 0;
    int bestScore = -1;
    for (int d = range.start; d <= range.end; d++) {
      final lower = rows[d].text.toLowerCase();
      int score = 0;
      for (final w in queryWords) {
        if (lower.contains(w)) score++;
      }
      if (score == queryWords.length) {
        return rows[d].subIndex;
      }
      if (score > bestScore) {
        bestScore = score;
        bestSub = rows[d].subIndex;
      }
    }
    return bestSub;
  }
}

class _NormalizedRowBuffer {
  static final RegExp _wordCharRegex = RegExp(r'[\p{L}\p{N}]', unicode: true);

  final String joined;
  final List<({int rowIdx, int charStart, int charEnd})> spans;

  const _NormalizedRowBuffer(this.joined, this.spans);

  bool _isWordBoundary(int charStart, int charEndExclusive) {
    final startOk =
        charStart == 0 || !_wordCharRegex.hasMatch(joined[charStart - 1]);
    if (!startOk) return false;
    final endOk =
        charEndExclusive >= joined.length ||
        !_wordCharRegex.hasMatch(joined[charEndExclusive]);
    return endOk;
  }

  ({int start, int end})? _spanRangeFor(int matchStartChar, int matchEndChar) {
    int? firstRow;
    int? lastRow;
    for (final span in spans) {
      if (span.charEnd <= matchStartChar) continue;
      if (span.charStart > matchEndChar) break;
      firstRow ??= span.rowIdx;
      lastRow = span.rowIdx;
    }
    if (firstRow == null || lastRow == null) return null;
    return (start: firstRow, end: lastRow);
  }

  ({int start, int end})? findMatch(
    String normQuery, {
    int minQueryLength = 1,
    int? minRow,
    int? preferredRow,
  }) {
    if (normQuery.length < minQueryLength || spans.isEmpty) return null;

    int searchFrom = 0;
    if (minRow != null) {
      int? offset;
      for (final span in spans) {
        if (span.rowIdx >= minRow) {
          offset = span.charStart;
          break;
        }
      }
      if (offset == null) return null;
      searchFrom = offset;
    }

    ({int start, int end})? bestBoundary;
    int bestBoundaryDist = 1 << 30;
    ({int start, int end})? bestRaw;
    int bestRawDist = 1 << 30;

    int pos = searchFrom;
    while (pos <= joined.length - normQuery.length) {
      final idx = joined.indexOf(normQuery, pos);
      if (idx < 0) break;
      final endExclusive = idx + normQuery.length;
      final range = _spanRangeFor(idx, endExclusive - 1);
      if (range != null) {
        final dist = preferredRow != null
            ? (range.start - preferredRow).abs()
            : 0;
        if (_isWordBoundary(idx, endExclusive)) {
          final isBetter =
              bestBoundary == null ||
              dist < bestBoundaryDist ||
              (dist == bestBoundaryDist &&
                  preferredRow != null &&
                  bestBoundary.start < preferredRow &&
                  range.start >= preferredRow);
          if (isBetter) {
            bestBoundary = range;
            bestBoundaryDist = dist;
            if (preferredRow == null || dist == 0) {
              return bestBoundary;
            }
          }
        } else {
          final isBetterRaw =
              bestRaw == null ||
              dist < bestRawDist ||
              (dist == bestRawDist &&
                  preferredRow != null &&
                  bestRaw.start < preferredRow &&
                  range.start >= preferredRow);
          if (isBetterRaw) {
            bestRaw = range;
            bestRawDist = dist;
          }
        }
      }
      pos = idx + 1;
    }

    if (bestBoundary != null) return bestBoundary;
    // Allow raw substring fallback only for longer snippets (e.g. clipped KWIC
    // excerpts); short queries must match on word boundaries to avoid mid-word
    // false positives like "son" matching "person".
    return normQuery.length >= 12 ? bestRaw : null;
  }
}

/// Pure-Dart deterministic segmenter that transforms prose [BookSection] items
/// into Bible-style numbered thought-unit passages while preserving paragraph
/// boundaries, Q&A items, headings, and source-index compatibility.
class LibraryPassageSegmenter {
  const LibraryPassageSegmenter._();

  /// Maximum combined character count when merging short sentences into a
  /// thought-unit.
  static const int targetMaxUnitChars = 320;

  /// Sentences shorter than this threshold invite merging with the following
  /// sentence (provided the combined unit stays within [targetMaxUnitChars]).
  static const int shortBufferThreshold = 185;

  /// Very short sentences (e.g., `"He answered:"`) are merged into the current
  /// buffer even if the buffer is moderately full, up to [softMergeCeiling].
  static const int tinySentenceThreshold = 65;
  static const int softMergeCeiling = 380;

  /// A single sentence longer than this (common in 19th-century patristic
  /// translations) is gracefully split at a strong clause boundary
  /// (`;`, `:`, `—`, `--`, or fallback `,`).
  static const int maxSingleSentenceChars = 480;

  /// Maximum length of a parenthetical / bracketed span within which sentence
  /// splits are suppressed. Longer or unmatched openers are ignored so a stray
  /// `(` or `[` never disables segmentation for the rest of a paragraph.
  static const int maxEnclosedDelimiterSpan = 220;

  /// Unbroken source paragraphs yielding at least this many thought-units get
  /// gentle visual paragraph breaks every 4–5 units.
  static const int softBreakMinUnits = 7;

  static final Expando<SegmentedBookSection> _cache =
      Expando<SegmentedBookSection>('SegmentedBookSection');

  static final RegExp _leadingNumberRegex = RegExp(r'^(\d+)\.\s+');
  static final RegExp _multiSpaceRegex = RegExp(r'\s+');
  static final RegExp _leadingNonAlnumRegex = RegExp(r'^[^A-Za-z0-9]+');
  static final RegExp _allDigitsRegex = RegExp(r'^\d+$');
  static final RegExp _romanNumeralRegex = RegExp(
    r'^(?:M{0,3})(?:CM|CD|D?C{0,3})(?:XC|XL|L?X{0,3})(?:IX|IV|V?I{0,3})$',
  );
  static final RegExp _leadingParenCitationRegex = RegExp(
    r'^(\([^)]{2,48}\)|\[[^\]]{2,48}\])(?:\s+(.*))?$',
    dotAll: true,
  );
  static final RegExp _digitInTextRegex = RegExp(r'\d');
  static final RegExp _scholarlyParenCitationRegex = RegExp(
    r'^[\(\[]\s*(?:cf|cfr|v|vv|ver|vs|ch|chap|lib|ep|cap|hom|serm|op|ibid|ib|p|pp|vol|q|qq|art|dist|can|sess|tr|seq)\.\s*\d',
    caseSensitive: false,
  );

  /// Unambiguous abbreviations that virtually never end a normal English
  /// sentence (honorifics, Latin scholarly abbreviations, and Scripture book
  /// abbreviations that do not collide with common English words).
  static const Set<String> _unambiguousAbbreviations = {
    // Honorifics & ecclesiastical titles
    'st', 'ss', 'bl', 'ven', 'fr', 'sr', 'br', 'mr', 'mrs', 'ms', 'dr',
    'rev', 'rt', 'msgr', 'card', 'abp', 'bp', 'pres', 'prof', 'mgr', 'hon',
    // Scholarly / Latin abbreviations
    'cf', 'cfr', 'seq', 'sq', 'sqq', 'eg', 'ie', 'viz', 'etc', 'al', 'ibid',
    'ib', 'op', 'cit', 'loc', 'q', 'qq', 'obj', 'ad', 'sc', 'dist',
    'hom', 'serm', 'lib', 'ep', 'c', 'cap', 'ch', 'chap', 'sec', 'sect',
    'v', 'vv', 'ver', 'vs', 'p', 'pp', 'f', 'ff', 'vol', 'vols', 'nos',
    'n', 'nn', 'tr', 'ed', 'eds', 'mss', 'fol', 'tit', 'sess',
    'conc', 'decr', 'bk', 'pt', 'resp', 'sol', 'arg', 'vid', 'vide',
    'comp', 'num', 'tom', 'col', 'cols', 'ser',
    // Unambiguous Scripture book abbreviations
    'gen', 'ex', 'exod', 'lev', 'deut', 'dt', 'josh', 'jos', 'judg', 'jg',
    'jgs', 'rth', 'sam', 'kgs', 'ki', 'reg', 'chr', 'chron', 'paral', 'neh',
    'tob', 'tb', 'jdt', 'esth', 'est', 'macc', 'mach', 'ps', 'pss', 'prov',
    'prv', 'eccl', 'eccles', 'cant', 'wis', 'wisd', 'sap', 'sir', 'ecclus',
    'isa', 'jer', 'lam', 'ezek', 'ez', 'dan', 'dn', 'hos', 'os',
    'obad', 'abd', 'jon', 'mic', 'mich', 'nah', 'hab', 'zeph', 'soph', 'hag',
    'agg', 'zech', 'zach', 'mal', 'matt', 'mt', 'mk', 'mrk', 'lk', 'luk',
    'jn', 'joh', 'rom', 'cor', 'gal', 'eph', 'phil', 'php', 'thess', 'th',
    'tim', 'philem', 'phlm', 'heb', 'jas', 'jac', 'pet', 'apoc',
    // Common abbreviations
    'a.d', 'b.c', 'b.c.e', 'c.e', 'e.g', 'i.e', 'a.m', 'p.m',
  };

  /// Abbreviations that collide with common English sentence-ending words
  /// (`is.`, `art.`, `can.`, `no.`, `acts.`, `bar.`, `fig.`, `par.`). Only
  /// treated as abbreviations when immediately followed by a digit or Roman
  /// numeral (e.g. `Is. 53:5`, `Art. 2`, `Can. 4`, `No. 3`).
  static const Set<String> _contextOnlyAbbreviations = {
    'is',
    'art',
    'can',
    'no',
    'acts',
    'bar',
    'fig',
    'par',
  };

  /// Returns the cached or newly computed [SegmentedBookSection] for [section].
  static SegmentedBookSection segmentSection(BookSection section) {
    final existing = _cache[section];
    if (existing != null && existing._isValidForSection) {
      return existing;
    }
    final computed = _computeSection(section);
    _cache[section] = computed;
    return computed;
  }

  static SegmentedBookSection _computeSection(BookSection section) {
    final stripScraperNumbers = shouldStripSequentialPrefixes(section);
    final rows = <LibraryDisplayRow>[];
    final firstBySource = <int, int>{};
    final rangeBySource = <int, ({int start, int end})>{};
    final firstByQuestion = <int, int>{};

    int nextPassageNumber = 1;
    int paragraphCount = 0;
    int sourceProseItemCount = 0;
    int softBreakCount = 0;
    int midFlowParagraphBreaks = 0;
    int totalWords = 0;
    bool hasSplitProseItem = false;
    String? previousPassageText;

    for (int i = 0; i < section.content.length; i++) {
      final item = section.content[i];
      if (item.type == 'heading') {
        previousPassageText = null;
        final displayIdx = rows.length;
        rows.add(
          LibraryDisplayRow(
            displayIndex: displayIdx,
            sourceItemIndex: i,
            subIndex: 0,
            subCount: 1,
            sourceItem: item,
            kind: LibraryDisplayRowKind.heading,
            passageNumber: null,
            isParagraphStart: false,
            text: (item.text ?? '').trim(),
          ),
        );
        firstBySource[i] = displayIdx;
        rangeBySource[i] = (start: displayIdx, end: displayIdx);
        continue;
      }

      if (item.type == 'qa') {
        previousPassageText = null;
        final displayIdx = rows.length;
        rows.add(
          LibraryDisplayRow(
            displayIndex: displayIdx,
            sourceItemIndex: i,
            subIndex: 0,
            subCount: 1,
            sourceItem: item,
            kind: LibraryDisplayRowKind.qa,
            passageNumber: null,
            isParagraphStart: false,
            text: '',
          ),
        );
        firstBySource[i] = displayIdx;
        rangeBySource[i] = (start: displayIdx, end: displayIdx);
        if (item.questionNumber != null) {
          firstByQuestion.putIfAbsent(item.questionNumber!, () => displayIdx);
        }
        continue;
      }

      // Prose item ('text' or fallback 'paragraph')
      var raw = (item.text ?? '').trim();
      if (raw.isEmpty) {
        continue;
      }
      if (stripScraperNumbers) {
        final match = _leadingNumberRegex.firstMatch(raw);
        if (match != null && match.end < raw.length) {
          raw = raw.substring(match.end).trimLeft();
        }
      }

      final units = segmentProseBlock(raw);
      if (units.isEmpty) {
        continue;
      }
      sourceProseItemCount++;
      if (units.length > 1) {
        hasSplitProseItem = true;
      }
      final softBreakIndices = _computeSoftParagraphBreakIndices(units.length);
      softBreakCount += softBreakIndices.length;

      final startDisplayIdx = rows.length;
      for (int sub = 0; sub < units.length; sub++) {
        final unitText = units[sub];
        final isContinuationOfPreviousItem =
            sub == 0 &&
            previousPassageText != null &&
            _isMidSentenceContinuation(previousPassageText, unitText);
        final isParaStart =
            (sub == 0 && !isContinuationOfPreviousItem) ||
            softBreakIndices.contains(sub);
        if (isParaStart) {
          paragraphCount++;
          if (previousPassageText != null) {
            midFlowParagraphBreaks++;
          }
        }
        totalWords += _countWords(unitText);

        rows.add(
          LibraryDisplayRow(
            displayIndex: rows.length,
            sourceItemIndex: i,
            subIndex: sub,
            subCount: units.length,
            sourceItem: item,
            kind: LibraryDisplayRowKind.passage,
            passageNumber: nextPassageNumber++,
            isParagraphStart: isParaStart,
            text: unitText,
          ),
        );
        previousPassageText = unitText;
      }
      final endDisplayIdx = rows.length - 1;
      firstBySource[i] = startDisplayIdx;
      rangeBySource[i] = (start: startDisplayIdx, end: endDisplayIdx);
    }

    final passageCount = nextPassageNumber - 1;
    final estimatedMinutes = totalWords == 0
        ? 0
        : ((totalWords + 199) ~/ 200).clamp(1, 999);
    // Use source prose item count (+ soft breaks) rather than post-continuation
    // paragraphCount so pre-versified texts with mid-sentence verse breaks do
    // not invert the ratio and turn pilcrows ON.
    final effectiveSourceParagraphs = sourceProseItemCount + softBreakCount;
    final showParagraphMarkers =
        hasSplitProseItem &&
        midFlowParagraphBreaks > 0 &&
        effectiveSourceParagraphs * 100 <= passageCount * 70;

    return SegmentedBookSection._(
      section: section,
      contentSnapshot: List<ContentItem>.unmodifiable(section.content),
      rows: List.unmodifiable(rows),
      passageCount: passageCount,
      paragraphCount: paragraphCount,
      estimatedMinutes: estimatedMinutes,
      showParagraphMarkers: showParagraphMarkers,
      strippedSequentialPrefixes: stripScraperNumbers,
      firstDisplayIndexBySourceItem: Map.unmodifiable(firstBySource),
      displayRangeBySourceItem: Map.unmodifiable(rangeBySource),
      firstDisplayIndexByQuestionNumber: Map.unmodifiable(firstByQuestion),
    );
  }

  /// Returns `true` when [nextText] is a mid-sentence continuation of
  /// [previousText] across pre-versified source items (e.g. Lightfoot's
  /// *1 Clement* / *Didache*, where one verse ends with `;` or `,` or the
  /// next begins with a lowercase word like `"and, being full..."`).
  ///
  /// Colons (`:`) and dashes (`—`, `-`) are intentionally excluded from the
  /// trailing punctuation check when [nextText] starts uppercase so paragraph-
  /// introducing colons/dashes (lists, dialogue, block quotes) keep their
  /// paragraph break.
  static bool _isMidSentenceContinuation(String previousText, String nextText) {
    final prevTrimmed = previousText.trimRight();
    final nextTrimmed = nextText.trimLeft();
    if (prevTrimmed.isEmpty || nextTrimmed.isEmpty) return false;

    int nextIdx = 0;
    while (nextIdx < nextTrimmed.length &&
        (_isOpeningQuote(nextTrimmed[nextIdx]) ||
            nextTrimmed[nextIdx] == '[')) {
      nextIdx++;
    }
    if (nextIdx < nextTrimmed.length) {
      final code = nextTrimmed.codeUnitAt(nextIdx);
      if (_isAsciiLower(code) ||
          code == 0xDF || // ß
          (code >= 0xE0 && code <= 0xFF && code != 0xF7) ||
          code == 0x0153) {
        return true;
      }
    }

    int prevIdx = prevTrimmed.length - 1;
    while (prevIdx >= 0 && _isClosingQuote(prevTrimmed[prevIdx])) {
      prevIdx--;
    }
    if (prevIdx >= 0) {
      final ch = prevTrimmed[prevIdx];
      if (ch == ';' || ch == ',') {
        return true;
      }
    }
    return false;
  }

  /// Detects section-wide sequential paragraph prefixes (`1. `, `2. `, `3. `)
  /// inserted by upstream text scrapers, without touching Q&A sections,
  /// resetting stanza lists, or embedded numbered lists inside unnumbered prose.
  static bool shouldStripSequentialPrefixes(BookSection section) {
    if (section.content.any((it) => it.type == 'qa')) {
      return false;
    }
    int expected = 1;
    int numberedCount = 0;
    int proseCount = 0;
    int firstNumberedProseIdx = -1;

    for (final item in section.content) {
      if (item.type == 'heading' || item.type == 'qa') continue;
      final txt = (item.text ?? '').trim();
      if (txt.isEmpty) continue;
      final currentProseIdx = proseCount++;
      final match = _leadingNumberRegex.firstMatch(txt);
      if (match == null) continue;
      final numVal = int.tryParse(match.group(1)!);
      if (numVal == null || numVal != expected) {
        return false;
      }
      if (firstNumberedProseIdx < 0) {
        firstNumberedProseIdx = currentProseIdx;
      }
      expected++;
      numberedCount++;
    }

    if (numberedCount == 0) return false;
    // Scraper paragraph numbering always starts at the opening of the section
    // (index 0, or index 1 after a single unnumbered salutation/intro line).
    if (firstNumberedProseIdx > 1) return false;
    // If only a single item is numbered in a multi-paragraph unnumbered
    // section, treat it as an intentional author label rather than scraper numbering.
    if (numberedCount == 1 && proseCount > 2) return false;
    return true;
  }

  /// Finds the best matching `subIndex` within a single prose item [rawText]
  /// for a search query composed of lowercase [queryWords].
  static int findMatchingSubIndexInProse(
    String rawText,
    List<String> queryWords, {
    bool stripLeadingNumber = false,
  }) {
    if (queryWords.isEmpty) return 0;
    var text = rawText.trim();
    if (stripLeadingNumber) {
      final match = _leadingNumberRegex.firstMatch(text);
      if (match != null && match.end < text.length) {
        text = text.substring(match.end).trimLeft();
      }
    }
    final units = segmentProseBlock(text);
    if (units.length <= 1) return 0;
    int bestSub = 0;
    int bestScore = -1;
    for (int sub = 0; sub < units.length; sub++) {
      final lower = units[sub].toLowerCase();
      int score = 0;
      for (final w in queryWords) {
        if (lower.contains(w)) score++;
      }
      if (score == queryWords.length) return sub;
      if (score > bestScore) {
        bestScore = score;
        bestSub = sub;
      }
    }
    return bestSub;
  }

  /// Splits a single prose paragraph into balanced 1–2 sentence thought-units.
  static List<String> segmentProseBlock(String text) {
    final normalized = text.trim().replaceAll(_multiSpaceRegex, ' ');
    if (normalized.isEmpty) return const [];

    final rawSentences = splitSentences(normalized);
    if (rawSentences.isEmpty) return [normalized];

    // Sub-divide ultra-long single sentences (common in 19th-c. translations).
    final balancedSentences = <String>[];
    for (final sentence in rawSentences) {
      if (sentence.length > maxSingleSentenceChars) {
        balancedSentences.addAll(_splitLongSentence(sentence));
      } else {
        balancedSentences.add(sentence);
      }
    }

    // Group consecutive short sentences into balanced ~200–320 char units.
    final units = <String>[];
    String buffer = '';
    for (final s in balancedSentences) {
      if (buffer.isEmpty) {
        buffer = s;
      } else {
        final combinedLen = buffer.length + 1 + s.length;
        final shouldMergeStandard =
            combinedLen <= targetMaxUnitChars &&
            buffer.length < shortBufferThreshold;
        final shouldMergeTiny =
            s.length < tinySentenceThreshold && combinedLen <= softMergeCeiling;
        if (shouldMergeStandard || shouldMergeTiny) {
          buffer = '$buffer $s';
        } else {
          units.add(buffer);
          buffer = s;
        }
      }
    }
    if (buffer.isNotEmpty) {
      // Avoid leaving a tiny dangling fragment as the very last unit if it
      // fits comfortably on the previous unit.
      if (units.isNotEmpty &&
          buffer.length < tinySentenceThreshold &&
          units.last.length + 1 + buffer.length <= softMergeCeiling) {
        units[units.length - 1] = '${units.last} $buffer';
      } else {
        units.add(buffer);
      }
    }
    return units;
  }

  /// Precomputes a boolean mask marking character positions strictly inside
  /// matched `(...)` or `[...]` spans no longer than [maxEnclosedDelimiterSpan].
  ///
  /// Stray unmatched openers (e.g. a missing `]` or `)` in OCR/scraped texts)
  /// are ignored so they never suppress segmentation for the rest of a wall.
  static List<bool> _computeEnclosedDelimiterMask(String text) {
    final len = text.length;
    final enclosed = List<bool>.filled(len, false);
    final parenStack = <int>[];
    final bracketStack = <int>[];

    for (int i = 0; i < len; i++) {
      final ch = text[i];
      if (ch == '(') {
        parenStack.add(i);
      } else if (ch == ')') {
        if (parenStack.isNotEmpty) {
          final open = parenStack.removeLast();
          if (i - open <= maxEnclosedDelimiterSpan) {
            for (int k = open; k <= i; k++) {
              enclosed[k] = true;
            }
          }
        }
      } else if (ch == '[') {
        bracketStack.add(i);
      } else if (ch == ']') {
        if (bracketStack.isNotEmpty) {
          final open = bracketStack.removeLast();
          if (i - open <= maxEnclosedDelimiterSpan) {
            for (int k = open; k <= i; k++) {
              enclosed[k] = true;
            }
          }
        }
      }
    }
    return enclosed;
  }

  /// Splits [text] into sentences while respecting abbreviations, scripture
  /// citations, matched parenthetical groups, and closing quotation marks.
  static List<String> splitSentences(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const [];

    final enclosed = _computeEnclosedDelimiterMask(trimmed);
    final rawChunks = <String>[];
    int start = 0;
    final len = trimmed.length;

    int i = 0;
    while (i < len) {
      final ch = trimmed[i];
      if (!enclosed[i] && (ch == '.' || ch == '!' || ch == '?')) {
        // Consume repeated sentence-ending punctuation (e.g. `...` or `?!`).
        int endPunct = i;
        while (endPunct + 1 < len &&
            (trimmed[endPunct + 1] == '.' ||
                trimmed[endPunct + 1] == '!' ||
                trimmed[endPunct + 1] == '?')) {
          endPunct++;
        }

        // Consume trailing closing quotes/delimiters attached to this sentence.
        int endIdx = endPunct;
        while (endIdx + 1 < len && _isClosingQuote(trimmed[endIdx + 1])) {
          endIdx++;
        }

        // Must be followed by whitespace and a plausible sentence start.
        final nextSpaceIdx = endIdx + 1;
        if (nextSpaceIdx < len && _isWhitespace(trimmed[nextSpaceIdx])) {
          int nextWordIdx = nextSpaceIdx;
          while (nextWordIdx < len && _isWhitespace(trimmed[nextWordIdx])) {
            nextWordIdx++;
          }

          final isEllipsis = endPunct > i && trimmed[i] == '.';
          final isAbbrev =
              ch == '.' &&
              !isEllipsis &&
              _isAbbreviationEndingAt(trimmed, i, nextWordIdx, start);

          if (!isAbbrev &&
              nextWordIdx < len &&
              _isPlausibleSentenceStart(trimmed, nextWordIdx)) {
            final chunk = trimmed.substring(start, endIdx + 1).trim();
            if (chunk.isNotEmpty) {
              rawChunks.add(chunk);
            }
            start = nextWordIdx;
            i = nextWordIdx;
            continue;
          }
        }
        i = endIdx + 1;
        continue;
      }
      i++;
    }

    if (start < len) {
      final tail = trimmed.substring(start).trim();
      if (tail.isNotEmpty) {
        rawChunks.add(tail);
      }
    }

    return _reattachTrailingCitations(rawChunks);
  }

  /// Re-attaches standalone parenthetical or bare Scripture/reference citations
  /// that immediately follow a sentence, e.g.:
  /// - `"Go and sell..."` + `(Matthew 19:21) And by such oracle...`
  ///   -> `"Go and sell..." (Matthew 19:21)` + `And by such oracle...`
  /// - `"...hedged round about on every side."` + `Job 1:10 Of Your eternal life...`
  ///   -> `"...hedged round about on every side. Job 1:10"` + `Of Your eternal life...`
  ///
  /// Preserves citations that act as the grammatical subject of the new
  /// sentence (e.g. `John 1:1 declares...`, where the next word is lowercase),
  /// as well as non-citation parentheticals like `(10)`, `(1.)`, or `(Book 1)`.
  static List<String> _reattachTrailingCitations(List<String> chunks) {
    if (chunks.length <= 1) return chunks;
    final result = <String>[chunks.first];
    for (int i = 1; i < chunks.length; i++) {
      String current = chunks[i];
      while (current.isNotEmpty) {
        final match = _leadingParenCitationRegex.firstMatch(current);
        if (match != null) {
          final paren = match.group(1)!;
          final remainder = (match.group(2) ?? '').trim();
          if (_looksLikeInlineCitation(paren)) {
            result[result.length - 1] = '${result.last} $paren';
            current = remainder;
            continue;
          }
        }

        // Check for a bare trailing Scripture citation (e.g. `Job 1:10`,
        // `1 Corinthians 13:12`) placed immediately after the previous period.
        final probeLen = current.length < 48 ? current.length : 48;
        final probe = current.substring(0, probeLen);
        if (probe.contains(':') && _digitInTextRegex.hasMatch(probe)) {
          final parsed = BibleCitationParser.parse(current);
          if (parsed.isNotEmpty && parsed.first.isCitation) {
            final rawCitation = parsed.first.citation!.rawMatch;
            final remainder = current.substring(rawCitation.length).trimLeft();
            final isTrailingCitation =
                remainder.isEmpty || _isPlausibleSentenceStart(remainder, 0);
            if (isTrailingCitation) {
              result[result.length - 1] = '${result.last} $rawCitation';
              current = remainder;
              continue;
            }
          }
        }
        break;
      }

      if (current.isNotEmpty) {
        result.add(current);
      }
    }
    return result;
  }

  static bool _looksLikeInlineCitation(String paren) {
    if (!_digitInTextRegex.hasMatch(paren)) return false;
    // Direct chapter:verse citation such as `(John 8:12)` or `[1 Cor 13:4]`.
    if (paren.contains(':')) return true;
    // Scholarly Latin/patristic reference such as `(cf. 12)`, `(Lib. IV, c. 3)`.
    if (_scholarlyParenCitationRegex.hasMatch(paren)) return true;
    // Otherwise check whether BibleCitationParser recognizes a Scripture
    // reference inside the parentheses (e.g. `(Psalm 23)`), avoiding false
    // positives on numbered markers like `(10)`, `(1.)`, or `(Book 1)`.
    final inner = paren.substring(1, paren.length - 1).trim();
    final parsed = BibleCitationParser.parse(inner);
    return parsed.any((seg) => seg.isCitation);
  }

  /// Splits an extraordinarily long single sentence at a strong clause
  /// boundary (`;`, `:`, `—`, `--`, or fallback `,`) outside matched delimiters.
  static List<String> _splitLongSentence(String sentence) {
    final result = <String>[];
    String remaining = sentence.trim();
    while (remaining.length > maxSingleSentenceChars) {
      final splitAt = _findBestClauseBreak(remaining);
      if (splitAt <= 0 || splitAt >= remaining.length - 70) {
        break;
      }
      final head = remaining.substring(0, splitAt).trim();
      final tail = remaining.substring(splitAt).trim();
      if (head.length < 100 || tail.length < 70) {
        break;
      }
      result.add(head);
      remaining = tail;
    }
    if (remaining.isNotEmpty) {
      result.add(remaining);
    }
    return result;
  }

  static int _findBestClauseBreak(String text) {
    // Aim for a split near ~280 chars (or half length if <= 640 chars).
    final target = text.length <= 640 ? text.length ~/ 2 : 280;
    const minPos = 140;
    final maxPos = (text.length - 90).clamp(minPos, text.length);

    final enclosed = _computeEnclosedDelimiterMask(text);
    int bestSemicolon = -1;
    int bestSemicolonDist = 1 << 30;
    int bestSecondary = -1;
    int bestSecondaryDist = 1 << 30;
    int bestComma = -1;
    int bestCommaDist = 1 << 30;

    for (int i = minPos; i <= maxPos && i < text.length; i++) {
      if (enclosed[i]) continue;
      final ch = text[i];

      if (ch == ';' && i + 1 < text.length && _isWhitespace(text[i + 1])) {
        final dist = (i - target).abs();
        if (dist < bestSemicolonDist) {
          bestSemicolonDist = dist;
          bestSemicolon = i + 1;
        }
      } else if (ch == ':' &&
          i + 1 < text.length &&
          _isWhitespace(text[i + 1])) {
        // Avoid splitting right before a quotation that opens immediately.
        final afterIdx = _skipWhitespace(text, i + 1);
        final opensQuote =
            afterIdx < text.length && _isOpeningQuote(text[afterIdx]);
        if (!opensQuote) {
          final dist = (i - target).abs();
          if (dist < bestSecondaryDist) {
            bestSecondaryDist = dist;
            bestSecondary = i + 1;
          }
        }
      } else if (ch == '—') {
        final afterIdx = _skipWhitespace(text, i + 1);
        final opensQuote =
            afterIdx < text.length && _isOpeningQuote(text[afterIdx]);
        if (!opensQuote) {
          final dist = (i - target).abs();
          if (dist < bestSecondaryDist) {
            bestSecondaryDist = dist;
            bestSecondary = i + 1;
          }
        }
      } else if (ch == '-' && i + 1 < text.length && text[i + 1] == '-') {
        final afterIdx = _skipWhitespace(text, i + 2);
        final opensQuote =
            afterIdx < text.length && _isOpeningQuote(text[afterIdx]);
        if (!opensQuote) {
          final dist = (i - target).abs();
          if (dist < bestSecondaryDist) {
            bestSecondaryDist = dist;
            bestSecondary = i + 2;
          }
        }
      } else if (ch == ',' &&
          i + 1 < text.length &&
          _isWhitespace(text[i + 1])) {
        // Do not split numeric verse lists such as `Romans 6:3, 4`.
        final afterIdx = _skipWhitespace(text, i + 1);
        final followedByDigit =
            afterIdx < text.length && _isAsciiDigit(text.codeUnitAt(afterIdx));
        if (!followedByDigit) {
          final dist = (i - target).abs();
          if (dist < bestCommaDist) {
            bestCommaDist = dist;
            bestComma = i + 1;
          }
        }
      }
    }

    if (bestSemicolon > 0) return bestSemicolon;
    if (bestSecondary > 0) return bestSecondary;
    return bestComma;
  }

  static Set<int> _computeSoftParagraphBreakIndices(int unitCount) {
    if (unitCount < softBreakMinUnits) return const {};
    final groupCount = (unitCount / 5).ceil();
    final baseSize = unitCount ~/ groupCount;
    final remainder = unitCount % groupCount;
    final breaks = <int>{};
    int cursor = 0;
    for (int g = 0; g < groupCount - 1; g++) {
      cursor += baseSize + (g < remainder ? 1 : 0);
      breaks.add(cursor);
    }
    return breaks;
  }

  static String _extractWordAt(String text, int startIdx) {
    int end = startIdx;
    while (end < text.length && _isAlphaNumeric(text.codeUnitAt(end))) {
      end++;
    }
    return text.substring(startIdx, end);
  }

  static bool _isAbbreviationEndingAt(
    String text,
    int periodIndex,
    int nextWordIdx,
    int chunkStart,
  ) {
    // Walk backwards to capture the token immediately preceding the period
    // (including dotted abbreviations like `e.g`, `i.e`, `A.D`).
    int tokenStart = periodIndex - 1;
    while (tokenStart >= 0 && _isTokenChar(text[tokenStart])) {
      tokenStart--;
    }
    tokenStart++;
    if (tokenStart >= periodIndex) return false;

    final rawToken = text.substring(tokenStart, periodIndex);
    final cleaned = rawToken.replaceAll(_leadingNonAlnumRegex, '');
    if (cleaned.isEmpty) return false;

    // Single capital letter initial (e.g., `J. H. Newman`, `S. Augustine`),
    // except `I.` which frequently ends first-person sentences (`...than I.`).
    if (cleaned.length == 1 &&
        _isAsciiUpper(cleaned.codeUnitAt(0)) &&
        cleaned != 'I') {
      return true;
    }

    final lower = cleaned.toLowerCase();
    if (_unambiguousAbbreviations.contains(lower)) {
      return true;
    }

    // Context-only abbreviations (`Is.`, `Art.`, `Can.`, `No.`, `Acts.`, etc.)
    // collide with common English sentence-ending words; only suppress
    // splitting when followed by a digit or Roman numeral (e.g. `Is. 53:5`).
    if (_contextOnlyAbbreviations.contains(lower)) {
      if (nextWordIdx < text.length) {
        final nextWord = _extractWordAt(text, nextWordIdx);
        if (nextWord.isNotEmpty &&
            (_isAsciiDigit(nextWord.codeUnitAt(0)) ||
                (nextWord.length <= 6 &&
                    _romanNumeralRegex.hasMatch(nextWord)))) {
          return true;
        }
      }
      return false;
    }

    // Check just the final segment after any internal dot (e.g. `e.g.`).
    if (lower.contains('.')) {
      final tail = lower.split('.').last;
      if (_unambiguousAbbreviations.contains(tail) || tail.length == 1) {
        return true;
      }
    }

    // Numeric list prefix (`1. First...`) at the beginning of a sentence/chunk
    // should not split, whereas years/numbers ending a sentence (`in A.D. 397.`)
    // are genuine sentence endings.
    if (_allDigitsRegex.hasMatch(cleaned)) {
      return tokenStart == chunkStart;
    }
    if (cleaned.length <= 6 && _romanNumeralRegex.hasMatch(cleaned)) {
      // Treat Roman numeral as non-terminal when followed by a digit, a
      // lowercase continuation, or a known Scripture/scholarly abbreviation
      // (e.g. `Lib. IV. c. 3`, `II. Cor. 5:1`).
      if (nextWordIdx < text.length) {
        final nextChar = text.codeUnitAt(nextWordIdx);
        if (_isAsciiDigit(nextChar) || _isAsciiLower(nextChar)) {
          return true;
        }
        final nextWordLower = _extractWordAt(text, nextWordIdx).toLowerCase();
        if (_unambiguousAbbreviations.contains(nextWordLower) ||
            _contextOnlyAbbreviations.contains(nextWordLower)) {
          return true;
        }
      }
    }

    return false;
  }

  static bool _isPlausibleSentenceStart(String text, int index) {
    int i = index;
    while (i < text.length &&
        (_isOpeningQuote(text[i]) || text[i] == '(' || text[i] == '[')) {
      i++;
    }
    if (i >= text.length) return false;
    final code = text.codeUnitAt(i);
    // Uppercase ASCII, accented Latin uppercase, or digit.
    return _isAsciiUpper(code) ||
        _isAsciiDigit(code) ||
        (code >= 0xC0 && code <= 0xDE && code != 0xD7);
  }

  static bool _isTokenChar(String ch) {
    final c = ch.codeUnitAt(0);
    return _isAlphaNumeric(c) || ch == '.';
  }

  static bool _isAlphaNumeric(int c) =>
      _isAsciiUpper(c) || _isAsciiLower(c) || _isAsciiDigit(c);

  static bool _isClosingQuote(String ch) =>
      ch == '"' || ch == '\'' || ch == '”' || ch == '’' || ch == '»';

  static bool _isOpeningQuote(String ch) =>
      ch == '"' || ch == '\'' || ch == '“' || ch == '‘' || ch == '«';

  static bool _isWhitespace(String ch) =>
      ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r';

  static int _skipWhitespace(String text, int idx) {
    int i = idx;
    while (i < text.length && _isWhitespace(text[i])) {
      i++;
    }
    return i;
  }

  static bool _isAsciiUpper(int c) => c >= 0x41 && c <= 0x5A;
  static bool _isAsciiLower(int c) => c >= 0x61 && c <= 0x7A;
  static bool _isAsciiDigit(int c) => c >= 0x30 && c <= 0x39;

  static int _countWords(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(_multiSpaceRegex).length;
  }
}
