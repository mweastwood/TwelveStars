import 'dart:math' as math;

import '../bible_citation_parser.dart';
import 'search_models.dart';

/// Parsed representation of a user search query supporting Google operators,
/// semicolon-separated multi-passage Bible references, and scoped prefixes.
class ParsedSearchQuery {
  final String rawQuery;
  final String ftsMatchQuery;
  final List<String> highlightTerms;
  final List<String> positiveTokens;
  final List<BibleCitation> bibleCitations;
  final bool isPureBibleRefQuery;
  final SummaReference? summaReference;
  final bool isPureSummaRefQuery;
  final SearchCorpus? scopedCorpus;
  final SearchEra? scopedEra;
  final String? scopedAuthor;

  const ParsedSearchQuery({
    required this.rawQuery,
    required this.ftsMatchQuery,
    required this.highlightTerms,
    required this.positiveTokens,
    required this.bibleCitations,
    required this.isPureBibleRefQuery,
    this.summaReference,
    this.isPureSummaRefQuery = false,
    this.scopedCorpus,
    this.scopedEra,
    this.scopedAuthor,
  });
}

/// Parses natural queries, Google operators (`"phrase"`, `-exclude`, `OR`,
/// `NEAR`, `in:`, `author:`, `era:`), multi-passage Bible citations, *Summa
/// Theologiae* references (`ST I, q. 2, a. 3`), KWIC snippets, and
/// Damerau-Levenshtein edit distances for offline spellcheck.
class SearchQueryParser {
  static final RegExp _cjkCharRegex = RegExp(
    r'([\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff\u3040-\u30ff\uac00-\ud7af])',
  );

  static final RegExp _tokenScanRegex = RegExp(r'(-?"[^"]*"|\S+)');

  static final RegExp _safeFtsTokenRegex = RegExp(
    r'[^\p{L}\p{N}_]+',
    unicode: true,
  );

  /// Matches standard scholastic *Summa Theologiae* citations such as:
  /// - `ST I, q. 2, a. 3` / `ST I q2 a3` / `ST I 2.3`
  /// - `ST I-II, q. 94, a. 2` / `ST Ia-IIae q. 94 a. 2`
  /// - `ST II-II, q. 23, a. 1` / `Summa II-II 23:1`
  /// - `ST III, q. 75, a. 1`
  /// - `ST Suppl., q. 71, a. 2` / `ST Supp q71 a2`
  /// - Question-only: `ST I, q. 2` / `Summa Theologiae I-II, q. 94`
  static final RegExp _summaRefRegex = RegExp(
    r'^\s*(?:S\.?\s*T\.?|Summa(?:\s+Theologi(?:ae|ca))?)\s+'
    r'(I{1,2}a?\s*[-–—]\s*II(?:ae)?|1\s*[-–—]\s*2|2\s*[-–—]\s*2|'
    r'Prima\s+Secundae|Secunda\s+Secundae|Prima\s+Pars|Tertia\s+Pars|'
    r'Suppl(?:ement(?:um)?)?|Supp|XP|FP|FS|SS|TP|IIIa?|Ia?|1|3)'
    r'(?:[\s,.:]+q(?:uestion)?\.?\s*(\d{1,3})|[\s,.]+(\d{1,3}))'
    r'(?:[\s,.:]+(?:(?:art(?:icle)?|a)\.?\s*)?(\d{1,2}))?'
    r'\.?\s*$',
    caseSensitive: false,
  );

  /// Parses a *Summa Theologiae* reference string into a validated [SummaReference].
  static SummaReference? parseSummaReference(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return null;
    final m = _summaRefRegex.firstMatch(trimmed);
    if (m == null) return null;

    final rawPart = m.group(1)!.trim();
    final qStr = m.group(2) ?? m.group(3);
    final aStr = m.group(4);
    if (qStr == null) return null;

    final qNum = int.tryParse(qStr);
    if (qNum == null || qNum < 1) return null;

    final int? aNum;
    if (aStr != null) {
      aNum = int.tryParse(aStr);
      if (aNum == null || aNum < 1 || aNum > 30) return null;
    } else {
      aNum = null;
    }

    final normPart = rawPart
        .toLowerCase()
        .replaceAll(RegExp(r'[\s.–—]+'), '-')
        .replaceAll(RegExp(r'-+$'), '');

    late final String partCode;
    late final String partName;
    late final String volumeKey;
    late final String assetPath;
    late final int maxQ;

    if (normPart == 'i-ii' ||
        normPart == 'ia-iiae' ||
        normPart == 'ia-ii' ||
        normPart == 'i-iiae' ||
        normPart == '1-2' ||
        normPart == 'fs' ||
        normPart == 'prima-secundae') {
      partCode = 'I–II';
      partName = 'Prima Secundae';
      volumeKey = 'prima_secundae';
      assetPath = 'assets/catechism/json/summa_theologiae_i_ii.json.gz';
      maxQ = 114;
    } else if (normPart == 'ii-ii' ||
        normPart == 'iia-iiae' ||
        normPart == 'iia-ii' ||
        normPart == 'ii-iiae' ||
        normPart == '2-2' ||
        normPart == 'ss' ||
        normPart == 'secunda-secundae') {
      partCode = 'II–II';
      partName = 'Secunda Secundae';
      volumeKey = 'secunda_secundae';
      assetPath = 'assets/catechism/json/summa_theologiae_ii_ii.json.gz';
      maxQ = 189;
    } else if (normPart == 'i' ||
        normPart == 'ia' ||
        normPart == '1' ||
        normPart == 'fp' ||
        normPart == 'prima-pars') {
      partCode = 'I';
      partName = 'Prima Pars';
      volumeKey = 'prima_pars';
      assetPath = 'assets/catechism/json/summa_theologiae_i.json.gz';
      maxQ = 119;
    } else if (normPart == 'iii' ||
        normPart == 'iiia' ||
        normPart == '3' ||
        normPart == 'tp' ||
        normPart == 'tertia-pars') {
      partCode = 'III';
      partName = 'Tertia Pars';
      volumeKey = 'tertia_pars';
      assetPath = 'assets/catechism/json/summa_theologiae_iii.json.gz';
      maxQ = 90;
    } else if (normPart.startsWith('supp') || normPart == 'xp') {
      partCode = 'Suppl.';
      partName = 'Supplementum';
      volumeKey = 'supplementum';
      assetPath = 'assets/catechism/json/summa_theologiae_suppl.json.gz';
      maxQ = 99;
    } else {
      return null;
    }

    if (qNum > maxQ) return null;

    return SummaReference(
      partCode: partCode,
      partName: partName,
      volumeKey: volumeKey,
      assetPath: assetPath,
      questionNumber: qNum,
      articleNumber: aNum,
    );
  }

  /// Inserts spaces around CJK ideographs/kana/hangul to match offline FTS5 indexing.
  static String spaceCjk(String text) {
    if (text.isEmpty || !_cjkCharRegex.hasMatch(text)) return text;
    return text
        .replaceAllMapped(_cjkCharRegex, (m) => ' ${m.group(1)} ')
        .trim();
  }

  /// Parses semicolon-separated Bible references (e.g. `John 3:16; Rom 8:28; 2 Macc 12:43-46`).
  ///
  /// Returns `(citations, allSegmentsWereCitations)`.
  static ({List<BibleCitation> citations, bool isPure}) parseBibleReferences(
    String rawInput, {
    String verseSystem = 'vulgate',
  }) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return (citations: const [], isPure: false);
    }

    final parts = trimmed
        .split(';')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return (citations: const [], isPure: false);
    }

    final citations = <BibleCitation>[];
    var allPure = true;

    for (final part in parts) {
      // BibleCitationParser requires capitalized book names (e.g., "John 3:16"),
      // so capitalize leading letters when users type lowercase ("john 3:16", "1 cor 13:4").
      final normalizedPart = _capitalizeBookStart(part);
      final segments = BibleCitationParser.parse(
        normalizedPart,
        verseSystem: verseSystem,
      );
      final partCites = segments
          .where((s) => s.isCitation)
          .map((s) => s.citation!)
          .toList();

      if (partCites.isEmpty) {
        allPure = false;
      } else {
        citations.addAll(partCites);
        final leftoverText = segments
            .where((s) => !s.isCitation)
            .map((s) => s.text ?? '')
            .join('')
            .replaceAll(RegExp(r'[\s,;.\(\)]+'), '');
        if (leftoverText.isNotEmpty) {
          allPure = false;
        }
      }
    }

    return (citations: citations, isPure: allPure && citations.isNotEmpty);
  }

  static String _capitalizeBookStart(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return trimmed;
    // Handle leading numeral like "1 cor 13:4" or "2 macc 12:43"
    final m = RegExp(r'^([1-4]\s*)?([a-zA-Z]+)(.*)$').firstMatch(trimmed);
    if (m == null) return trimmed;
    final prefix = m.group(1) ?? '';
    final word = m.group(2)!;
    final rest = m.group(3) ?? '';
    final cap = word[0].toUpperCase() + word.substring(1);
    return '$prefix$cap$rest';
  }

  /// Parses a raw user query into a safe SQLite FTS5 query + metadata.
  static ParsedSearchQuery parse(
    String rawInput, {
    String verseSystem = 'vulgate',
  }) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return const ParsedSearchQuery(
        rawQuery: '',
        ftsMatchQuery: '',
        highlightTerms: [],
        positiveTokens: [],
        bibleCitations: [],
        isPureBibleRefQuery: false,
      );
    }

    final summaRef = parseSummaReference(trimmed);
    final refParse = summaRef != null
        ? (citations: const <BibleCitation>[], isPure: false)
        : parseBibleReferences(trimmed, verseSystem: verseSystem);

    SearchCorpus? scopedCorpus;
    SearchEra? scopedEra;
    String? scopedAuthor;
    final highlightTerms = <String>[];
    final positiveTokens = <String>[];

    // Collect structured expression tokens: ('TERM', expr), ('NOT', expr), ('OR', 'OR'), ('NEAR', 'NEAR')
    final ftsParts = <({String kind, String expr})>[];

    for (final match in _tokenScanRegex.allMatches(trimmed)) {
      final token = match.group(0)!;
      if (token.isEmpty) continue;

      // Operators
      if (token == 'OR') {
        if (ftsParts.isNotEmpty && ftsParts.last.kind == 'TERM') {
          ftsParts.add((kind: 'OR', expr: 'OR'));
        }
        continue;
      }
      if (token == 'NEAR') {
        if (ftsParts.isNotEmpty && ftsParts.last.kind == 'TERM') {
          ftsParts.add((kind: 'NEAR', expr: 'NEAR'));
        }
        continue;
      }
      if (token == 'AND') {
        continue;
      }

      // Scoped prefixes: in:, corpus:, era:, author:
      final lower = token.toLowerCase();
      if (lower.startsWith('in:') || lower.startsWith('corpus:')) {
        final val = lower.split(':').last.trim();
        scopedCorpus = _parseCorpusAlias(val) ?? scopedCorpus;
        continue;
      }
      if (lower.startsWith('era:')) {
        final val = lower.split(':').last.trim();
        scopedEra = _parseEraAlias(val) ?? scopedEra;
        continue;
      }
      if (lower.startsWith('author:')) {
        final rawVal = token
            .substring(token.indexOf(':') + 1)
            .replaceAll('"', '')
            .trim();
        if (rawVal.isNotEmpty) {
          scopedAuthor = rawVal;
        }
        continue;
      }

      // Negated phrase or term
      final isNegated = token.startsWith('-') && token.length > 1;
      final core = isNegated ? token.substring(1) : token;

      // Exact phrase in quotes
      if (core.startsWith('"') && core.endsWith('"') && core.length >= 2) {
        final phrase = _sanitizePhrase(core.substring(1, core.length - 1));
        if (phrase.isEmpty) continue;
        final escaped = '"$phrase"';
        if (isNegated) {
          ftsParts.add((kind: 'NOT', expr: escaped));
        } else {
          ftsParts.add((kind: 'TERM', expr: escaped));
          highlightTerms.add(phrase);
          positiveTokens.addAll(
            phrase
                .toLowerCase()
                .split(RegExp(r'\s+'))
                .where((w) => w.isNotEmpty),
          );
        }
        continue;
      }

      // Regular word (may contain CJK or punctuation)
      final cleaned = _sanitizePhrase(core);
      if (cleaned.isEmpty) continue;

      final words = cleaned
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toList();
      for (final w in words) {
        final expr = _formatFtsTerm(w);
        if (isNegated) {
          ftsParts.add((kind: 'NOT', expr: expr));
        } else {
          ftsParts.add((kind: 'TERM', expr: expr));
          highlightTerms.add(w);
          positiveTokens.add(w.toLowerCase());
        }
      }
    }

    final ftsQuery = _assembleFtsQuery(ftsParts);

    return ParsedSearchQuery(
      rawQuery: trimmed,
      ftsMatchQuery: ftsQuery,
      highlightTerms: highlightTerms,
      positiveTokens: positiveTokens,
      bibleCitations: refParse.citations,
      isPureBibleRefQuery: refParse.isPure,
      summaReference: summaRef,
      isPureSummaRefQuery: summaRef != null,
      scopedCorpus: scopedCorpus,
      scopedEra: scopedEra,
      scopedAuthor: scopedAuthor,
    );
  }

  static String _sanitizePhrase(String input) {
    final spaced = spaceCjk(input);
    return spaced
        .replaceAll(_safeFtsTokenRegex, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _formatFtsTerm(String word) {
    // Prefix search for words >= 4 ASCII chars improves instant typing UX
    // while keeping short words exact to avoid noisy matches.
    final isAsciiAlpha = RegExp(r'^[a-zA-Z]{4,}$').hasMatch(word);
    if (isAsciiAlpha) {
      return '"$word"*';
    }
    return '"$word"';
  }

  static String _assembleFtsQuery(List<({String kind, String expr})> parts) {
    if (parts.isEmpty) return '';

    final positive = <String>[];
    final negated = <String>[];

    var i = 0;
    while (i < parts.length) {
      final p = parts[i];
      if (p.kind == 'NOT') {
        negated.add(p.expr);
        i++;
      } else if (p.kind == 'OR') {
        // Only emit OR if there is a valid TERM right after it
        if (positive.isNotEmpty &&
            i + 1 < parts.length &&
            parts[i + 1].kind == 'TERM') {
          final prev = positive.removeLast();
          positive.add('($prev OR ${parts[i + 1].expr})');
          i += 2;
        } else {
          i++;
        }
      } else if (p.kind == 'NEAR') {
        if (positive.isNotEmpty &&
            i + 1 < parts.length &&
            parts[i + 1].kind == 'TERM') {
          final prev = positive.removeLast();
          positive.add('NEAR($prev ${parts[i + 1].expr}, 10)');
          i += 2;
        } else {
          i++;
        }
      } else {
        positive.add(p.expr);
        i++;
      }
    }

    if (positive.isEmpty) return '';
    final posExpr = positive.join(' ');
    if (negated.isEmpty) return posExpr;
    return '$posExpr ${negated.map((n) => 'NOT $n').join(' ')}';
  }

  static SearchCorpus? _parseCorpusAlias(String val) {
    switch (val) {
      case 'bible':
      case 'scripture':
        return SearchCorpus.bible;
      case 'library':
      case 'books':
      case 'fathers':
      case 'catechism':
        return SearchCorpus.library;
      case 'prayer':
      case 'prayers':
        return SearchCorpus.prayer;
      case 'saint':
      case 'saints':
        return SearchCorpus.saint;
      case 'note':
      case 'notes':
      case 'favorites':
      case 'saved':
        return SearchCorpus.notes;
      default:
        return null;
    }
  }

  static SearchEra? _parseEraAlias(String val) {
    switch (val) {
      case 'scripture':
      case 'bible':
        return SearchEra.scripture;
      case 'apostolic':
        return SearchEra.apostolic;
      case 'ante-nicene':
      case 'ante_nicene':
      case 'antenicene':
        return SearchEra.anteNicene;
      case 'nicene':
        return SearchEra.nicene;
      case 'patristic':
      case 'late-patristic':
      case 'late_patristic':
        return SearchEra.latePatristic;
      case 'medieval':
        return SearchEra.medieval;
      case 'modern':
        return SearchEra.modern;
      case 'liturgy':
        return SearchEra.liturgy;
      default:
        return null;
    }
  }

  /// Generates a Keyword-in-Context (KWIC) snippet centered on the densest
  /// cluster of matching terms, returning bold/plain [SearchSnippetSpan]s.
  static List<SearchSnippetSpan> buildKwicSnippet(
    String rawText,
    List<String> highlightTerms, {
    int maxLength = 190,
  }) {
    final text = rawText.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) return const [];

    final cleanTerms =
        highlightTerms
            .map((t) => t.trim())
            .where((t) => t.isNotEmpty)
            .toSet()
            .toList()
          ..sort((a, b) => b.length.compareTo(a.length));

    if (cleanTerms.isEmpty) {
      final truncated = text.length > maxLength
          ? '${text.substring(0, maxLength).trimRight()}…'
          : text;
      return [SearchSnippetSpan(truncated)];
    }

    // Build regex matching exact phrases or stemmed word prefixes (for words >= 4 chars)
    final patterns = cleanTerms
        .map((term) {
          if (term.contains(' ')) {
            return RegExp.escape(term);
          }
          if (RegExp(r'^[a-zA-Z]{5,}$').hasMatch(term)) {
            // Match simple stem prefix (e.g. "baptis" for "baptism"/"baptized")
            final stem = term.substring(0, math.max(4, term.length - 2));
            return r'\b' + RegExp.escape(stem) + r'[a-zA-Z]*';
          }
          if (RegExp(r'^[a-zA-Z]+$').hasMatch(term)) {
            return r'\b' + RegExp.escape(term) + r'[a-zA-Z]*';
          }
          return RegExp.escape(term);
        })
        .join('|');

    final matchRegex = RegExp(patterns, caseSensitive: false, unicode: true);
    final allMatches = matchRegex.allMatches(text).toList();

    // Choose snippet window around the densest cluster of matches
    int winStart = 0;
    int winEnd = math.min(text.length, maxLength);
    if (allMatches.isNotEmpty && text.length > maxLength) {
      int bestStart = math.max(0, allMatches.first.start - 45);
      int bestScore = -1;

      for (final m in allMatches) {
        final candidateStart = math.max(0, m.start - 45);
        final candidateEnd = math.min(text.length, candidateStart + maxLength);
        var hitsInWindow = 0;
        for (final other in allMatches) {
          if (other.start >= candidateStart && other.end <= candidateEnd) {
            hitsInWindow++;
          }
        }
        if (hitsInWindow > bestScore) {
          bestScore = hitsInWindow;
          bestStart = candidateStart;
        }
      }

      // Snap start forward to a clean word boundary if we didn't start at 0
      if (bestStart > 0) {
        final nextSpace = text.indexOf(' ', bestStart);
        if (nextSpace != -1 && nextSpace - bestStart < 18) {
          bestStart = nextSpace + 1;
        }
      }
      winStart = bestStart;
      winEnd = math.min(text.length, winStart + maxLength);
      if (winEnd < text.length) {
        final prevSpace = text.lastIndexOf(' ', winEnd);
        if (prevSpace > winStart + (maxLength ~/ 2)) {
          winEnd = prevSpace;
        }
      }
    }

    final window = text.substring(winStart, winEnd);
    final spans = <SearchSnippetSpan>[];
    if (winStart > 0) {
      spans.add(const SearchSnippetSpan('…'));
    }

    int cursor = 0;
    for (final m in matchRegex.allMatches(window)) {
      if (m.start > cursor) {
        spans.add(SearchSnippetSpan(window.substring(cursor, m.start)));
      }
      spans.add(
        SearchSnippetSpan(window.substring(m.start, m.end), isMatch: true),
      );
      cursor = m.end;
    }
    if (cursor < window.length) {
      spans.add(SearchSnippetSpan(window.substring(cursor)));
    }
    if (winEnd < text.length) {
      spans.add(const SearchSnippetSpan('…'));
    }

    return spans;
  }

  /// Optimal string alignment (Damerau-Levenshtein) edit distance for offline
  /// "Did you mean?" typo recovery.
  static int damerauLevenshtein(String a, String b) {
    if (a == b) return 0;
    final lenA = a.length;
    final lenB = b.length;
    if (lenA == 0) return lenB;
    if (lenB == 0) return lenA;

    final d = List.generate(lenA + 1, (_) => List<int>.filled(lenB + 1, 0));
    for (var i = 0; i <= lenA; i++) {
      d[i][0] = i;
    }
    for (var j = 0; j <= lenB; j++) {
      d[0][j] = j;
    }

    for (var i = 1; i <= lenA; i++) {
      for (var j = 1; j <= lenB; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        var best = math.min(
          math.min(d[i - 1][j] + 1, d[i][j - 1] + 1),
          d[i - 1][j - 1] + cost,
        );
        if (i > 1 &&
            j > 1 &&
            a.codeUnitAt(i - 1) == b.codeUnitAt(j - 2) &&
            a.codeUnitAt(i - 2) == b.codeUnitAt(j - 1)) {
          best = math.min(best, d[i - 2][j - 2] + 1);
        }
        d[i][j] = best;
      }
    }
    return d[lenA][lenB];
  }
}
