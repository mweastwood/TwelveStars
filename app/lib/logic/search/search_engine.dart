import 'dart:math' as math;

import 'package:drift/drift.dart' show QueryRow;

import '../bible_database.dart';
import '../bible_metadata.dart';
import '../catalog/library_catalog.dart';
import '../thematic_models.dart';
import 'search_database.dart';
import 'search_models.dart';
import 'search_query_parser.dart';

/// Optional hook for injecting personal Notes & Favorites in tests without
/// opening the full user SQLite database.
typedef PersonalNotesFetcher =
    Future<List<SearchResultItem>> Function(ParsedSearchQuery parsed);

/// Unified offline cross-corpus search engine powering Twelve Stars Search.
///
/// Combines:
/// - Prebuilt SQLite FTS5 weighted BM25 ranking across Bible (all 7 bundled
///   translations), Library (122 books/volumes), Prayers (all languages), and
///   Saints (223 saints)
/// - Multi-passage Bible OneBox lookups + "Cited in Library" cross-references
/// - Instant Book / Saint / Theme OneBox jump cards
/// - Multilingual deduplication by `groupKey` with active-translation preference
/// - Per-book diversity damping so no single book monopolizes top hits
/// - Best Match (BM25) vs. Chronological Timeline sorting
/// - Live search across the user's personal Notes & Favorites
/// - Offline Catholic synonym expansion chips & "Did you mean?" typo recovery
class SearchEngine {
  static PersonalNotesFetcher? personalNotesFetcherOverride;

  /// Runs a unified search query across all enabled corpora.
  static Future<SearchResponse> search({
    required String query,
    SearchCorpus? corpusFilter,
    SearchEra? eraFilter,
    String? bookIdFilter,
    SearchSortMode sortMode = SearchSortMode.relevance,
    String activeBibleTranslation = 'cpdv',
    String activePrayerLanguage = 'english',
    String verseSystem = 'vulgate',
    bool includePersonalNotes = true,
    int limit = 80,
  }) async {
    final parsed = SearchQueryParser.parse(query, verseSystem: verseSystem);
    if (parsed.rawQuery.isEmpty) {
      return SearchResponse(query: query);
    }

    final effectiveCorpus = corpusFilter ?? parsed.scopedCorpus;
    final effectiveEra = eraFilter ?? parsed.scopedEra;
    final isBookScoped = bookIdFilter != null && bookIdFilter.isNotEmpty;

    // 0. Instant Summa Theologiae OneBox jump (e.g. "ST I, q. 2, a. 3")
    final summaOneBox = <SummaOneBoxResult>[];
    if ((!isBookScoped || bookIdFilter == 'summa_theologiae') &&
        parsed.summaReference != null) {
      final resolvedSumma = await SearchDatabase.getSummaOneBox(
        parsed.summaReference!,
      );
      if (resolvedSumma != null) {
        summaOneBox.add(resolvedSumma);
      }
    }
    if (parsed.isPureSummaRefQuery && summaOneBox.isNotEmpty) {
      return SearchResponse(
        query: parsed.rawQuery,
        summaOneBox: summaOneBox,
        isPureSummaRefQuery: true,
      );
    }

    // 1. Multi-passage Bible OneBox + "Cited in Library" cross-references
    final bibleOneBox = <BibleOneBoxResult>[];
    if (!isBookScoped && parsed.bibleCitations.isNotEmpty) {
      for (final cite in parsed.bibleCitations) {
        final verseRows = await SearchDatabase.getBibleVerses(
          bookAbbrev: cite.abbrev,
          chapter: cite.chapter,
          startVerse: cite.verse,
          endVerse: cite.endVerse,
          preferredTranslation: activeBibleTranslation,
        );
        final resolvedTrans = verseRows.isNotEmpty
            ? verseRows.first.read<String>('translation')
            : activeBibleTranslation.toLowerCase();
        final verses = verseRows
            .map(
              (r) => BibleOneBoxVerse(
                verseNumber: r.read<int>('verse'),
                text: r.read<String>('body'),
              ),
            )
            .toList();

        final cited = await SearchDatabase.getLibraryCitations(
          bookAbbrev: cite.abbrev,
          chapter: cite.chapter,
          verse: cite.verse,
          limit: 12,
        );
        final citedItems = cited.rows
            .map(
              (r) => _rowToResultItem(
                r,
                highlightTerms: [cite.displayLabel, cite.bookName],
                bm25Score: 0.0,
              ),
            )
            .toList();

        bibleOneBox.add(
          BibleOneBoxResult(
            citation: cite,
            translationCode: resolvedTrans,
            verses: verses,
            citedInLibrary: citedItems,
            totalCitedInLibrary: cited.totalCount,
          ),
        );
      }
    }

    // Pure Bible reference queries (e.g. "John 3:16; Rom 8:28") focus on OneBox
    // + "Cited in Library" without noisy FTS hits on numerals.
    if (parsed.isPureBibleRefQuery && bibleOneBox.isNotEmpty) {
      final citedFlat = <SearchResultItem>[];
      final seenCited = <int>{};
      for (final box in bibleOneBox) {
        for (final item in box.citedInLibrary) {
          if (seenCited.add(item.docId)) {
            citedFlat.add(item);
          }
        }
      }
      return SearchResponse(
        query: parsed.rawQuery,
        bibleOneBox: bibleOneBox,
        results: citedFlat,
        countsByCorpus: {
          if (citedFlat.isNotEmpty) SearchCorpus.library: citedFlat.length,
        },
        isPureBibleRefQuery: true,
      );
    }

    // 2. Entity OneBox jump cards (Books, Saints, Themes)
    final entityJumps = <SearchEntityJump>[];
    if (!isBookScoped && parsed.ftsMatchQuery.isNotEmpty) {
      try {
        final jumpRows = await SearchDatabase.queryFts(
          ftsMatchQuery: parsed.ftsMatchQuery,
          corpora: const ['book', 'saint', 'theme'],
          limit: 8,
        );
        final seenJumps = <String>{};
        for (final r in jumpRows) {
          final corpusStr = r.read<String>('corpus');
          final title = r.read<String>('title');
          final bookId = r.read<String>('book_id');
          final key = '$corpusStr:$bookId';
          if (!seenJumps.add(key)) continue;

          // Promote entity to OneBox if title closely matches at least one query token
          final lowerTitle = title.toLowerCase();
          final titleHit = parsed.positiveTokens.any(
            (tok) => tok.length >= 3 && lowerTitle.contains(tok),
          );
          if (!titleHit && entityJumps.length >= 2) continue;

          entityJumps.add(
            SearchEntityJump(
              entityType: corpusStr,
              id: bookId,
              title: title,
              subtitle: r.read<String>('subtitle'),
              description: r.read<String>('body'),
              authorSaintId: r.readNullable<String>('author_saint_id'),
              assetPath: r.readNullable<String>('asset_path'),
            ),
          );
          if (entityJumps.length >= 4) break;
        }
      } catch (_) {
        // Ignore malformed FTS syntax edge cases gracefully
      }
    }

    // 3. Main FTS5 search across all primary passage corpora
    final rawFtsRows = <QueryRow>[];
    if (parsed.ftsMatchQuery.isNotEmpty) {
      try {
        rawFtsRows.addAll(
          await SearchDatabase.queryFts(
            ftsMatchQuery: parsed.ftsMatchQuery,
            corpora: isBookScoped
                ? const ['library']
                : const ['bible', 'library', 'prayer', 'saint'],
            bookId: bookIdFilter,
            authorFilter: parsed.scopedAuthor,
            sortMode: sortMode,
            limit: isBookScoped ? 150 : 450,
          ),
        );
      } catch (_) {
        // Fallback: retry with a plain phrase-escaped query if operator syntax fails
        final safeFallback = parsed.positiveTokens.map((t) => '"$t"').join(' ');
        if (safeFallback.isNotEmpty) {
          try {
            rawFtsRows.addAll(
              await SearchDatabase.queryFts(
                ftsMatchQuery: safeFallback,
                corpora: isBookScoped
                    ? const ['library']
                    : const ['bible', 'library', 'prayer', 'saint'],
                bookId: bookIdFilter,
                authorFilter: parsed.scopedAuthor,
                sortMode: sortMode,
                limit: isBookScoped ? 150 : 450,
              ),
            );
          } catch (_) {}
        }
      }
    }

    // 4. Deduplicate multilingual Bible verses & Prayers by `group_key`
    final deduped = _deduplicateMultilingualRows(
      rawFtsRows,
      activeBibleTranslation: activeBibleTranslation.toLowerCase(),
      activePrayerLanguage: activePrayerLanguage.toLowerCase(),
    );

    final allItems = deduped
        .map(
          (entry) => _rowToResultItem(
            entry.row,
            highlightTerms: parsed.highlightTerms,
            bm25Score: entry.score,
          ),
        )
        .toList();

    // 5. Merge personal Notes & Favorites (live from user DB)
    if (includePersonalNotes &&
        !isBookScoped &&
        parsed.positiveTokens.isNotEmpty) {
      final personalHits = await _searchPersonalNotes(parsed);
      allItems.addAll(personalHits);
    }

    // 6. Compute facet counts BEFORE applying active corpus/era filter chips
    final countsByCorpus = <SearchCorpus, int>{};
    final countsByEra = <SearchEra, int>{};
    for (final item in allItems) {
      countsByCorpus[item.corpus] = (countsByCorpus[item.corpus] ?? 0) + 1;
      if (effectiveCorpus == null || item.corpus == effectiveCorpus) {
        countsByEra[item.era] = (countsByEra[item.era] ?? 0) + 1;
      }
    }

    // 7. Apply active FilterChips (corpus + era)
    var filtered = allItems.where((item) {
      if (effectiveCorpus != null && item.corpus != effectiveCorpus) {
        return false;
      }
      if (effectiveEra != null && item.era != effectiveEra) {
        return false;
      }
      return true;
    }).toList();

    // 8. Final ranking: Diversity-damped BM25 (relevance) OR Chronological Timeline
    if (sortMode == SearchSortMode.chronological) {
      filtered.sort((a, b) {
        final yearCmp = a.eraYear.compareTo(b.eraYear);
        if (yearCmp != 0) return yearCmp;
        return a.score.compareTo(b.score);
      });
    } else {
      filtered = _applyPerBookDiversity(filtered);
    }

    if (filtered.length > limit) {
      filtered = filtered.sublist(0, limit);
    }

    // 9. Offline Catholic synonym expansion chips
    final synonymChips = await _findSynonymSuggestions(parsed);

    // 10. Offline "Did you mean?" typo recovery when results are sparse
    String? didYouMean;
    if (filtered.length < 5 &&
        entityJumps.isEmpty &&
        bibleOneBox.isEmpty &&
        summaOneBox.isEmpty &&
        parsed.positiveTokens.isNotEmpty) {
      didYouMean = await _suggestSpellingCorrection(parsed);
    }

    return SearchResponse(
      query: parsed.rawQuery,
      bibleOneBox: bibleOneBox,
      summaOneBox: summaOneBox,
      entityJumps: entityJumps,
      results: filtered,
      didYouMean: didYouMean,
      synonymChips: synonymChips,
      countsByCorpus: countsByCorpus,
      countsByEra: countsByEra,
      isPureBibleRefQuery: false,
      isPureSummaRefQuery: false,
    );
  }

  static List<({QueryRow row, double score})> _deduplicateMultilingualRows(
    List<QueryRow> rows, {
    required String activeBibleTranslation,
    required String activePrayerLanguage,
  }) {
    final bestByGroup = <String, ({QueryRow row, double score})>{};

    for (final r in rows) {
      final groupKey = r.read<String>('group_key');
      final corpus = r.read<String>('corpus');
      final trans = r.read<String>('translation').toLowerCase();
      final score = r.read<double>('bm25_score');

      final existing = bestByGroup[groupKey];
      if (existing == null) {
        bestByGroup[groupKey] = (row: r, score: score);
        continue;
      }

      // Lower BM25 is better in SQLite FTS5 (negative values).
      final isPreferred =
          (corpus == 'bible' && trans == activeBibleTranslation) ||
          (corpus == 'prayer' && trans == activePrayerLanguage);
      final existingTrans = existing.row
          .read<String>('translation')
          .toLowerCase();
      final existingIsPreferred =
          (corpus == 'bible' && existingTrans == activeBibleTranslation) ||
          (corpus == 'prayer' && existingTrans == activePrayerLanguage);

      // Prefer active translation when scores are close (within 25% margin)
      if (isPreferred && !existingIsPreferred) {
        if (score <= existing.score * 0.75 ||
            (score - existing.score).abs() < 1.5) {
          bestByGroup[groupKey] = (row: r, score: score);
        }
      } else if (!existingIsPreferred && score < existing.score) {
        bestByGroup[groupKey] = (row: r, score: score);
      } else if (existingIsPreferred && score < existing.score - 2.5) {
        // Non-active translation matched dramatically better (e.g., Latin Vulgate query)
        bestByGroup[groupKey] = (row: r, score: score);
      }
    }

    return bestByGroup.values.toList();
  }

  /// Gently demotes repeated hits from the same `bookId` beyond the first 3
  /// occurrences so no single book (like Baltimore Catechism) floods top results.
  static List<SearchResultItem> _applyPerBookDiversity(
    List<SearchResultItem> items,
  ) {
    final sorted = List<SearchResultItem>.from(items)
      ..sort((a, b) => a.score.compareTo(b.score));

    final seenPerBook = <String, int>{};
    final reranked = <({SearchResultItem item, double adjusted})>[];
    for (final item in sorted) {
      final bucketKey = '${item.corpus.dbValue}:${item.bookId}';
      final count = seenPerBook[bucketKey] ?? 0;
      seenPerBook[bucketKey] = count + 1;

      // Remember BM25 is negative (more negative = stronger hit).
      // Applying a penalty makes the score less negative (pushed slightly down).
      final penalty = count < 3 ? 0.0 : (count - 2) * 1.4;
      reranked.add((item: item, adjusted: item.score + penalty));
    }
    reranked.sort((a, b) => a.adjusted.compareTo(b.adjusted));
    return reranked.map((e) => e.item).toList();
  }

  static SearchResultItem _rowToResultItem(
    QueryRow r, {
    required List<String> highlightTerms,
    required double bm25Score,
  }) {
    final corpus =
        SearchCorpus.fromDbValue(r.read<String>('corpus')) ??
        SearchCorpus.library;
    final era =
        SearchEra.fromDbValue(r.read<String>('era')) ?? SearchEra.modern;
    final body = r.read<String>('body');
    final summary = r.read<String>('summary');
    final keyExcerpt = r.read<String>('key_excerpt');
    final primaryTheme = r.readNullable<String>('primary_theme');
    final rawSec = r.readNullable<String>('secondary_themes') ?? '';
    final secondaryThemes = rawSec
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final snippetSource = body.isNotEmpty ? body : summary;
    final spans = SearchQueryParser.buildKwicSnippet(
      snippetSource,
      highlightTerms,
    );

    // Determine if match came primarily from summary/theme/synonyms rather than literal body
    String? matchHint;
    if (highlightTerms.isNotEmpty) {
      final lowerBody = body.toLowerCase();
      final anyLiteralInBody = highlightTerms.any(
        (t) => lowerBody.contains(t.toLowerCase()),
      );
      if (!anyLiteralInBody) {
        final lowerSummary = summary.toLowerCase();
        final inSummary = highlightTerms.any(
          (t) => lowerSummary.contains(t.toLowerCase()),
        );
        if (inSummary && summary.isNotEmpty) {
          matchHint = summary;
        } else if (primaryTheme != null && primaryTheme.isNotEmpty) {
          matchHint =
              'Theme: ${ThematicTaxonomyData.getThemeTitle(primaryTheme)}';
        } else {
          matchHint = 'Related theological concept';
        }
      }
    }

    return SearchResultItem(
      docId: r.read<int>('doc_id'),
      corpus: corpus,
      groupKey: r.read<String>('group_key'),
      lang: r.read<String>('lang'),
      translation: r.read<String>('translation'),
      era: era,
      eraYear: r.read<int>('era_year'),
      bookId: r.read<String>('book_id'),
      volumeKey: r.readNullable<String>('volume_key'),
      assetPath: r.readNullable<String>('asset_path'),
      sectionId: r.readNullable<String>('section_id'),
      chapter: r.readNullable<int>('chapter'),
      verse: r.readNullable<int>('verse'),
      questionNumber: r.readNullable<int>('question_number'),
      title: r.read<String>('title'),
      subtitle: r.read<String>('subtitle'),
      body: body,
      summary: summary,
      keyExcerpt: keyExcerpt,
      primaryTheme: primaryTheme,
      secondaryThemes: secondaryThemes,
      authorSaintId: r.readNullable<String>('author_saint_id'),
      snippetSpans: spans,
      score: bm25Score,
      matchHint: matchHint,
    );
  }

  static Future<List<SearchResultItem>> _searchPersonalNotes(
    ParsedSearchQuery parsed,
  ) async {
    if (personalNotesFetcherOverride != null) {
      return personalNotesFetcherOverride!(parsed);
    }

    try {
      final db = BibleDatabaseHelper.db;
      final results = <SearchResultItem>[];
      final tokens = parsed.positiveTokens;
      if (tokens.isEmpty) return results;

      bool matchesAll(String text) {
        final lower = text.toLowerCase();
        return tokens.every(lower.contains);
      }

      // 1. User Comments (Bible + Library)
      final comments = await db.getComments();
      for (final c in comments) {
        final haystack =
            '${c.documentId} ${c.nodeId} ${c.textPreview ?? ''} ${c.commentText}';
        if (!matchesAll(haystack)) continue;
        final isBible = catholicBookAbbrevs.contains(
          c.documentId.toUpperCase(),
        );
        final title = isBible
            ? '${c.documentId} ${c.nodeId}'
            : (LibraryCatalog.findBookById(c.documentId)?.title ??
                  c.documentId);
        results.add(
          SearchResultItem(
            docId: -100000 - c.id,
            corpus: SearchCorpus.notes,
            groupKey: 'note:${c.id}',
            lang: 'en',
            translation: 'note',
            era: SearchEra.modern,
            eraYear: 2026,
            bookId: c.documentId,
            sectionId: c.nodeId,
            title: title,
            subtitle: 'Personal Note',
            body: c.commentText,
            summary: c.textPreview ?? '',
            snippetSpans: SearchQueryParser.buildKwicSnippet(
              c.commentText,
              parsed.highlightTerms,
            ),
            score: -4.0,
          ),
        );
      }

      // 2. Bible Favorites
      final bibleFavs = await db.getFavorites();
      for (final f in bibleFavs) {
        final bookMeta = catholicBooksByNumber[f.bookNumber];
        final bookName = bookMeta?.bookName ?? f.bookName;
        final abbrev = bookMeta?.abbrev ?? '';
        final title = '$bookName ${f.chapter}:${f.startVerse}';
        final haystack = '$title ${f.textPreview}';
        if (!matchesAll(haystack)) continue;
        results.add(
          SearchResultItem(
            docId: -200000 - f.id,
            corpus: SearchCorpus.notes,
            groupKey: 'bible_fav:${f.id}',
            lang: 'en',
            translation: 'favorite',
            era: SearchEra.scripture,
            eraYear: 0,
            bookId: abbrev,
            chapter: f.chapter,
            verse: f.startVerse,
            title: title,
            subtitle: 'Saved Bible Favorite',
            body: f.textPreview,
            snippetSpans: SearchQueryParser.buildKwicSnippet(
              f.textPreview,
              parsed.highlightTerms,
            ),
            score: -3.5,
            isPersonalFavorite: true,
          ),
        );
      }

      // 3. Library Bookmarks (Favorites)
      final libFavs = await db.getLibraryBookmarks();
      for (final b in libFavs) {
        final bookTitle =
            LibraryCatalog.findBookById(b.documentId)?.title ?? b.documentId;
        final haystack = '$bookTitle ${b.nodeId} ${b.textPreview}';
        if (!matchesAll(haystack)) continue;
        results.add(
          SearchResultItem(
            docId: -300000 - b.id,
            corpus: SearchCorpus.notes,
            groupKey: 'lib_fav:${b.id}',
            lang: 'en',
            translation: 'favorite',
            era: SearchEra.modern,
            eraYear: 2026,
            bookId: b.documentId,
            sectionId: b.nodeId,
            chapter: b.sectionIndex,
            title: bookTitle,
            subtitle: 'Saved Library Favorite',
            body: b.textPreview,
            snippetSpans: SearchQueryParser.buildKwicSnippet(
              b.textPreview,
              parsed.highlightTerms,
            ),
            score: -3.5,
            isPersonalFavorite: true,
          ),
        );
      }

      return results;
    } catch (_) {
      return const [];
    }
  }

  static Future<List<SynonymChipSuggestion>> _findSynonymSuggestions(
    ParsedSearchQuery parsed,
  ) async {
    if (parsed.positiveTokens.isEmpty) return const [];
    try {
      final rings = await SearchDatabase.getSynonymRings();
      final lowerRaw = parsed.rawQuery.toLowerCase();
      final suggestions = <SynonymChipSuggestion>[];

      for (final ring in rings) {
        final matched = ring.terms.any((term) {
          if (term.contains(' ')) {
            return lowerRaw.contains(term);
          }
          return parsed.positiveTokens.contains(term) ||
              (term.length >= 5 &&
                  parsed.positiveTokens.any(
                    (tok) => tok.length >= 4 && term.startsWith(tok),
                  ));
        });
        if (!matched) continue;

        final otherTerms = ring.terms
            .where(
              (term) =>
                  !lowerRaw.contains(term) &&
                  !parsed.positiveTokens.contains(term),
            )
            .take(4)
            .toList();
        if (otherTerms.isNotEmpty) {
          suggestions.add(
            SynonymChipSuggestion(
              canonical: ring.canonical,
              label: ring.label,
              terms: otherTerms,
            ),
          );
        }
        if (suggestions.length >= 2) break;
      }
      return suggestions;
    } catch (_) {
      return const [];
    }
  }

  static Future<String?> _suggestSpellingCorrection(
    ParsedSearchQuery parsed,
  ) async {
    try {
      final vocab = await SearchDatabase.getVocabulary();
      if (vocab.isEmpty) return null;
      final vocabSet = {for (final v in vocab) v.term};

      var changed = false;
      final correctedTokens = <String>[];

      for (final token in parsed.positiveTokens) {
        final lower = token.toLowerCase();
        if (lower.length < 4 ||
            !RegExp(r'^[a-z]+$').hasMatch(lower) ||
            vocabSet.contains(lower)) {
          correctedTokens.add(token);
          continue;
        }

        final maxDist = lower.length <= 5 ? 1 : 2;
        String? bestTerm;
        int bestDist = maxDist + 1;
        int bestFreq = -1;

        for (final entry in vocab) {
          final cand = entry.term;
          if ((cand.length - lower.length).abs() > maxDist) continue;
          // Fast first-letter or second-letter pruning for speed
          if (cand.codeUnitAt(0) != lower.codeUnitAt(0) &&
              (cand.length < 2 ||
                  lower.length < 2 ||
                  cand.codeUnitAt(1) != lower.codeUnitAt(0))) {
            continue;
          }
          final dist = SearchQueryParser.damerauLevenshtein(lower, cand);
          if (dist < bestDist || (dist == bestDist && entry.freq > bestFreq)) {
            bestDist = dist;
            bestFreq = entry.freq;
            bestTerm = cand;
          }
        }

        if (bestTerm != null && bestDist <= maxDist) {
          correctedTokens.add(bestTerm);
          changed = true;
        } else {
          correctedTokens.add(token);
        }
      }

      if (!changed) return null;
      final candidate = correctedTokens.join(' ');
      if (candidate.toLowerCase() == parsed.rawQuery.toLowerCase()) {
        return null;
      }
      // Verify the corrected query isn't identical in length=0
      return math.min(candidate.length, 1) > 0 ? candidate : null;
    } catch (_) {
      return null;
    }
  }
}
