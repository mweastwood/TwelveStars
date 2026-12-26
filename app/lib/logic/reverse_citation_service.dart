import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:twelve_stars/logic/bible_citation_parser.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/library_database.dart';

class ReverseCitation {
  final String sourceBookId;
  final String sourceAssetPath;
  final String sourceBookTitle;
  final String sourceAuthor;
  final String sectionId;
  final String sectionTitle;
  final int? questionNumber;
  final int itemIndex;
  final String snippet;
  final BibleCitation citation;
  final String? webUrl;
  final String? volumeKey;
  final String? paragraphLabel;
  final String? scrollToParagraph;

  bool get isWeb => webUrl != null && webUrl!.isNotEmpty;

  const ReverseCitation({
    required this.sourceBookId,
    required this.sourceAssetPath,
    required this.sourceBookTitle,
    this.sourceAuthor = '',
    required this.sectionId,
    required this.sectionTitle,
    this.questionNumber,
    this.itemIndex = 0,
    required this.snippet,
    required this.citation,
    this.webUrl,
    this.volumeKey,
    this.paragraphLabel,
    this.scrollToParagraph,
  });
}

/// Top-level worker function decoding the prebuilt factual web-citation index
/// (`assets/catechism/web_reverse_citations.json.gz`) inside a background isolate.
///
/// The payload contains ONLY factual bibliographic pointers (book, chapter,
/// verse, paragraph number, structural heading, official URL) and zero prose.
List<ReverseCitation> parseWebReverseCitationsInBackground(
  Uint8List gzippedBytes,
) {
  final decodedBytes = const GZipDecoder().decodeBytes(gzippedBytes);
  final Map<String, dynamic> payload =
      jsonDecode(utf8.decode(decodedBytes)) as Map<String, dynamic>;
  return _decodeWebReverseCitationsPayload(payload);
}

List<ReverseCitation> _decodeWebReverseCitationsPayload(
  Map<String, dynamic> payload,
) {
  final rawSources = payload['sources'] as List<dynamic>? ?? const [];
  final rawUrls = payload['urls'] as List<dynamic>? ?? const [];
  final rawHeadings = payload['headings'] as List<dynamic>? ?? const [];
  final rawCitations = payload['citations'] as List<dynamic>? ?? const [];

  final booksByNum = <int, BibleBook>{
    for (final b in catholicBooks) b.bookNumber: b,
  };

  final results = <ReverseCitation>[];
  for (final entry in rawCitations) {
    if (entry is! List || entry.length < 11) continue;
    final srcIdx = entry[0] as int?;
    final urlIdx = entry[1] as int?;
    final headingIdx = entry[2] as int?;
    final paragraphLabel = entry[3] as String? ?? '';
    final scrollTarget = entry[4] as String? ?? '';
    final bookNumber = entry[5] as int?;
    final chapter = entry[6] as int?;
    final verse = entry[7] as int?;
    final endVerse = entry[8] as int?;
    final verseSystem = entry[9] as String? ?? 'modern';
    final displayLabel = entry[10] as String? ?? '';

    if (srcIdx == null ||
        urlIdx == null ||
        headingIdx == null ||
        bookNumber == null ||
        chapter == null ||
        srcIdx < 0 ||
        srcIdx >= rawSources.length ||
        urlIdx < 0 ||
        urlIdx >= rawUrls.length ||
        headingIdx < 0 ||
        headingIdx >= rawHeadings.length) {
      continue;
    }

    final bookMeta = booksByNum[bookNumber];
    if (bookMeta == null) continue;

    final src = rawSources[srcIdx] as Map<String, dynamic>;
    final url = rawUrls[urlIdx] as String? ?? '';
    final heading = rawHeadings[headingIdx] as String? ?? '';
    if (url.isEmpty) continue;

    final sourceBookId = src['bookId'] as String? ?? '';
    final docTitle = (src['docTitle'] as String? ?? '').isNotEmpty
        ? src['docTitle'] as String
        : (src['bookTitle'] as String? ?? '');
    final author = src['author'] as String? ?? '';
    final volumeKey = src['volumeKey'] as String? ?? '';

    results.add(
      ReverseCitation(
        sourceBookId: sourceBookId,
        sourceAssetPath: ReverseCitationService.webCitationsAssetPath,
        sourceBookTitle: docTitle,
        sourceAuthor: author,
        sectionId: scrollTarget,
        sectionTitle: heading,
        snippet: '',
        webUrl: url,
        volumeKey: volumeKey.isNotEmpty ? volumeKey : null,
        paragraphLabel: paragraphLabel.isNotEmpty ? paragraphLabel : null,
        scrollToParagraph: scrollTarget.isNotEmpty ? scrollTarget : null,
        citation: BibleCitation(
          rawMatch: displayLabel,
          displayLabel: displayLabel.isNotEmpty
              ? displayLabel
              : '${bookMeta.bookName} $chapter${verse != null ? ':$verse' : ''}',
          bookNumber: bookNumber,
          bookName: bookMeta.bookName,
          abbrev: bookMeta.abbrev,
          chapter: chapter,
          verse: verse,
          endVerse: endVerse,
          verseSystem: verseSystem,
        ),
      ),
    );
  }
  return results;
}

class CitationParseParams {
  final String sourceKey;
  final String rawJson;
  final Uint8List? gzippedBytes;

  const CitationParseParams({
    required this.sourceKey,
    this.rawJson = '',
    this.gzippedBytes,
  });
}

List<ReverseCitation> _extractCitationsFromBookData(
  String sourceKey,
  ParsedBookData bookData,
) {
  final List<ReverseCitation> citations = [];
  for (final sec in bookData.sections) {
    for (int itemIdx = 0; itemIdx < sec.content.length; itemIdx++) {
      final item = sec.content[itemIdx];

      void processText({
        required String text,
        String? questionContext,
        String? fieldPrefix,
      }) {
        if (text.trim().isEmpty) return;
        final sentences = ReverseCitationService.extractSentences(text);
        if (sentences.isEmpty) return;

        for (int sIdx = 0; sIdx < sentences.length; sIdx++) {
          final sentence = sentences[sIdx];
          final segments = BibleCitationParser.parse(
            sentence,
            verseSystem: bookData.verseSystem,
          );
          for (final seg in segments) {
            if (seg.isCitation) {
              final snippet = ReverseCitationService.buildContextualSnippet(
                sentences: sentences,
                sentenceIndex: sIdx,
                questionContext: questionContext,
                fieldPrefix: fieldPrefix,
              );
              citations.add(
                ReverseCitation(
                  sourceBookId: bookData.bookId,
                  sourceAssetPath: sourceKey,
                  sourceBookTitle: bookData.title,
                  sourceAuthor: bookData.author,
                  sectionId: sec.id,
                  sectionTitle: sec.title,
                  questionNumber: item.type == 'qa'
                      ? item.questionNumber
                      : null,
                  itemIndex: itemIdx,
                  snippet: snippet,
                  citation: seg.citation!,
                ),
              );
            }
          }
        }
      }

      if (item.type == 'qa') {
        if (item.question != null && item.question!.isNotEmpty) {
          processText(text: item.question!, fieldPrefix: 'Q. ');
        }
        if (item.answer != null && item.answer!.isNotEmpty) {
          processText(
            text: item.answer!,
            questionContext: item.question,
            fieldPrefix: 'A. ',
          );
        }
        if (item.explanation != null && item.explanation!.isNotEmpty) {
          processText(text: item.explanation!, questionContext: item.question);
        }
        if (item.text != null && item.text!.isNotEmpty) {
          processText(text: item.text!, questionContext: item.question);
        }
      } else {
        if (item.text != null && item.text!.isNotEmpty) {
          processText(text: item.text!);
        }
        if (item.question != null && item.question!.isNotEmpty) {
          processText(text: item.question!);
        }
      }
    }
  }
  return citations;
}

/// Top-level worker function executed in background isolate via [compute].
List<ReverseCitation> parseBookCitationsInBackground(
  CitationParseParams params,
) {
  final String jsonText;
  if (params.gzippedBytes != null) {
    final decodedBytes = const GZipDecoder().decodeBytes(params.gzippedBytes!);
    jsonText = utf8.decode(decodedBytes);
  } else {
    jsonText = params.rawJson;
  }
  final Map<String, dynamic> decoded =
      jsonDecode(jsonText) as Map<String, dynamic>;
  final bookData = ParsedBookData.fromJson(decoded);
  return _extractCitationsFromBookData(params.sourceKey, bookData);
}

/// Top-level batch worker function executed in background isolate via [compute]
/// to amortize isolate startup overhead across a slice of books.
Map<String, List<ReverseCitation>> parseBookCitationBatchInBackground(
  List<CitationParseParams> batch,
) {
  final results = <String, List<ReverseCitation>>{};
  for (final params in batch) {
    results[params.sourceKey] = parseBookCitationsInBackground(params);
  }
  return results;
}

class ReverseCitationService {
  static const String webCitationsAssetPath =
      'assets/catechism/web_reverse_citations.json.gz';
  static const int maxIndexedSources = 220;
  static const int indexingConcurrencyLimit = 6;
  static final Map<String, List<ReverseCitation>> _indexedSources = {};
  static List<ReverseCitation> _webCitations = const [];
  static final Map<int, Map<int, List<ReverseCitation>>> _chapterIndex = {};
  static final Map<int, Map<int, Map<int, List<ReverseCitation>>>> _verseIndex =
      {};
  static Future<void>? _inFlightIndexing;
  static bool _isCatalogFullyIndexed = false;
  static bool _isWebIndexLoaded = false;
  static bool _isWebIndexAssetMissing = false;
  static int _generation = 0;

  static int get indexedSourcesCount => _indexedSources.length;
  static int get webCitationsCount => _webCitations.length;
  static bool get isCatalogFullyIndexed => _isCatalogFullyIndexed;
  static bool get isWebIndexLoaded => _isWebIndexLoaded;

  static final RegExp _digitRegex = RegExp(r'\d');
  static final RegExp _wordBoundaryRegex = RegExp(
    r'[\s\(\[\{\<"]|[\u201C\u201D\u2018\u2019]',
  );
  static final RegExp _wordTrimRegex = RegExp(r'^[^\w]+|[^\w]+$');
  static final RegExp _singleLetterRegex = RegExp(r'[a-zA-Z]');
  static final RegExp _whitespaceRegex = RegExp(r'\s');

  static const Set<String> _abbreviations = {
    'st',
    'saint',
    'fr',
    'dr',
    'mr',
    'mrs',
    'ms',
    'bp',
    'abp',
    'card',
    'ven',
    'bl',
    'prof',
    'sr',
    'br',
    'e.g',
    'i.e',
    'cf',
    'no',
    'nos',
    'ch',
    'chap',
    'v',
    'vv',
    'ver',
    'vol',
    'vols',
    'p',
    'pp',
    'art',
    'q',
    'qq',
    'sec',
    'etc',
    'viz',
    'al',
    'ca',
    'vs',
    'ad',
    'ibid',
    'op',
    'cit',
    'loc',
    'id',
    'inf',
    'sup',
    ...catholicBookAbbreviationTokens,
    'i',
    'ii',
    'iii',
    'iv',
    'vi',
    'vii',
    'viii',
    'ix',
    'x',
    'xi',
    'xii',
    'xiii',
    'xiv',
    'xv',
    'xvi',
    'xvii',
    'xviii',
    'xix',
    'xx',
    'xxi',
    'xxii',
  };

  static List<String> extractSentences(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return const [];

    final sentences = <String>[];
    int start = 0;
    final len = clean.length;

    for (int i = 0; i < len; i++) {
      final char = clean[i];

      // Paragraph break check
      if (char == '\n') {
        int j = i;
        while (j < len &&
            (clean[j] == '\n' || clean[j] == '\r' || clean[j] == ' ')) {
          j++;
        }
        if (j > i + 1 ||
            (i > start &&
                (clean[i - 1] == '.' ||
                    clean[i - 1] == '!' ||
                    clean[i - 1] == '?'))) {
          final candidate = clean.substring(start, i).trim();
          if (candidate.isNotEmpty) {
            sentences.add(candidate);
          }
          start = j;
          i = j - 1;
          continue;
        }
      }

      if (char == '.' || char == '!' || char == '?') {
        if (char == '.') {
          // Ellipsis check
          if ((i + 1 < len && clean[i + 1] == '.') ||
              (i > 0 && clean[i - 1] == '.')) {
            continue;
          }
          // Decimal check (digit before and digit after)
          if (i > 0 &&
              i + 1 < len &&
              _digitRegex.hasMatch(clean[i - 1]) &&
              _digitRegex.hasMatch(clean[i + 1])) {
            continue;
          }

          // Word preceding period check
          int wordStart = i - 1;
          while (wordStart >= start &&
              !_wordBoundaryRegex.hasMatch(clean[wordStart])) {
            wordStart--;
          }
          wordStart++;
          final word = clean
              .substring(wordStart, i)
              .toLowerCase()
              .replaceAll(_wordTrimRegex, '');

          // Single letter initial check like "J." in "J. B. Lightfoot"
          if (word.length == 1 && _singleLetterRegex.hasMatch(word)) {
            continue;
          }

          if (_abbreviations.contains(word)) {
            continue;
          }
        }

        // Check if closing quotation or bracket follows the punctuation
        int endPunct = i;
        while (endPunct + 1 < len &&
            (clean[endPunct + 1] == '"' ||
                clean[endPunct + 1] == '\'' ||
                clean[endPunct + 1] == '\u201D' ||
                clean[endPunct + 1] == '\u2019' ||
                clean[endPunct + 1] == ')' ||
                clean[endPunct + 1] == ']')) {
          endPunct++;
        }

        // Check if end of text or followed by whitespace
        if (endPunct + 1 >= len ||
            _whitespaceRegex.hasMatch(clean[endPunct + 1])) {
          final sentence = clean.substring(start, endPunct + 1).trim();
          if (sentence.isNotEmpty) {
            sentences.add(sentence);
          }
          int nextStart = endPunct + 1;
          while (nextStart < len &&
              _whitespaceRegex.hasMatch(clean[nextStart])) {
            nextStart++;
          }
          start = nextStart;
          i = start - 1;
        }
      }
    }

    if (start < len) {
      final remaining = clean.substring(start).trim();
      if (remaining.isNotEmpty) {
        sentences.add(remaining);
      }
    }

    return sentences;
  }

  static String buildContextualSnippet({
    required List<String> sentences,
    required int sentenceIndex,
    String? questionContext,
    String? fieldPrefix,
  }) {
    final windowStart = (sentenceIndex - 4).clamp(0, sentenceIndex);
    final selectedSentences = sentences.sublist(windowStart, sentenceIndex + 1);
    var windowText = selectedSentences.join(' ');
    if (windowStart > 0) {
      windowText = '... $windowText';
    }
    if (fieldPrefix != null && fieldPrefix.isNotEmpty) {
      windowText = '$fieldPrefix$windowText';
    }
    if (questionContext != null && questionContext.trim().isNotEmpty) {
      return 'Q. ${questionContext.trim()}\n$windowText';
    }
    return windowText;
  }

  static List<String> get catalogPaths => LibraryDatabase.getAllCatalogPaths();

  @visibleForTesting
  static int get totalIndexedCitations =>
      _indexedSources.values.fold(0, (sum, list) => sum + list.length) +
      _webCitations.length;

  @visibleForTesting
  static bool get isInFlightIndexing => _inFlightIndexing != null;

  @visibleForTesting
  static void clear() {
    _generation++;
    _indexedSources.clear();
    _webCitations = const [];
    _chapterIndex.clear();
    _verseIndex.clear();
    _inFlightIndexing = null;
    _isCatalogFullyIndexed = false;
    _isWebIndexLoaded = false;
    _isWebIndexAssetMissing = false;
  }

  static void _setWebCitations(List<ReverseCitation> citations) {
    final needsRebuild = _webCitations.isNotEmpty || _indexedSources.isNotEmpty;
    _webCitations = citations;
    _isWebIndexLoaded = true;
    _isWebIndexAssetMissing = false;
    if (needsRebuild) {
      _rebuildIndices();
    } else {
      _insertCitations(citations);
    }
  }

  /// Indexes a prebuilt gzipped web reverse-citation payload directly.
  /// Useful for deterministic unit tests without loading the full catalog.
  @visibleForTesting
  static void indexWebCitationsBytes(Uint8List gzippedBytes) {
    final citations = parseWebReverseCitationsInBackground(gzippedBytes);
    _setWebCitations(citations);
  }

  static void prune() {
    bool changed = false;
    while (_indexedSources.length > maxIndexedSources) {
      final removedKey = _indexedSources.keys.first;
      _indexedSources.remove(removedKey);
      changed = true;
    }
    if (changed) {
      _isCatalogFullyIndexed = false;
      _rebuildIndices();
    }
  }

  static Future<List<ReverseCitation>?> _loadWebIndexInBackground({
    required int runGeneration,
  }) async {
    if (_isWebIndexLoaded || _isWebIndexAssetMissing) return null;
    try {
      final data = await rootBundle.load(webCitationsAssetPath);
      if (runGeneration != _generation) return null;
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final citations = await compute(
        parseWebReverseCitationsInBackground,
        bytes,
      );
      if (runGeneration != _generation) return null;
      return citations;
    } on FlutterError catch (e) {
      // Minimal test bundles may omit the gzipped web index asset; mark missing
      // so subsequent ensureIndexed() calls do not retry indefinitely.
      if (runGeneration == _generation &&
          e.message.contains('Unable to load asset')) {
        _isWebIndexAssetMissing = true;
      }
      debugPrint('Web reverse-citation index asset missing: $e');
      return null;
    } catch (e) {
      // Transient load/decode errors are left retryable on the next ensureIndexed().
      debugPrint('Web reverse-citation index load failed: $e');
      return null;
    }
  }

  static Future<void> ensureIndexed({
    int concurrency = indexingConcurrencyLimit,
  }) {
    if (_isCatalogFullyIndexed &&
        (_isWebIndexLoaded || _isWebIndexAssetMissing)) {
      return Future<void>.value();
    }
    if (_inFlightIndexing != null) return _inFlightIndexing!;
    final runGeneration = _generation;
    final future = () async {
      try {
        final catalogPaths = ReverseCitationService.catalogPaths;
        final unindexedPaths = <String>[];

        for (final path in catalogPaths) {
          if (_indexedSources.containsKey(path)) {
            final existing = _indexedSources.remove(path)!;
            _indexedSources[path] = existing;
          } else {
            unindexedPaths.add(path);
          }
        }

        final webFuture = _loadWebIndexInBackground(
          runGeneration: runGeneration,
        );
        final booksFuture = unindexedPaths.isNotEmpty
            ? _loadPathsConcurrently(
                unindexedPaths,
                concurrency: concurrency,
                runGeneration: runGeneration,
              )
            : Future<List<List<ReverseCitation>?>>.value(const []);

        final webCitations = await webFuture;
        final bookResults = await booksFuture;
        if (runGeneration != _generation) return;

        // Apply web citations first, then offline catalog paths in canonical
        // order so index ordering is always deterministic and matches _rebuildIndices().
        if (webCitations != null) {
          _setWebCitations(webCitations);
        }
        for (int i = 0; i < unindexedPaths.length; i++) {
          final citations = bookResults[i];
          if (citations != null) {
            _addIndexedSource(unindexedPaths[i], citations);
          }
        }
        if (catalogPaths.isNotEmpty &&
            catalogPaths.every(_indexedSources.containsKey) &&
            (_isWebIndexLoaded || _isWebIndexAssetMissing)) {
          _isCatalogFullyIndexed = true;
        }
      } finally {
        if (_generation == runGeneration) {
          _inFlightIndexing = null;
        }
      }
    }();
    _inFlightIndexing = future;
    return future;
  }

  static Future<List<List<ReverseCitation>?>> _loadPathsConcurrently(
    List<String> paths, {
    required int concurrency,
    required int runGeneration,
  }) async {
    if (paths.isEmpty) return const [];

    final results = List<List<ReverseCitation>?>.filled(paths.length, null);
    int index = 0;

    Future<void> worker() async {
      final batchInputs = <({int pathIndex, CitationParseParams params})>[];
      while (index < paths.length) {
        if (runGeneration != _generation) return;
        final pathIndex = index++;
        if (pathIndex >= paths.length) break;
        final path = paths[pathIndex];

        try {
          if (path.endsWith('.gz')) {
            final data = await rootBundle.load(path);
            final bytes = data.buffer.asUint8List(
              data.offsetInBytes,
              data.lengthInBytes,
            );
            batchInputs.add((
              pathIndex: pathIndex,
              params: CitationParseParams(sourceKey: path, gzippedBytes: bytes),
            ));
          } else {
            final rawJson = await rootBundle.loadString(path);
            batchInputs.add((
              pathIndex: pathIndex,
              params: CitationParseParams(sourceKey: path, rawJson: rawJson),
            ));
          }
        } catch (e, stack) {
          debugPrint('Error loading $path for indexing: $e\n$stack');
        }
      }

      if (batchInputs.isEmpty || runGeneration != _generation) return;

      try {
        final batchResults = await compute(parseBookCitationBatchInBackground, [
          for (final item in batchInputs) item.params,
        ]);
        for (final item in batchInputs) {
          results[item.pathIndex] = batchResults[item.params.sourceKey];
        }
      } catch (_) {
        // Fallback to per-book parsing so one malformed book in a batch does not
        // prevent valid books in the same worker slice from being indexed.
        for (final item in batchInputs) {
          if (runGeneration != _generation) return;
          try {
            results[item.pathIndex] = await compute(
              parseBookCitationsInBackground,
              item.params,
            );
          } catch (e, stack) {
            debugPrint('Error indexing ${item.params.sourceKey}: $e\n$stack');
          }
        }
      }
    }

    final workerCount = concurrency.clamp(1, paths.length);
    final workers = List.generate(workerCount, (_) => worker());
    await Future.wait(workers);

    return results;
  }

  static void _insertCitations(Iterable<ReverseCitation> citations) {
    for (final rc in citations) {
      final c = rc.citation;
      final b = c.bookNumber;

      if (c.verseSystem == 'modern' || (b == 34 && c.chapter == 4)) {
        if (c.isEntireChapter) {
          final resolvedChapter = BibleVerseResolver.masoreticToVulgateChapter(
            bookNumber: b,
            chapter: c.chapter,
          );
          _chapterIndex
              .putIfAbsent(b, () => {})
              .putIfAbsent(resolvedChapter, () => [])
              .add(rc);
        } else if (c.verse != null) {
          final start = c.verse!;
          final end = c.endVerse ?? start;
          final seenCoords = <(int, int)>{};
          for (int v = start; v <= end; v++) {
            final resolvedList = BibleVerseResolver.masoreticToVulgateVerses(
              bookNumber: b,
              chapter: c.chapter,
              verse: v,
            );
            for (final resolved in resolvedList) {
              if (!seenCoords.add((resolved.chapter, resolved.verse))) {
                continue;
              }
              _verseIndex
                  .putIfAbsent(b, () => {})
                  .putIfAbsent(resolved.chapter, () => {})
                  .putIfAbsent(resolved.verse, () => [])
                  .add(rc);
            }
          }
        }
      } else {
        final ch = c.chapter;
        if (c.isEntireChapter) {
          _chapterIndex
              .putIfAbsent(b, () => {})
              .putIfAbsent(ch, () => [])
              .add(rc);
        } else if (c.verse != null) {
          final start = c.verse!;
          final end = c.endVerse ?? start;
          final bookChapterMap = _verseIndex
              .putIfAbsent(b, () => {})
              .putIfAbsent(ch, () => {});
          for (int v = start; v <= end; v++) {
            bookChapterMap.putIfAbsent(v, () => []).add(rc);
          }
        }
      }
    }
  }

  static void _rebuildIndices() {
    _chapterIndex.clear();
    _verseIndex.clear();

    if (_webCitations.isNotEmpty) {
      _insertCitations(_webCitations);
    }
    for (final citations in _indexedSources.values) {
      _insertCitations(citations);
    }
  }

  static void _addIndexedSource(
    String sourceKey,
    List<ReverseCitation> citations,
  ) {
    bool needsFullRebuild = false;
    if (_indexedSources.containsKey(sourceKey)) {
      _indexedSources.remove(sourceKey);
      needsFullRebuild = true;
    } else if (_indexedSources.length >= maxIndexedSources) {
      _indexedSources.remove(_indexedSources.keys.first);
      _isCatalogFullyIndexed = false;
      needsFullRebuild = true;
    }

    _indexedSources[sourceKey] = citations;
    if (needsFullRebuild) {
      _rebuildIndices();
    } else {
      _insertCitations(citations);
    }
  }

  static void indexBookData(String sourceKey, ParsedBookData bookData) {
    final citations = _extractCitationsFromBookData(sourceKey, bookData);
    _addIndexedSource(sourceKey, citations);
  }

  static List<ReverseCitation> getChapterCitations(
    int bookNumber,
    int chapter,
  ) {
    return _chapterIndex[bookNumber]?[chapter] ?? const [];
  }

  static List<ReverseCitation> getVerseCitations(
    int bookNumber,
    int chapter,
    int verseNumber,
  ) {
    return _verseIndex[bookNumber]?[chapter]?[verseNumber] ?? const [];
  }
}
