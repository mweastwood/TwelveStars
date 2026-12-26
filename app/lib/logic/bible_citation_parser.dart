import 'bible_metadata.dart';

export 'bible_numbering_mapper.dart'
    show BibleNumberingSystem, BibleVerseResolver;

class BibleCitation {
  final String rawMatch;
  final String displayLabel;
  final int bookNumber;
  final String bookName;
  final String abbrev;
  final int chapter;
  final int? verse;
  final int? endVerse;
  final String verseSystem;

  bool get isEntireChapter => verse == null;

  const BibleCitation({
    required this.rawMatch,
    required this.displayLabel,
    required this.bookNumber,
    required this.bookName,
    required this.abbrev,
    required this.chapter,
    this.verse,
    this.endVerse,
    this.verseSystem = 'vulgate',
  });
}

class CitationSegment {
  final String? text;
  final BibleCitation? citation;

  const CitationSegment.text(this.text) : citation = null;
  const CitationSegment.citation(this.citation) : text = null;

  bool get isCitation => citation != null;
}

class BibleCitationParser {
  static final RegExp _strictRomanRegex = RegExp(
    r'^(?!$)(?:m{0,4}(?:cm|cd|d?c{0,3})(?:xc|xl|l?x{0,3})(?:ix|iv|v?i{0,3}))$',
    caseSensitive: false,
  );

  static int _romanToDecimal(String roman) {
    final clean = roman.toLowerCase().trim();
    if (!_strictRomanRegex.hasMatch(clean)) return 0;
    final romanMap = <String, int>{
      'i': 1,
      'v': 5,
      'x': 10,
      'l': 50,
      'c': 100,
      'd': 500,
      'm': 1000,
    };

    int result = 0;
    int prevValue = 0;

    for (int i = clean.length - 1; i >= 0; i--) {
      final char = clean[i];
      final currValue = romanMap[char] ?? 0;
      if (currValue < prevValue) {
        result -= currValue;
      } else {
        result += currValue;
        prevValue = currValue;
      }
    }
    return result > 0 ? result : 0;
  }

  static final RegExp _citationRegex = RegExp(
    r'\(?\b((?:(?:[1-4]|(?:IV|III|II|I)(?=\s))\s*)?(?:St\.\s*|Saint\s*)?[A-Z][a-zA-Z]{1,16}(?:\s+of\s+[A-Za-z]+)?)'
    r'(?:'
    r'(\.?,?\s+|\.)([ivxlcdmIVXLCDM]+)'
    r'|'
    r'\.?\s*(\d{1,3})'
    r')'
    r'(?:\s*\[[0-9ivxlcdmIVXLCDM]{1,7}(?::\d{1,3}(?:\s*[\-\u2013\u2014]\s*\d{1,3})?)?\])?'
    r'('
    r'[\:\.\,\s]+([0-9ivxlcdmIVXLCDM]+)'
    r'(?:\s*[\-\u2013\u2014]\s*([0-9ivxlcdmIVXLCDM]+))?'
    r')?'
    r'\)?(?![a-zA-Z0-9])',
    caseSensitive: true,
  );

  static final RegExp _saintPrefixRegex = RegExp(r'^(?:st|saint)\s+');
  static final RegExp _whitespaceRegex = RegExp(r'\s+');

  static String _normalizeRomanBookPrefix(String bookKey) {
    if (bookKey.startsWith('iv ')) return '4 ${bookKey.substring(3)}';
    if (bookKey.startsWith('iii ')) return '3 ${bookKey.substring(4)}';
    if (bookKey.startsWith('ii ')) return '2 ${bookKey.substring(3)}';
    if (bookKey.startsWith('i ')) return '1 ${bookKey.substring(2)}';
    return bookKey;
  }

  static List<CitationSegment> parse(
    String input, {
    String verseSystem = 'vulgate',
  }) {
    if (input.isEmpty) return [const CitationSegment.text('')];

    final segments = <CitationSegment>[];
    int lastOffset = 0;
    int searchOffset = 0;

    while (searchOffset < input.length) {
      final iter = _citationRegex.allMatches(input, searchOffset).iterator;
      if (!iter.moveNext()) break;
      final match = iter.current;

      final rawBook = match.group(1)!.trim().replaceAll('.', '');
      final rawRomanSep = match.group(2);
      final rawRomanChap = match.group(3)?.trim();
      final rawArabicChap = match.group(4)?.trim();
      final rawVerseSuffix = match.group(5);
      final rawVerse = match.group(6)?.trim();
      final rawEndVerse = match.group(7)?.trim();

      var bookKey = _normalizeRomanBookPrefix(
        rawBook
            .toLowerCase()
            .replaceAll(_saintPrefixRegex, '')
            .replaceAll(_whitespaceRegex, ' ')
            .trim(),
      );
      final bookNum = catholicBookAliases[bookKey];

      if (bookNum == null) {
        // Retry past the start of this non-book token so prefixes like
        // "See II Tim. II, 11" or "Cf. 1 John 4:8" do not swallow "II"/"1".
        searchOffset = match.start + 1;
        continue;
      }

      final bookMetadata = catholicBooksByNumber[bookNum] ?? catholicBooks[0];

      final int chapter;
      if (rawRomanChap != null) {
        if (!_strictRomanRegex.hasMatch(rawRomanChap)) {
          searchOffset = match.end;
          continue;
        }
        chapter = _romanToDecimal(rawRomanChap);
      } else if (rawArabicChap != null) {
        chapter = int.tryParse(rawArabicChap) ?? 0;
      } else {
        searchOffset = match.end;
        continue;
      }

      final maxChapters = bookNum == 34 ? 4 : bookMetadata.chaptersCount;
      if (chapter < 1 || chapter > maxChapters) {
        searchOffset = match.end;
        continue;
      }

      int? verse;
      bool ignoreVerseSuffix = false;
      if (rawVerse != null) {
        verse = int.tryParse(rawVerse);
        if (verse == null &&
            rawRomanChap != null &&
            _strictRomanRegex.hasMatch(rawVerse)) {
          verse = _romanToDecimal(rawVerse);
        }
        if (verse == null) {
          ignoreVerseSuffix = true;
        } else if (verse < 1 || verse > 200) {
          searchOffset = match.end;
          continue;
        }
      }

      // Avoid prose false positives like "According to St. John, I believe..."
      // while still supporting classic Vatican footnotes like "Col., I, 24".
      if (rawRomanSep != null && rawRomanSep.contains(',') && verse == null) {
        final commaIdx = input.indexOf(',', match.start);
        searchOffset = (commaIdx >= match.start && commaIdx < match.end)
            ? commaIdx + 1
            : match.end;
        continue;
      }

      int? endVerse;
      if (!ignoreVerseSuffix && rawEndVerse != null) {
        endVerse = int.tryParse(rawEndVerse);
        if (endVerse == null &&
            rawRomanChap != null &&
            _strictRomanRegex.hasMatch(rawEndVerse)) {
          endVerse = _romanToDecimal(rawEndVerse);
        }
        if (endVerse == null ||
            endVerse < 1 ||
            endVerse > 200 ||
            (verse != null && endVerse < verse)) {
          searchOffset = match.end;
          continue;
        }
      }

      int matchStart = match.start;
      int matchEnd = match.end;
      String rawMatch = match.group(0)!;
      if (ignoreVerseSuffix && rawVerseSuffix != null) {
        if (rawMatch.endsWith(')')) {
          matchEnd -= rawVerseSuffix.length + 1;
          rawMatch = rawMatch.substring(
            0,
            rawMatch.length - rawVerseSuffix.length - 1,
          );
        } else {
          matchEnd -= rawVerseSuffix.length;
          rawMatch = rawMatch.substring(
            0,
            rawMatch.length - rawVerseSuffix.length,
          );
        }
      }
      final hasLeadingParen = rawMatch.startsWith('(');
      final hasTrailingParen = rawMatch.endsWith(')');
      if (hasLeadingParen && !hasTrailingParen) {
        matchStart += 1;
        rawMatch = rawMatch.substring(1);
      } else if (!hasLeadingParen && hasTrailingParen) {
        matchEnd -= 1;
        rawMatch = rawMatch.substring(0, rawMatch.length - 1);
      }

      if (matchStart > lastOffset) {
        segments.add(
          CitationSegment.text(input.substring(lastOffset, matchStart)),
        );
      }

      final String displayLabel;
      if (verse == null) {
        displayLabel = '${bookMetadata.bookName} $chapter';
      } else if (endVerse != null) {
        displayLabel = '${bookMetadata.bookName} $chapter:$verse-$endVerse';
      } else {
        displayLabel = '${bookMetadata.bookName} $chapter:$verse';
      }

      final citation = BibleCitation(
        rawMatch: rawMatch,
        displayLabel: displayLabel,
        bookNumber: bookNum,
        bookName: bookMetadata.bookName,
        abbrev: bookMetadata.abbrev,
        chapter: chapter,
        verse: verse,
        endVerse: endVerse,
        verseSystem: verseSystem,
      );

      segments.add(CitationSegment.citation(citation));
      lastOffset = matchEnd;
      searchOffset = matchEnd > searchOffset ? matchEnd : match.end;
    }

    if (lastOffset < input.length) {
      segments.add(CitationSegment.text(input.substring(lastOffset)));
    }

    return segments.isEmpty ? [CitationSegment.text(input)] : segments;
  }
}
