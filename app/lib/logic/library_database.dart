import 'dart:async';
import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'catalog/library_catalog.dart';
import 'reader/library_models.dart';
import 'reader/library_passage_segmenter.dart';

export 'catalog/library_catalog.dart';
export 'reader/library_models.dart';
export 'reader/library_passage_segmenter.dart';

typedef LibraryDatabase = LibraryHelper;

class _SearchableBookItem {
  final String bookTitle;
  final String sectionId;
  final String sectionTitle;
  final String fullText;
  final String lowerText;
  final int itemIndex;
  final int? questionNumber;
  final bool isProse;
  final bool stripLeadingNumber;

  _SearchableBookItem({
    required this.bookTitle,
    required this.sectionId,
    required this.sectionTitle,
    required this.fullText,
    required this.lowerText,
    required this.itemIndex,
    this.questionNumber,
    this.isProse = false,
    this.stripLeadingNumber = false,
  });
}

ParsedBookData _parseBookDataInBackground(String rawJson) {
  final map = json.decode(rawJson) as Map<String, dynamic>;
  return ParsedBookData.fromJson(map);
}

ParsedBookData _parseGzippedBookDataInBackground(Uint8List gzippedBytes) {
  final decoded = const GZipDecoder().decodeBytes(gzippedBytes);
  final rawJson = utf8.decode(decoded);
  return _parseBookDataInBackground(rawJson);
}

List<_SearchableBookItem> _parseSearchableItemsInBackground(String rawJson) {
  final book = _parseBookDataInBackground(rawJson);
  return LibraryHelper._extractSearchableItems(book);
}

List<_SearchableBookItem> _parseGzippedSearchableItemsInBackground(
  Uint8List gzippedBytes,
) {
  final book = _parseGzippedBookDataInBackground(gzippedBytes);
  return LibraryHelper._extractSearchableItems(book);
}

class LibraryHelper {
  static const int maxCacheSize = 5;
  static const int maxSearchIndexSize = 30;
  static final Map<String, ParsedBookData> _cache = {};
  static final Map<String, List<_SearchableBookItem>> _searchIndex = {};
  static final Map<String, Future<ParsedBookData>> _inFlight = {};
  static final Map<String, Zone> _inFlightZone = {};
  static final Map<String, Future<List<_SearchableBookItem>>> _inFlightSearch =
      {};

  @visibleForTesting
  static int get cacheSize => _cache.length;

  /// Synchronously returns cached [ParsedBookData] for [assetPath] if already
  /// loaded in memory, or `null` otherwise.
  static ParsedBookData? getCachedBookData(String assetPath) =>
      _cache[assetPath];

  @visibleForTesting
  static int get searchIndexSize => _searchIndex.length;

  @visibleForTesting
  static void clearCache() {
    _cache.clear();
    _searchIndex.clear();
    _inFlight.clear();
    _inFlightZone.clear();
    _inFlightSearch.clear();
  }

  @visibleForTesting
  static void clearSearchIndex() {
    _searchIndex.clear();
    _inFlightSearch.clear();
  }

  // Backward compatibility forwarding methods and properties
  static List<LibraryBookItem> getCatalog() => LibraryCatalog.getCatalog();
  static List<String> getAllCatalogPaths() =>
      LibraryCatalog.getAllCatalogPaths();
  static LibraryBookItem? findBookById(
    String bookId, {
    List<LibraryBookItem>? catalog,
  }) => LibraryCatalog.findBookById(bookId, catalog: catalog);
  static ResolvedLibraryTarget? resolveTarget({
    String? bookId,
    String? volumeKey,
    String? assetPath,
    List<LibraryBookItem>? catalog,
    bool fallbackToFirstBook = false,
    bool fallbackToFirstVolume = false,
  }) => LibraryCatalog.resolveTarget(
    bookId: bookId,
    volumeKey: volumeKey,
    assetPath: assetPath,
    catalog: catalog,
    fallbackToFirstBook: fallbackToFirstBook,
    fallbackToFirstVolume: fallbackToFirstVolume,
  );

  static List<BaltimoreVolume> get baltimoreVolumes =>
      LibraryCatalog.baltimoreVolumes;
  static List<BaltimoreVolume> get ignatiusVolumes =>
      LibraryCatalog.ignatiusVolumes;
  static List<BaltimoreVolume> get polycarpVolumes =>
      LibraryCatalog.polycarpVolumes;
  static List<BaltimoreVolume> get justinVolumes =>
      LibraryCatalog.justinVolumes;
  static List<BaltimoreVolume> get irenaeusVolumes =>
      LibraryCatalog.irenaeusVolumes;
  static List<BaltimoreVolume> get confessionsVolumes =>
      LibraryCatalog.confessionsVolumes;
  static List<BaltimoreVolume> get cityOfGodVolumes =>
      LibraryCatalog.cityOfGodVolumes;
  static List<BaltimoreVolume> get cyrilVolumes => LibraryCatalog.cyrilVolumes;
  static List<BaltimoreVolume> get gregoryVolumes =>
      LibraryCatalog.gregoryVolumes;
  static List<BaltimoreVolume> get gregoryPastoralRuleVolumes =>
      LibraryCatalog.gregoryPastoralRuleVolumes;
  static List<BaltimoreVolume> get chrysostomOnThePriesthoodVolumes =>
      LibraryCatalog.chrysostomOnThePriesthoodVolumes;
  static List<BaltimoreVolume> get damasceneOrthodoxFaithVolumes =>
      LibraryCatalog.damasceneOrthodoxFaithVolumes;
  static List<BaltimoreVolume> get ambroseVolumes =>
      LibraryCatalog.ambroseVolumes;
  static List<BaltimoreVolume> get leoGreatVolumes =>
      LibraryCatalog.leoGreatVolumes;
  static List<BaltimoreVolume> get cyprianVolumes =>
      LibraryCatalog.cyprianVolumes;
  static List<BaltimoreVolume> get summaTheologiaeVolumes =>
      LibraryCatalog.summaTheologiaeVolumes;
  static List<BaltimoreVolume> get summaContraGentilesVolumes =>
      LibraryCatalog.summaContraGentilesVolumes;
  static List<BaltimoreVolume> get storyOfASoulVolumes =>
      LibraryCatalog.storyOfASoulVolumes;
  static List<BaltimoreVolume> get catherineDialogueVolumes =>
      LibraryCatalog.catherineDialogueVolumes;
  static List<BaltimoreVolume> get spiritualCombatVolumes =>
      LibraryCatalog.spiritualCombatVolumes;
  static List<BaltimoreVolume> get aquinasCompendiumVolumes =>
      LibraryCatalog.aquinasCompendiumVolumes;
  static List<BaltimoreVolume> get aquinasCatecheticalVolumes =>
      LibraryCatalog.aquinasCatecheticalVolumes;
  static List<BaltimoreVolume> get anselmCurDeusHomoVolumes =>
      LibraryCatalog.anselmCurDeusHomoVolumes;
  static List<BaltimoreVolume> get devoutLifeVolumes =>
      LibraryCatalog.devoutLifeVolumes;
  static List<BaltimoreVolume> get salesLoveOfGodVolumes =>
      LibraryCatalog.salesLoveOfGodVolumes;
  static List<BaltimoreVolume> get teresaWayOfPerfectionVolumes =>
      LibraryCatalog.teresaWayOfPerfectionVolumes;
  static List<BaltimoreVolume> get josephusAntiquitiesVolumes =>
      LibraryCatalog.josephusAntiquitiesVolumes;
  static List<BaltimoreVolume> get deadSeaScrollsVolumes =>
      LibraryCatalog.deadSeaScrollsVolumes;

  static Future<ParsedBookData> loadBookData(String assetPath) async {
    if (_cache.containsKey(assetPath)) {
      final cached = _cache.remove(assetPath)!;
      _cache[assetPath] = cached;
      return cached;
    }
    if (_inFlight.containsKey(assetPath) &&
        _inFlightZone[assetPath] == Zone.current) {
      return _inFlight[assetPath]!;
    }
    final future = _loadBookDataInternal(assetPath);
    _inFlight[assetPath] = future;
    _inFlightZone[assetPath] = Zone.current;
    try {
      return await future;
    } finally {
      if (identical(_inFlight[assetPath], future)) {
        _inFlight.remove(assetPath);
        _inFlightZone.remove(assetPath);
      }
    }
  }

  static Future<ParsedBookData> _loadBookDataInternal(String assetPath) async {
    final ParsedBookData parsed;
    if (assetPath.endsWith('.gz')) {
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      parsed = Zone.current == Zone.root
          ? await compute(_parseGzippedBookDataInBackground, bytes)
          : _parseGzippedBookDataInBackground(bytes);
    } else {
      final rawString = await rootBundle.loadString(assetPath);
      parsed = Zone.current == Zone.root
          ? await compute(_parseBookDataInBackground, rawString)
          : _parseBookDataInBackground(rawString);
    }
    if (_cache.length >= maxCacheSize) {
      _cache.remove(_cache.keys.first);
    }
    _cache[assetPath] = parsed;
    return parsed;
  }

  static List<_SearchableBookItem> _extractSearchableItems(
    ParsedBookData book,
  ) {
    final items = <_SearchableBookItem>[];
    for (final sec in book.sections) {
      final stripPrefix = LibraryPassageSegmenter.shouldStripSequentialPrefixes(
        sec,
      );
      for (int i = 0; i < sec.content.length; i++) {
        final item = sec.content[i];
        String fullText = '';
        final isProse = item.type != 'qa' && item.type != 'heading';
        if (item.type == 'qa') {
          final explanationPart =
              (item.explanation != null && item.explanation!.isNotEmpty)
              ? ' ${item.explanation}'
              : '';
          fullText =
              'Q. ${item.questionNumber} ${item.question ?? ""} A. ${item.answer ?? ""}$explanationPart';
        } else {
          fullText = item.text ?? '';
        }
        items.add(
          _SearchableBookItem(
            bookTitle: book.title,
            sectionId: sec.id,
            sectionTitle: sec.title,
            fullText: fullText,
            lowerText: fullText.toLowerCase(),
            itemIndex: i,
            questionNumber: item.type == 'qa' ? item.questionNumber : null,
            isProse: isProse,
            stripLeadingNumber: isProse && stripPrefix,
          ),
        );
      }
    }
    return items;
  }

  static void _putSearchIndex(
    String assetPath,
    List<_SearchableBookItem> items,
  ) {
    if (_searchIndex.containsKey(assetPath)) {
      _searchIndex.remove(assetPath);
    } else if (_searchIndex.length >= maxSearchIndexSize) {
      _searchIndex.remove(_searchIndex.keys.first);
    }
    _searchIndex[assetPath] = items;
  }

  static Future<List<_SearchableBookItem>> _getSearchableItems(
    String assetPath,
  ) async {
    if (_searchIndex.containsKey(assetPath)) {
      final cached = _searchIndex.remove(assetPath)!;
      _searchIndex[assetPath] = cached;
      return cached;
    }
    if (_cache.containsKey(assetPath)) {
      final book = _cache[assetPath]!;
      final items = _extractSearchableItems(book);
      _putSearchIndex(assetPath, items);
      return items;
    }
    if (_inFlightSearch.containsKey(assetPath)) {
      return _inFlightSearch[assetPath]!;
    }
    final future = _loadSearchableItemsInternal(assetPath);
    _inFlightSearch[assetPath] = future;
    try {
      return await future;
    } finally {
      _inFlightSearch.remove(assetPath);
    }
  }

  static Future<List<_SearchableBookItem>> _loadSearchableItemsInternal(
    String assetPath,
  ) async {
    final List<_SearchableBookItem> items;
    if (assetPath.endsWith('.gz')) {
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      items = Zone.current == Zone.root
          ? await compute(_parseGzippedSearchableItemsInBackground, bytes)
          : _parseGzippedSearchableItemsInBackground(bytes);
    } else {
      final rawString = await rootBundle.loadString(assetPath);
      items = Zone.current == Zone.root
          ? await compute(_parseSearchableItemsInBackground, rawString)
          : _parseSearchableItemsInBackground(rawString);
    }
    _putSearchIndex(assetPath, items);
    return items;
  }

  static Future<List<BookSearchResult>> searchCatalog(
    String query, {
    int limit = 50,
    List<LibraryBookItem>? catalog,
  }) async {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) return [];
    final words = cleanQuery
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return [];

    final books = catalog ?? getCatalog();
    final allResults = <BookSearchResult>[];

    for (final bookItem in books) {
      final assetPaths = bookItem.allAssetPaths;
      for (final path in assetPaths) {
        final matchedVolume = bookItem.resolveVolume(
          assetPath: path,
          fallbackToFirst: false,
        );
        try {
          final searchableItems = await _getSearchableItems(path);
          for (final item in searchableItems) {
            final matches = words.every((w) => item.lowerText.contains(w));
            if (matches) {
              int matchIdx = item.lowerText.indexOf(words.first);
              int start = (matchIdx - 30).clamp(0, item.fullText.length);
              int end = (matchIdx + 120).clamp(0, item.fullText.length);
              String snippet = item.fullText
                  .substring(start, end)
                  .replaceAll('\n', ' ');
              if (start > 0) snippet = '...$snippet';
              if (end < item.fullText.length) snippet = '$snippet...';

              final matchedSubIndex = item.isProse
                  ? LibraryPassageSegmenter.findMatchingSubIndexInProse(
                      item.fullText,
                      words,
                      stripLeadingNumber: item.stripLeadingNumber,
                    )
                  : null;

              allResults.add(
                BookSearchResult(
                  bookTitle: item.bookTitle,
                  sectionId: item.sectionId,
                  sectionTitle: item.sectionTitle,
                  matchedSnippet: snippet,
                  bookId: bookItem.id,
                  volumeKey: matchedVolume?.volumeKey,
                  assetPath: path,
                  itemIndex: item.itemIndex,
                  subIndex: matchedSubIndex,
                  questionNumber: item.questionNumber,
                ),
              );
              if (allResults.length >= limit) break;
            }
          }
        } catch (_) {}
        if (allResults.length >= limit) break;
      }
      if (allResults.length >= limit) break;
    }

    return allResults;
  }

  static List<BookSearchResult> searchInBook(
    ParsedBookData book,
    String query,
  ) {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) return [];
    final words = cleanQuery
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return [];

    final results = <BookSearchResult>[];

    for (final sec in book.sections) {
      for (int i = 0; i < sec.content.length; i++) {
        final item = sec.content[i];
        String fullText = '';
        if (item.type == 'qa') {
          final explanationPart =
              (item.explanation != null && item.explanation!.isNotEmpty)
              ? ' ${item.explanation}'
              : '';
          fullText =
              'Q. ${item.questionNumber} ${item.question ?? ""} A. ${item.answer ?? ""}$explanationPart';
        } else {
          fullText = item.text ?? '';
        }

        final lowerText = fullText.toLowerCase();
        final matches = words.every((w) => lowerText.contains(w));
        if (matches) {
          int matchIdx = lowerText.indexOf(words.first);
          int start = (matchIdx - 30).clamp(0, fullText.length);
          int end = (matchIdx + 120).clamp(0, fullText.length);
          String snippet = fullText.substring(start, end).replaceAll('\n', ' ');
          if (start > 0) snippet = '...$snippet';
          if (end < fullText.length) snippet = '$snippet...';

          int? matchedSubIndex;
          if (item.type != 'qa' && item.type != 'heading') {
            final segmented = LibraryPassageSegmenter.segmentSection(sec);
            matchedSubIndex = segmented.findMatchingSubIndex(i, words);
          }

          results.add(
            BookSearchResult(
              bookTitle: book.title,
              sectionId: sec.id,
              sectionTitle: sec.title,
              matchedSnippet: snippet,
              itemIndex: i,
              subIndex: matchedSubIndex,
              questionNumber: item.type == 'qa' ? item.questionNumber : null,
            ),
          );
          if (results.length >= 50) break;
        }
      }
      if (results.length >= 50) break;
    }

    return results;
  }
}
