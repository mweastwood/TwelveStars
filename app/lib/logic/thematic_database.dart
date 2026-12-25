import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:twelve_stars/logic/search/search_database.dart';
import 'package:twelve_stars/logic/thematic_models.dart';

export 'package:twelve_stars/logic/thematic_models.dart';

class ThematicHelper {
  static List<ThematicPassage>? _cachedPassages;
  static Map<String, int>? _cachedThemeCounts;
  static List<ThematicPassage>? mockPassages;
  static Random? mockRandom;
  static const String assetPath = SearchDatabase.assetPath;

  @visibleForTesting
  static void clearCache() {
    _cachedPassages = null;
    _cachedThemeCounts = null;
  }

  static const List<ThematicCategoryGroup> categoryGroups =
      ThematicTaxonomyData.categoryGroups;

  static Map<String, String> get allThemes => ThematicTaxonomyData.allThemes;

  static String getThemeTitle(String themeId) =>
      ThematicTaxonomyData.getThemeTitle(themeId);

  static Future<List<ThematicPassage>> loadAllPassages({
    bool forceReload = false,
  }) async {
    if (mockPassages != null) {
      return mockPassages!;
    }

    if (_cachedPassages != null && !forceReload) {
      return _cachedPassages!;
    }

    try {
      if (forceReload) {
        await SearchDatabase.reset();
      }
      _cachedPassages = await SearchDatabase.loadAllThematicPassages();
      return _cachedPassages!;
    } catch (_) {
      return [];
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
}
