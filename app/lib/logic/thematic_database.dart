import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:twelve_stars/logic/catalog/library_catalog.dart';
import 'package:twelve_stars/logic/reader/library_models.dart';
import 'package:twelve_stars/logic/search/search_database.dart';
import 'package:twelve_stars/logic/thematic_models.dart';

export 'package:twelve_stars/logic/thematic_models.dart';

class ThematicHelper {
  static const String allPassagesStreamId = 'all';
  static const String deskPassagesStreamId = 'desk';
  static const String curatedStreamId = 'curated';
  static const String pillarStreamPrefix = 'pillar:';
  static const String bookStreamPrefix = 'book:';

  /// Interleaves [curated] passages with [streamItems] (1 curated passage
  /// followed by [streamPerCurated] stream passages) so a vertical reader flows
  /// naturally between Sacred Scripture and Church Fathers.
  static List<ThematicPassage> interleavePassages({
    required List<ThematicPassage> curated,
    required List<ThematicPassage> streamItems,
    int streamPerCurated = 2,
  }) {
    if (curated.isEmpty) return List<ThematicPassage>.from(streamItems);
    if (streamItems.isEmpty) return List<ThematicPassage>.from(curated);
    final step = streamPerCurated < 1 ? 1 : streamPerCurated;
    final combined = <ThematicPassage>[];
    int cIdx = 0;
    int sIdx = 0;
    while (cIdx < curated.length || sIdx < streamItems.length) {
      if (cIdx < curated.length) {
        combined.add(curated[cIdx++]);
      }
      for (int k = 0; k < step && sIdx < streamItems.length; k++) {
        combined.add(streamItems[sIdx++]);
      }
    }
    return combined;
  }

  static List<ThematicPassage>? _cachedPassages;
  static Map<String, int>? _cachedThemeCounts;
  static int? _cachedTotalCount;
  static List<ThematicPassage>? mockPassages;
  static Random? mockRandom;
  static const String assetPath = SearchDatabase.assetPath;

  static String pillarStreamId(String groupId) => '$pillarStreamPrefix$groupId';

  static String bookStreamId(String bookId) => '$bookStreamPrefix$bookId';

  @visibleForTesting
  static void clearCache() {
    _cachedPassages = null;
    _cachedThemeCounts = null;
    _cachedTotalCount = null;
  }

  static const List<ThematicCategoryGroup> categoryGroups =
      ThematicTaxonomyData.categoryGroups;

  static Map<String, String> get allThemes => ThematicTaxonomyData.allThemes;

  static String getThemeTitle(String themeId) =>
      ThematicTaxonomyData.getThemeTitle(themeId);

  /// Human-readable title for any stream ID (`'all'`, `'desk'`, `'pillar:...'`,
  /// `'book:...'`, or one of the 35 theme IDs).
  static String getStreamTitle(
    String streamId, {
    List<LibraryBookItem>? catalog,
  }) {
    if (streamId == allPassagesStreamId) return 'All Passages';
    if (streamId == deskPassagesStreamId) return 'On Your Desk';
    if (streamId.startsWith(pillarStreamPrefix)) {
      final groupId = streamId.substring(pillarStreamPrefix.length).trim();
      final group = ThematicTaxonomyData.getCategoryGroupById(groupId);
      if (group != null) return group.name;
      return groupId.isNotEmpty ? groupId : 'Spiritual Theme';
    }
    if (streamId.startsWith(bookStreamPrefix)) {
      final bookId = streamId.substring(bookStreamPrefix.length).trim();
      if (bookId.isEmpty) return 'Book Passages';
      final book = LibraryCatalog.findBookById(bookId, catalog: catalog);
      if (book != null) return book.title;
      final resolved = LibraryCatalog.resolveTarget(
        bookId: bookId,
        catalog: catalog,
      );
      if (resolved != null) {
        return resolved.volume != null
            ? '${resolved.book.title}: ${resolved.volume!.shortName}'
            : resolved.book.title;
      }
      return bookId;
    }
    return getThemeTitle(streamId);
  }

  static Future<List<ThematicPassage>> loadAllPassages({
    bool forceReload = false,
  }) async {
    if (mockPassages != null) {
      return mockPassages!;
    }

    if (_cachedPassages != null && !forceReload) {
      return _cachedPassages!;
    }

    if (forceReload) {
      _cachedPassages = null;
      _cachedThemeCounts = null;
      _cachedTotalCount = null;
    }

    try {
      if (forceReload) {
        await SearchDatabase.reset();
      }
      _cachedPassages = await SearchDatabase.loadAllThematicPassages();
      _cachedTotalCount = _cachedPassages!.length;
      return _cachedPassages!;
    } catch (_) {
      return [];
    }
  }

  /// Selects the deterministic daily featured passage for [date] in O(1) SQL
  /// (`COUNT(*)` + `LIMIT 1 OFFSET ?`) without loading all 19k passages into
  /// memory, while producing the exact same result as
  /// `ThematicBookmarkHelper.selectDailyFeaturedPassage(allPassages, date)`.
  static Future<ThematicPassage?> getDailyFeaturedPassage(DateTime date) async {
    final seed = date.year * 10000 + date.month * 100 + date.day;
    final inMemory = mockPassages ?? _cachedPassages;
    if (inMemory != null) {
      if (inMemory.isEmpty) return null;
      final random = mockRandom ?? Random(seed);
      return inMemory[random.nextInt(inMemory.length)];
    }

    final total = await getTotalPassageCount();
    if (total <= 0) return null;
    final random = mockRandom ?? Random(seed);
    final offset = random.nextInt(total);
    try {
      return await SearchDatabase.getThematicPassageAtOffset(offset);
    } catch (_) {
      return null;
    }
  }

  static Future<int> getTotalPassageCount() async {
    final inMemory = mockPassages ?? _cachedPassages;
    if (inMemory != null) return inMemory.length;
    if (_cachedTotalCount != null) return _cachedTotalCount!;
    try {
      _cachedTotalCount = await SearchDatabase.getTotalThematicPassageCount();
      return _cachedTotalCount!;
    } catch (_) {
      return 0;
    }
  }

  static Future<Map<String, int>> getThemeCounts() async {
    final inMemory = mockPassages ?? _cachedPassages;
    if (inMemory != null) {
      final counts = <String, int>{};
      for (final p in inMemory) {
        counts[p.primaryTheme] = (counts[p.primaryTheme] ?? 0) + 1;
        for (final s in p.secondaryThemes) {
          counts[s] = (counts[s] ?? 0) + 1;
        }
      }
      return counts;
    }

    if (_cachedThemeCounts != null) {
      return Map<String, int>.from(_cachedThemeCounts!);
    }

    try {
      _cachedThemeCounts = await SearchDatabase.getThematicCounts();
      return Map<String, int>.from(_cachedThemeCounts!);
    } catch (_) {
      return {};
    }
  }

  static Set<String> _expandCatalogBookIds(
    Iterable<String> canonicalBookIds, {
    List<LibraryBookItem>? catalog,
  }) {
    final expanded = <String>{};
    for (final rawBookId in canonicalBookIds) {
      final bookId = rawBookId.trim();
      if (bookId.isEmpty) continue;
      expanded.add(bookId);
      final book = LibraryCatalog.findBookById(bookId, catalog: catalog);
      if (book != null) {
        expanded.addAll(LibraryCatalog.thematicBookIdsFor(book));
      }
    }
    return expanded;
  }

  static Future<int> getPassageCountForBook(LibraryBookItem book) async {
    final ids = LibraryCatalog.thematicBookIdsFor(book);
    final inMemory = mockPassages ?? _cachedPassages;
    if (inMemory != null) {
      return inMemory.where((p) => ids.contains(p.bookId)).length;
    }
    try {
      return await SearchDatabase.getThematicPassageCountForBooks(ids.toList());
    } catch (_) {
      return 0;
    }
  }

  static Future<int> getPassageCountForDeskBooks(
    List<String> deskBookIds, {
    List<LibraryBookItem>? catalog,
  }) async {
    if (deskBookIds.isEmpty) return 0;
    final ids = _expandCatalogBookIds(deskBookIds, catalog: catalog);
    if (ids.isEmpty) return 0;
    final inMemory = mockPassages ?? _cachedPassages;
    if (inMemory != null) {
      return inMemory.where((p) => ids.contains(p.bookId)).length;
    }
    try {
      return await SearchDatabase.getThematicPassageCountForBooks(ids.toList());
    } catch (_) {
      return 0;
    }
  }

  static Future<List<ThematicPassage>> getPassagesForTheme(
    String themeId, {
    bool shuffle = true,
  }) async {
    List<ThematicPassage> filtered;
    final inMemory = mockPassages ?? _cachedPassages;
    if (inMemory != null) {
      filtered = inMemory
          .where(
            (p) =>
                p.primaryTheme == themeId ||
                p.secondaryThemes.contains(themeId),
          )
          .toList();
    } else {
      try {
        filtered = await SearchDatabase.getThematicPassagesForTheme(themeId);
      } catch (_) {
        filtered = [];
      }
    }

    if (shuffle && filtered.isNotEmpty) {
      filtered.shuffle(mockRandom ?? Random());
    }
    return filtered;
  }

  /// Resolves passages for any supported [streamId]:
  /// - `'all'` → all curated passages
  /// - `'desk'` → passages from [deskBookIds]
  /// - `'pillar:<groupId>'` → all passages across every theme in that pillar
  /// - `'book:<bookId>'` → all passages from that canonical book (and its volumes)
  /// - any theme ID → same as [getPassagesForTheme]
  static Future<List<ThematicPassage>> getPassagesForStream(
    String streamId, {
    List<String> deskBookIds = const [],
    List<LibraryBookItem>? catalog,
    bool shuffle = true,
  }) async {
    List<ThematicPassage> results;
    final inMemory = mockPassages ?? _cachedPassages;

    if (streamId == allPassagesStreamId) {
      results = List<ThematicPassage>.from(await loadAllPassages());
    } else if (streamId == deskPassagesStreamId) {
      if (deskBookIds.isEmpty) {
        results = <ThematicPassage>[];
      } else {
        final expanded = _expandCatalogBookIds(deskBookIds, catalog: catalog);
        if (expanded.isEmpty) {
          results = <ThematicPassage>[];
        } else if (inMemory != null) {
          results = inMemory.where((p) => expanded.contains(p.bookId)).toList();
        } else {
          try {
            results = await SearchDatabase.getThematicPassagesForBooks(
              expanded.toList(),
            );
          } catch (_) {
            results = <ThematicPassage>[];
          }
        }
      }
    } else if (streamId.startsWith(pillarStreamPrefix)) {
      final groupId = streamId.substring(pillarStreamPrefix.length).trim();
      final group = ThematicTaxonomyData.getCategoryGroupById(groupId);
      if (group == null) {
        results = <ThematicPassage>[];
      } else {
        final themeSet = group.themes.keys.toSet();
        if (inMemory != null) {
          results = inMemory
              .where(
                (p) =>
                    themeSet.contains(p.primaryTheme) ||
                    p.secondaryThemes.any(themeSet.contains),
              )
              .toList();
        } else {
          try {
            results = await SearchDatabase.getThematicPassagesForThemes(
              themeSet.toList(),
            );
          } catch (_) {
            results = <ThematicPassage>[];
          }
        }
      }
    } else if (streamId.startsWith(bookStreamPrefix)) {
      final bookId = streamId.substring(bookStreamPrefix.length).trim();
      if (bookId.isEmpty) {
        results = <ThematicPassage>[];
      } else {
        final expanded = _expandCatalogBookIds([bookId], catalog: catalog);
        if (inMemory != null) {
          results = inMemory.where((p) => expanded.contains(p.bookId)).toList();
        } else {
          try {
            results = await SearchDatabase.getThematicPassagesForBooks(
              expanded.toList(),
            );
          } catch (_) {
            results = <ThematicPassage>[];
          }
        }
      }
    } else {
      return getPassagesForTheme(streamId, shuffle: shuffle);
    }

    if (shuffle && results.isNotEmpty) {
      results.shuffle(mockRandom ?? Random());
    }
    return results;
  }
}
