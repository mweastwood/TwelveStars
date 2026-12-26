import 'dart:math';

import 'package:drift/drift.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/reader/reader_node_id.dart';
import 'package:twelve_stars/logic/thematic_database.dart';

class ThematicBookmarkHelper {
  const ThematicBookmarkHelper._();

  /// Selects the deterministic daily featured passage for [date].
  static ThematicPassage selectDailyFeaturedPassage(
    List<ThematicPassage> passages,
    DateTime date,
  ) {
    if (passages.isEmpty) {
      throw ArgumentError.value(passages, 'passages', 'Must not be empty');
    }
    final seed = date.year * 10000 + date.month * 100 + date.day;
    final random = ThematicHelper.mockRandom ?? Random(seed);
    return passages[random.nextInt(passages.length)];
  }

  /// Returns all candidate `(docId, nodeId)` bookmark key pairs (covering both
  /// raw passage `bookId` and canonical catalog `book.id`, as well as legacy
  /// and canonical `ReaderNodeId` formats) for [passage].
  static List<({String docId, String nodeId})> bookmarkKeysForPassage(
    ThematicPassage passage, {
    List<LibraryBookItem>? catalog,
  }) {
    final target = LibraryCatalog.resolveTarget(
      bookId: passage.bookId,
      catalog: catalog,
    );
    final legacyNodeId = '${passage.sectionId}_${passage.itemIndex}';
    final canonicalNodeId = ReaderNodeId.libraryItem(
      sectionId: passage.sectionId,
      itemIndex: passage.itemIndex,
      volumeKey: target?.volumeKey,
    );
    final docIds = <String>{passage.bookId, if (target != null) target.book.id};
    final nodeIds = <String>{legacyNodeId, canonicalNodeId};
    return [
      for (final docId in docIds)
        for (final nodeId in nodeIds) (docId: docId, nodeId: nodeId),
    ];
  }

  /// Returns `true` if any bookmark in [bookmarks] matches [passage].
  static bool isPassageBookmarked(
    ThematicPassage passage,
    Iterable<LibraryBookmark> bookmarks, {
    List<LibraryBookItem>? catalog,
  }) {
    final keys = bookmarkKeysForPassage(passage, catalog: catalog);
    return bookmarks.any(
      (b) => keys.any((k) => k.docId == b.documentId && k.nodeId == b.nodeId),
    );
  }

  /// Resolves the 0-based section index for [passage] from cached or loaded
  /// book JSON at [assetPath], defaulting to `0` on timeout or lookup miss.
  static Future<int> resolveSectionIndex(
    ThematicPassage passage,
    String? assetPath,
  ) async {
    if (assetPath == null || assetPath.isEmpty) return 0;
    try {
      final cachedBook =
          LibraryHelper.getCachedBookData(assetPath) ??
          await LibraryHelper.loadBookData(
            assetPath,
          ).timeout(const Duration(milliseconds: 1000));
      final idx = cachedBook.sections.indexWhere(
        (s) => s.id == passage.sectionId,
      );
      if (idx >= 0) return idx;
    } catch (_) {}
    return 0;
  }

  /// Toggles the bookmark state for [passage] in [BibleDatabaseHelper.db].
  ///
  /// Checks the latest bookmarks in [BibleDatabaseHelper.db] (merging with
  /// [currentBookmarks]) so concurrent toggles cannot insert duplicate rows.
  static Future<
    ({bool isNowBookmarked, List<LibraryBookmark> updatedBookmarks})
  >
  togglePassageBookmark({
    required ThematicPassage passage,
    required List<LibraryBookmark> currentBookmarks,
    List<LibraryBookItem>? catalog,
  }) async {
    final target = LibraryCatalog.resolveTarget(
      bookId: passage.bookId,
      catalog: catalog,
    );
    final keys = bookmarkKeysForPassage(passage, catalog: catalog);
    final liveBookmarks = await BibleDatabaseHelper.db.getLibraryBookmarks();
    final combinedById = <int, LibraryBookmark>{
      for (final b in currentBookmarks) b.id: b,
      for (final b in liveBookmarks) b.id: b,
    };
    final matching = combinedById.values
        .where(
          (b) =>
              keys.any((k) => k.docId == b.documentId && k.nodeId == b.nodeId),
        )
        .toList();

    if (matching.isNotEmpty) {
      for (final existing in matching) {
        await BibleDatabaseHelper.db.deleteLibraryBookmark(existing.id);
      }
      final updated = await BibleDatabaseHelper.db.getLibraryBookmarks();
      return (isNowBookmarked: false, updatedBookmarks: updated);
    } else {
      final resolvedSectionIndex = await resolveSectionIndex(
        passage,
        target?.assetPath,
      );
      final effectiveDocumentId = target?.book.id ?? passage.bookId;
      final canonicalNodeId = ReaderNodeId.libraryItem(
        sectionId: passage.sectionId,
        itemIndex: passage.itemIndex,
        volumeKey: target?.volumeKey,
      );
      // Re-check after async section lookup so racing taps never double-insert.
      final freshBookmarks = await BibleDatabaseHelper.db.getLibraryBookmarks();
      final alreadySaved = freshBookmarks.any(
        (b) => keys.any((k) => k.docId == b.documentId && k.nodeId == b.nodeId),
      );
      if (alreadySaved) {
        return (isNowBookmarked: true, updatedBookmarks: freshBookmarks);
      }
      final citation = passage.sectionTitle.isNotEmpty
          ? '${passage.bookTitle} — ${passage.sectionTitle}'
          : passage.bookTitle;
      final excerpt = passage.keyExcerpt.isNotEmpty
          ? passage.keyExcerpt
          : passage.oneSentenceSummary;
      await BibleDatabaseHelper.db.saveLibraryBookmark(
        LibraryBookmarksCompanion.insert(
          documentId: effectiveDocumentId,
          sectionIndex: resolvedSectionIndex,
          nodeId: canonicalNodeId,
          textPreview: '$citation\n$excerpt',
          createdAt: DateTime.now(),
        ),
      );
      final updated = await BibleDatabaseHelper.db.getLibraryBookmarks();
      return (isNowBookmarked: true, updatedBookmarks: updated);
    }
  }

  /// Resolves the reader launch target for [passage], optionally building a
  /// fallback book item when [fallbackIfMissing] is `true`.
  static ({
    LibraryBookItem bookItem,
    BaltimoreVolume? initialVolume,
    String initialSectionId,
    int? initialQuestionNumber,
  })?
  resolveReaderLaunchTarget(
    ThematicPassage passage, {
    List<LibraryBookItem>? catalog,
    bool fallbackIfMissing = false,
  }) {
    var target = LibraryCatalog.resolveTarget(
      bookId: passage.bookId,
      catalog: catalog,
    );
    if (target == null && fallbackIfMissing) {
      target = LibraryCatalog.buildFallbackTarget(
        bookId: passage.bookId,
        bookTitle: passage.bookTitle,
        author: passage.author,
        authorSaintId: passage.authorSaintId,
      );
    }
    if (target == null) return null;

    return (
      bookItem: target.book,
      initialVolume: target.volume,
      initialSectionId: passage.sectionId,
      initialQuestionNumber: passage.questionNumber,
    );
  }

  /// Returns all [UserComment] entries matching [passage] across legacy and
  /// canonical `(docId, nodeId)` keys.
  static List<UserComment> commentsForPassage(
    ThematicPassage passage,
    Iterable<UserComment> comments, {
    List<LibraryBookItem>? catalog,
  }) {
    final keys = bookmarkKeysForPassage(passage, catalog: catalog);
    return comments
        .where(
          (c) =>
              keys.any((k) => k.docId == c.documentId && k.nodeId == c.nodeId),
        )
        .toList();
  }

  /// Saves a new [UserComment] for [passage] using canonical Library reader
  /// keys so the note appears seamlessly in `LibraryReaderScreen` and
  /// `BibleNotesScreen`.
  static Future<List<UserComment>> savePassageComment({
    required ThematicPassage passage,
    required String commentText,
    List<LibraryBookItem>? catalog,
  }) async {
    final trimmed = commentText.trim();
    if (trimmed.isEmpty) {
      return BibleDatabaseHelper.db.getLibraryComments();
    }
    final target = LibraryCatalog.resolveTarget(
      bookId: passage.bookId,
      catalog: catalog,
    );
    final resolvedSectionIndex = await resolveSectionIndex(
      passage,
      target?.assetPath,
    );
    final effectiveDocumentId = target?.book.id ?? passage.bookId;
    final canonicalNodeId = ReaderNodeId.libraryItem(
      sectionId: passage.sectionId,
      itemIndex: passage.itemIndex,
      volumeKey: target?.volumeKey,
    );
    final citation = passage.sectionTitle.isNotEmpty
        ? '${passage.bookTitle} — ${passage.sectionTitle}'
        : passage.bookTitle;
    final excerpt = passage.keyExcerpt.isNotEmpty
        ? passage.keyExcerpt
        : passage.oneSentenceSummary;
    await BibleDatabaseHelper.db.saveComment(
      UserCommentsCompanion.insert(
        documentId: effectiveDocumentId,
        sectionIndex: resolvedSectionIndex,
        nodeId: canonicalNodeId,
        commentText: trimmed,
        textPreview: Value('$citation\n$excerpt'),
        createdAt: DateTime.now(),
      ),
    );
    return BibleDatabaseHelper.db.getLibraryComments();
  }

  /// Strips verbose translator/editor parentheticals (e.g.
  /// `(Trans. E. Allison Peers)`) for clean compact attribution while falling
  /// back to the raw string if stripping would leave it empty.
  static String formatDisplayAuthor(String rawAuthor) {
    final cleaned = rawAuthor
        .replaceAll(
          RegExp(
            r'\s*\((?:trans\.|translated|ed\.)(?:[^()]*|\([^()]*\))*\)',
            caseSensitive: false,
          ),
          '',
        )
        .trim();
    return cleaned.isNotEmpty ? cleaned : rawAuthor.trim();
  }

  /// Formats [passage] as a clean quote + citation ready for sharing/copying.
  static String formatShareText(ThematicPassage passage) {
    final quote = passage.keyExcerpt.isNotEmpty
        ? passage.keyExcerpt.trim()
        : passage.fullText.trim();
    final author = formatDisplayAuthor(passage.author);
    final loc = passage.sectionTitle.isNotEmpty
        ? '${passage.bookTitle} (${passage.sectionTitle})'
        : passage.bookTitle;
    return '"$quote"\n— $author, $loc';
  }
}
