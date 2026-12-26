import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../catalog/library_catalog.dart';
import '../thematic_models.dart';
import 'search_connection_stub.dart'
    if (dart.library.io) 'search_connection_native.dart'
    if (dart.library.js_interop) 'search_connection_web.dart';
import 'search_models.dart';

/// Lightweight Drift wrapper around the prebuilt read-only FTS5 SQLite database
/// (`assets/search_index.db.gz`). Uses raw SQL (`customSelect`) so FTS5 virtual
/// tables, BM25 ranking, citations, synonyms, vocab, and thematic passages work
/// identically across Android, iOS, Desktop, Tests, and Web (WASM) without extra
/// code generation.
class _SearchDriftDb extends GeneratedDatabase {
  _SearchDriftDb(super.e);

  @override
  int get schemaVersion => 1;

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
}

/// Singleton accessor for the prebuilt offline Search & Thematic FTS5 database.
class SearchDatabase {
  static const String assetPath = 'assets/search_index.db.gz';

  static _SearchDriftDb? _db;
  static Future<_SearchDriftDb>? _opening;
  static Zone? _openingZone;
  static QueryExecutor? _testExecutorOverride;

  static List<SynonymChipSuggestion>? _cachedSynonyms;
  static List<({String term, int freq})>? _cachedVocab;

  @visibleForTesting
  static void setTestExecutor(QueryExecutor? executor) {
    _testExecutorOverride = executor;
  }

  /// Closes any open connection and clears in-memory caches.
  static Future<void> reset() async {
    _opening = null;
    _openingZone = null;
    _cachedSynonyms = null;
    _cachedVocab = null;
    final db = _db;
    _db = null;
    if (db != null) {
      await db.close();
    }
  }

  static Future<_SearchDriftDb> _getDb() async {
    if (_db != null) return _db!;
    if (_opening != null && _openingZone == Zone.current) return _opening!;

    final future = () async {
      final executor =
          _testExecutorOverride ??
          await openSearchDatabaseConnection(assetPath);
      final db = _SearchDriftDb(executor);
      _db = db;
      return db;
    }();
    _opening = future;
    _openingZone = Zone.current;

    try {
      return await future;
    } finally {
      if (identical(_opening, future)) {
        _opening = null;
        _openingZone = null;
      }
    }
  }

  /// Reads metadata key/values from `meta`.
  static Future<Map<String, String>> getMeta() async {
    final db = await _getDb();
    final rows = await db.customSelect('SELECT key, value FROM meta').get();
    return {
      for (final r in rows) r.read<String>('key'): r.read<String>('value'),
    };
  }

  /// Executes a raw weighted BM25 FTS5 query across `docs_fts` joined to `docs`.
  static Future<List<QueryRow>> queryFts({
    required String ftsMatchQuery,
    List<String>? corpora,
    String? era,
    String? bookId,
    String? authorFilter,
    SearchSortMode sortMode = SearchSortMode.relevance,
    int limit = 250,
  }) async {
    final db = await _getDb();
    final whereParts = <String>['docs_fts MATCH ?'];
    final vars = <Variable>[Variable.withString(ftsMatchQuery)];

    if (corpora != null && corpora.isNotEmpty) {
      final placeholders = List.filled(corpora.length, '?').join(', ');
      whereParts.add('d.corpus IN ($placeholders)');
      for (final c in corpora) {
        vars.add(Variable.withString(c));
      }
    }
    if (era != null && era.isNotEmpty) {
      whereParts.add('d.era = ?');
      vars.add(Variable.withString(era));
    }
    if (bookId != null && bookId.isNotEmpty) {
      whereParts.add('d.book_id = ?');
      vars.add(Variable.withString(bookId));
    }
    if (authorFilter != null && authorFilter.isNotEmpty) {
      whereParts.add('(LOWER(d.subtitle) LIKE ? OR LOWER(d.title) LIKE ?)');
      final pattern = '%${authorFilter.toLowerCase()}%';
      vars.add(Variable.withString(pattern));
      vars.add(Variable.withString(pattern));
    }

    // FTS5 column weights: title=10, body=5, summary=3, themes=2.5, synonyms=1.5, citations=8
    final orderClause = sortMode == SearchSortMode.chronological
        ? 'd.era_year ASC, bm25_score ASC'
        : 'bm25_score ASC';

    final sql =
        '''
      SELECT
        d.doc_id, d.corpus, d.group_key, d.lang, d.translation,
        d.era, d.era_year, d.book_id, d.volume_key, d.asset_path,
        d.section_id, d.chapter, d.verse, d.question_number,
        d.title, d.subtitle, d.body, d.summary, d.key_excerpt,
        d.primary_theme, d.secondary_themes, d.author_saint_id,
        bm25(docs_fts, 10.0, 5.0, 3.0, 2.5, 1.5, 8.0) AS bm25_score
      FROM docs_fts
      JOIN docs d ON d.doc_id = docs_fts.rowid
      WHERE ${whereParts.join(' AND ')}
      ORDER BY $orderClause
      LIMIT ?
    ''';
    vars.add(Variable.withInt(limit));

    return db.customSelect(sql, variables: vars).get();
  }

  /// Looks up Bible verses directly for OneBox multi-passage queries.
  static Future<List<QueryRow>> getBibleVerses({
    required String bookAbbrev,
    required int chapter,
    int? startVerse,
    int? endVerse,
    String? preferredTranslation,
  }) async {
    final db = await _getDb();
    final trans = (preferredTranslation ?? 'cpdv').toLowerCase();

    final whereParts = <String>[
      "corpus = 'bible'",
      'book_id = ?',
      'chapter = ?',
      'translation = ?',
    ];
    final vars = <Variable>[
      Variable.withString(bookAbbrev.toUpperCase()),
      Variable.withInt(chapter),
      Variable.withString(trans),
    ];

    if (startVerse != null) {
      final hi = endVerse ?? startVerse;
      whereParts.add('verse >= ? AND verse <= ?');
      vars.add(Variable.withInt(startVerse));
      vars.add(Variable.withInt(hi));
    }

    var rows = await db.customSelect('''
          SELECT verse, body, translation
          FROM docs
          WHERE ${whereParts.join(' AND ')}
          ORDER BY verse ASC
          LIMIT 40
          ''', variables: vars).get();

    // Fallback to CPDV if preferred translation doesn't include this book (e.g. LXX on NT)
    if (rows.isEmpty && trans != 'cpdv') {
      vars[2] = Variable.withString('cpdv');
      rows = await db.customSelect('''
            SELECT verse, body, translation
            FROM docs
            WHERE ${whereParts.join(' AND ')}
            ORDER BY verse ASC
            LIMIT 40
            ''', variables: vars).get();
    }
    return rows;
  }

  /// Resolves a [SummaReference] (`ST I, q. 2, a. 3` or `ST I, q. 2`) directly
  /// from the prebuilt FTS5 index, returning the exact article heading index
  /// and `I answer that` (`Respondeo`) preview.
  static Future<SummaOneBoxResult?> getSummaOneBox(SummaReference ref) async {
    final db = await _getDb();
    final rows = await db
        .customSelect(
          '''
          SELECT verse, question_number, title, body
          FROM docs
          WHERE corpus = 'library'
            AND book_id = 'summa_theologiae'
            AND volume_key = ?
            AND section_id = ?
          ORDER BY verse ASC
          ''',
          variables: [
            Variable.withString(ref.volumeKey),
            Variable.withString(ref.sectionId),
          ],
        )
        .get();

    if (rows.isEmpty) return null;

    // Extract clean Question title from `Summa Theologiae — Prima Pars (I) — Question 2 — The Existence of God`
    final rawTitle = rows.first.read<String>('title');
    final qIdx = rawTitle.indexOf('Question ');
    final questionTitle = qIdx >= 0 ? rawTitle.substring(qIdx) : rawTitle;

    if (ref.articleNumber == null) {
      String preview = '';
      for (final r in rows) {
        final b = r.read<String>('body').trim();
        if (b.isNotEmpty && !b.startsWith('Article ')) {
          preview = b;
          break;
        }
      }
      if (preview.isEmpty) {
        preview = rows.first.read<String>('body').trim();
      }
      return SummaOneBoxResult(
        reference: ref,
        questionTitle: questionTitle,
        previewText: _truncatePreview(preview),
        itemIndex: 0,
      );
    }

    int? headingRowIdx;
    int targetItemIndex = 0;
    String? articleTitle;
    for (int i = 0; i < rows.length; i++) {
      final qNum = rows[i].readNullable<int>('question_number');
      if (qNum == ref.articleNumber) {
        headingRowIdx = i;
        targetItemIndex = rows[i].read<int>('verse');
        articleTitle = rows[i].read<String>('body').trim();
        break;
      }
    }
    if (headingRowIdx == null) return null;

    // Prefer the `I answer...` (Respondeo) paragraphs inside this article,
    // concatenating consecutive Respondeo paragraphs until hitting a Reply,
    // Objection, next Article heading, or sufficient preview length.
    final respondeoParts = <String>[];
    var respondeoChars = 0;
    var inRespondeo = false;
    String onTheContrary = '';
    String fallback = '';
    for (int i = headingRowIdx + 1; i < rows.length; i++) {
      final nextQNum = rows[i].readNullable<int>('question_number');
      if (nextQNum != null) break; // reached next Article heading
      final body = rows[i].read<String>('body').trim();
      if (body.isEmpty) continue;
      if (fallback.isEmpty) fallback = body;
      if (inRespondeo) {
        if (body.startsWith('Reply') ||
            body.startsWith('Replies') ||
            body.startsWith('Objection')) {
          break;
        }
        respondeoParts.add(body);
        respondeoChars += body.length + 1;
        if (respondeoChars >= 300) break;
        continue;
      }
      if (body.startsWith('I answer')) {
        inRespondeo = true;
        respondeoParts.add(body);
        respondeoChars = body.length;
        if (respondeoChars >= 300) break;
      } else if (onTheContrary.isEmpty && body.startsWith('On the contrary')) {
        onTheContrary = body;
      }
    }

    final preview = respondeoParts.isNotEmpty
        ? respondeoParts.join(' ')
        : (onTheContrary.isNotEmpty ? onTheContrary : fallback);

    return SummaOneBoxResult(
      reference: ref,
      questionTitle: questionTitle,
      articleTitle: articleTitle,
      previewText: _truncatePreview(preview),
      itemIndex: targetItemIndex,
    );
  }

  static String _truncatePreview(String text, {int maxChars = 280}) {
    final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.length <= maxChars) return clean;
    final cut = clean.lastIndexOf(' ', maxChars);
    return '${clean.substring(0, cut > 80 ? cut : maxChars).trimRight()}…';
  }

  /// Finds Library passages citing a given Bible reference ("Cited in Library").
  static Future<({List<QueryRow> rows, int totalCount})> getLibraryCitations({
    required String bookAbbrev,
    required int chapter,
    int? verse,
    int limit = 15,
  }) async {
    final db = await _getDb();
    final abbrev = bookAbbrev.toUpperCase();

    String whereClause;
    List<Variable> countVars;
    if (verse != null) {
      // Match exact verse citations first, then chapter-level citations
      whereClause =
          'bc.book_abbrev = ? AND bc.chapter = ? AND (bc.verse = ? OR bc.verse IS NULL)';
      countVars = [
        Variable.withString(abbrev),
        Variable.withInt(chapter),
        Variable.withInt(verse),
      ];
    } else {
      whereClause = 'bc.book_abbrev = ? AND bc.chapter = ?';
      countVars = [Variable.withString(abbrev), Variable.withInt(chapter)];
    }

    final countRow = await db
        .customSelect(
          'SELECT COUNT(DISTINCT bc.doc_id) AS cnt FROM bible_citations bc WHERE $whereClause',
          variables: countVars,
        )
        .getSingle();
    final total = countRow.read<int>('cnt');
    if (total == 0) {
      return (rows: const <QueryRow>[], totalCount: 0);
    }

    final vars = <Variable>[...countVars];
    final exactOrder = verse != null
        ? 'CASE WHEN bc.verse = ? THEN 0 ELSE 1 END ASC, d.era_year ASC'
        : 'd.era_year ASC';
    if (verse != null) {
      vars.add(Variable.withInt(verse));
    }
    vars.add(Variable.withInt(limit));

    final rows = await db.customSelect('''
          SELECT DISTINCT
            d.doc_id, d.corpus, d.group_key, d.lang, d.translation,
            d.era, d.era_year, d.book_id, d.volume_key, d.asset_path,
            d.section_id, d.chapter, d.verse, d.question_number,
            d.title, d.subtitle, d.body, d.summary, d.key_excerpt,
            d.primary_theme, d.secondary_themes, d.author_saint_id
          FROM bible_citations bc
          JOIN docs d ON d.doc_id = bc.doc_id
          WHERE $whereClause
          ORDER BY $exactOrder
          LIMIT ?
          ''', variables: vars).get();

    return (rows: rows, totalCount: total);
  }

  /// Loads curated offline Catholic synonym rings (cached in memory).
  static Future<List<SynonymChipSuggestion>> getSynonymRings() async {
    if (_cachedSynonyms != null) return _cachedSynonyms!;
    final db = await _getDb();
    final rows = await db
        .customSelect(
          'SELECT canonical, label, terms FROM synonym_rings ORDER BY ring_id ASC',
        )
        .get();
    _cachedSynonyms = rows
        .map(
          (r) => SynonymChipSuggestion(
            canonical: r.read<String>('canonical'),
            label: r.read<String>('label'),
            terms: r
                .read<String>('terms')
                .split('|')
                .where((t) => t.isNotEmpty)
                .toList(),
          ),
        )
        .toList();
    return _cachedSynonyms!;
  }

  /// Loads domain vocabulary terms & document frequencies for offline spellcheck.
  static Future<List<({String term, int freq})>> getVocabulary() async {
    if (_cachedVocab != null) return _cachedVocab!;
    final db = await _getDb();
    final rows = await db
        .customSelect('SELECT term, doc_freq FROM vocab ORDER BY doc_freq DESC')
        .get();
    _cachedVocab = rows
        .map(
          (r) => (term: r.read<String>('term'), freq: r.read<int>('doc_freq')),
        )
        .toList();
    return _cachedVocab!;
  }

  // ---------------------------------------------------------------------------
  // Thematic Passages queries (replaces assets/catechism/thematic_index.json)
  // ---------------------------------------------------------------------------

  static ThematicPassage _rowToThematicPassage(QueryRow r) {
    final bookId = r.read<String>('book_id');
    final rawSec = r.read<String>('secondary_themes');
    List<String> secondary = const [];
    if (rawSec.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawSec);
        if (decoded is List) {
          secondary = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
    }
    final saintId =
        r.readNullable<String>('author_saint_id') ??
        LibraryCatalog.resolveAuthorSaintId(bookId);
    final fullText =
        r.readNullable<String>('doc_body') ??
        r.readNullable<String>('fallback_full_text') ??
        '';

    return ThematicPassage(
      bookId: bookId,
      bookTitle: r.read<String>('book_title'),
      author: r.read<String>('author'),
      sectionId: r.read<String>('section_id'),
      sectionTitle: r.read<String>('section_title'),
      itemIndex: r.read<int>('item_index'),
      questionNumber: r.readNullable<int>('question_number'),
      primaryTheme: r.read<String>('primary_theme'),
      secondaryThemes: secondary,
      keyExcerpt: r.read<String>('key_excerpt'),
      oneSentenceSummary: r.read<String>('one_sentence_summary'),
      fullText: fullText,
      authorSaintId: saintId,
    );
  }

  static const String _thematicSelectColumns = '''
            tp.book_id, tp.book_title, tp.author, tp.section_id,
            tp.section_title, tp.item_index, tp.question_number,
            tp.primary_theme, tp.secondary_themes, tp.key_excerpt,
            tp.one_sentence_summary, tp.fallback_full_text,
            tp.author_saint_id,
            CASE
              WHEN tp.key_excerpt = '' THEN COALESCE(d.body, tp.fallback_full_text, '')
              ELSE ''
            END AS doc_body
  ''';

  /// Loads all thematic passages (used by `ThematicHelper.loadAllPassages`).
  ///
  /// Only fetches `docs.body` when `key_excerpt` is empty, avoiding ~29 MB of
  /// unused full-document string allocations on the main isolate.
  static Future<List<ThematicPassage>> loadAllThematicPassages() async {
    final db = await _getDb();
    final rows = await db.customSelect('''
          SELECT $_thematicSelectColumns
          FROM thematic_passages tp
          LEFT JOIN docs d ON d.doc_id = tp.doc_id AND tp.key_excerpt = ''
          ORDER BY tp.id ASC
        ''').get();
    return rows.map(_rowToThematicPassage).toList();
  }

  /// Fetches a single thematic passage at 0-based [offset] in `ORDER BY tp.id ASC`
  /// without loading all 19k passages into memory.
  static Future<ThematicPassage?> getThematicPassageAtOffset(int offset) async {
    if (offset < 0) return null;
    final db = await _getDb();
    final rows = await db
        .customSelect(
          '''
          SELECT $_thematicSelectColumns
          FROM thematic_passages tp
          LEFT JOIN docs d ON d.doc_id = tp.doc_id AND tp.key_excerpt = ''
          ORDER BY tp.id ASC
          LIMIT 1 OFFSET ?
          ''',
          variables: [Variable.withInt(offset)],
        )
        .get();
    if (rows.isEmpty) return null;
    return _rowToThematicPassage(rows.first);
  }

  /// Fast indexed theme counts (`GROUP BY theme_id`) without scanning all 19k rows.
  static Future<Map<String, int>> getThematicCounts() async {
    final db = await _getDb();
    final rows = await db
        .customSelect(
          'SELECT theme_id, COUNT(*) AS cnt FROM thematic_passage_themes GROUP BY theme_id',
        )
        .get();
    return {
      for (final r in rows) r.read<String>('theme_id'): r.read<int>('cnt'),
    };
  }

  /// Fast indexed theme query without loading all 19k passages into memory.
  static Future<List<ThematicPassage>> getThematicPassagesForTheme(
    String themeId,
  ) async {
    final db = await _getDb();
    final rows = await db
        .customSelect(
          '''
          SELECT $_thematicSelectColumns
          FROM thematic_passage_themes tpt
          JOIN thematic_passages tp ON tp.id = tpt.passage_id
          LEFT JOIN docs d ON d.doc_id = tp.doc_id AND tp.key_excerpt = ''
          WHERE tpt.theme_id = ?
          ORDER BY tp.id ASC
          ''',
          variables: [Variable.withString(themeId)],
        )
        .get();
    return rows.map(_rowToThematicPassage).toList();
  }

  /// Fast total count of curated thematic passages without scanning full text.
  static Future<int> getTotalThematicPassageCount() async {
    final db = await _getDb();
    final row = await db
        .customSelect('SELECT COUNT(*) AS cnt FROM thematic_passages')
        .getSingle();
    return row.read<int>('cnt');
  }

  /// Fast indexed query across multiple [themeIds] (e.g., an entire Pillar).
  ///
  /// Deduplicates integer `passage_id` values in a subquery so SQLite avoids
  /// building temporary B-trees over text columns.
  static Future<List<ThematicPassage>> getThematicPassagesForThemes(
    List<String> themeIds,
  ) async {
    if (themeIds.isEmpty) return const [];
    final db = await _getDb();
    final placeholders = List.filled(themeIds.length, '?').join(', ');
    final rows = await db
        .customSelect(
          '''
          SELECT $_thematicSelectColumns
          FROM thematic_passages tp
          LEFT JOIN docs d ON d.doc_id = tp.doc_id AND tp.key_excerpt = ''
          WHERE tp.id IN (
            SELECT DISTINCT passage_id
            FROM thematic_passage_themes
            WHERE theme_id IN ($placeholders)
          )
          ORDER BY tp.id ASC
          ''',
          variables: [for (final id in themeIds) Variable.withString(id)],
        )
        .get();
    return rows.map(_rowToThematicPassage).toList();
  }

  /// Fast query for passages belonging to any `book_id` in [bookIds]
  /// (used for single-book feeds and the "On Your Desk" stream).
  static Future<List<ThematicPassage>> getThematicPassagesForBooks(
    List<String> bookIds,
  ) async {
    if (bookIds.isEmpty) return const [];
    final db = await _getDb();
    final placeholders = List.filled(bookIds.length, '?').join(', ');
    final rows = await db
        .customSelect(
          '''
          SELECT $_thematicSelectColumns
          FROM thematic_passages tp
          LEFT JOIN docs d ON d.doc_id = tp.doc_id AND tp.key_excerpt = ''
          WHERE tp.book_id IN ($placeholders)
          ORDER BY tp.id ASC
          ''',
          variables: [for (final id in bookIds) Variable.withString(id)],
        )
        .get();
    return rows.map(_rowToThematicPassage).toList();
  }

  /// Fast count of thematic passages belonging to any `book_id` in [bookIds].
  static Future<int> getThematicPassageCountForBooks(
    List<String> bookIds,
  ) async {
    if (bookIds.isEmpty) return 0;
    final db = await _getDb();
    final placeholders = List.filled(bookIds.length, '?').join(', ');
    final row = await db
        .customSelect(
          'SELECT COUNT(*) AS cnt FROM thematic_passages WHERE book_id IN ($placeholders)',
          variables: [for (final id in bookIds) Variable.withString(id)],
        )
        .getSingle();
    return row.read<int>('cnt');
  }
}
