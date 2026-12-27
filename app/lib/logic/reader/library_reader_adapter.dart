import 'dart:math';
import 'package:drift/drift.dart' show Value;
import '../bible_database.dart';
import '../library_database.dart';
import 'reader_adapter.dart';
import 'reader_models.dart';
import 'reader_node_id.dart';

class LibraryReaderAdapter implements ReaderAdapter {
  final LibraryBookItem bookItem;
  final String assetPath;
  final String? volumeKey;
  final BibleDatabase dbHelper;

  LibraryReaderAdapter({
    required this.bookItem,
    required this.assetPath,
    this.volumeKey,
    BibleDatabase? dbHelper,
  }) : dbHelper = dbHelper ?? BibleDatabaseHelper.db;

  /// Resolves the initial volume key and asset path for [bookItem].
  static ({String? volumeKey, String? assetPath}) resolveInitialSource(
    LibraryBookItem bookItem, {
    String? initialVolumeKey,
    String? initialAssetPath,
  }) {
    String? nonEmpty(String? path) =>
        (path != null && path.isNotEmpty) ? path : null;

    if (bookItem.isSeries) {
      if (initialVolumeKey != null) {
        final selectedVol = bookItem.volumes!.firstWhere(
          (v) => v.volumeKey == initialVolumeKey,
          orElse: () => bookItem.volumes!.first,
        );
        return (
          volumeKey: selectedVol.volumeKey,
          assetPath: nonEmpty(selectedVol.assetPath),
        );
      } else if (initialAssetPath != null && initialAssetPath.isNotEmpty) {
        final selectedVol = bookItem.volumes!.firstWhere(
          (v) => v.assetPath == initialAssetPath,
          orElse: () => bookItem.volumes!.first,
        );
        return (
          volumeKey: selectedVol.volumeKey,
          assetPath: nonEmpty(selectedVol.assetPath),
        );
      } else {
        final firstVol = bookItem.volumes!.first;
        return (
          volumeKey: firstVol.volumeKey,
          assetPath: nonEmpty(firstVol.assetPath),
        );
      }
    }
    return (
      volumeKey: null,
      assetPath:
          nonEmpty(initialAssetPath) ?? nonEmpty(bookItem.defaultAssetPath),
    );
  }

  /// Resolves the target 0-based section index within [data] from explicit
  /// navigation parameters or a persisted [savedPos].
  static int resolveInitialSectionIndex(
    ParsedBookData data, {
    required LibraryBookItem bookItem,
    String? currentVolumeKey,
    String? initialSectionId,
    int? initialSectionIndex,
    int? initialQuestionNumber,
    BookReadingPosition? savedPos,
    int fallbackIndex = 0,
  }) {
    int resolvedIndex = fallbackIndex;
    bool sectionHasQuestion(BookSection section, int questionNumber) {
      return section.content.any(
        (item) => item.type == 'qa' && item.questionNumber == questionNumber,
      );
    }

    int? findQuestionSectionIndex(int questionNumber) {
      final qSecIdx = data.sections.indexWhere(
        (s) => sectionHasQuestion(s, questionNumber),
      );
      return qSecIdx >= 0 ? qSecIdx : null;
    }

    if (initialSectionId != null && initialSectionId.isNotEmpty) {
      final idx = data.sections.indexWhere((s) => s.id == initialSectionId);
      if (idx >= 0) {
        if (initialQuestionNumber != null &&
            !sectionHasQuestion(data.sections[idx], initialQuestionNumber)) {
          final qSecIdx = findQuestionSectionIndex(initialQuestionNumber);
          if (qSecIdx != null) return qSecIdx;
        }
        return idx;
      }
    }
    if (initialQuestionNumber != null) {
      final qSecIdx = findQuestionSectionIndex(initialQuestionNumber);
      if (qSecIdx != null) return qSecIdx;
    }
    if (initialSectionIndex != null) {
      return initialSectionIndex.clamp(0, max(0, data.sections.length - 1));
    } else if (savedPos != null) {
      final isMatchingVolume =
          !bookItem.isSeries ||
          savedPos.volumeKey == null ||
          savedPos.volumeKey == currentVolumeKey;
      if (isMatchingVolume) {
        if (savedPos.sectionId != null && savedPos.sectionId!.isNotEmpty) {
          final idx = data.sections.indexWhere(
            (s) => s.id == savedPos.sectionId,
          );
          if (idx >= 0) {
            return idx;
          }
        }
        return savedPos.sectionIndex.clamp(0, max(0, data.sections.length - 1));
      }
    }
    return resolvedIndex;
  }

  /// Builds [ReaderTocEntry] items from [bookData], attaching any placed
  /// ribbon index matching each section.
  static List<ReaderTocEntry> buildTocEntries(
    ParsedBookData bookData, {
    List<LibraryRibbon>? ribbons,
    String? volumeKey,
    String? defaultVolumeKey,
    bool isSeries = false,
  }) {
    int? matchingRibbonFor(int idx, String? sectionId) {
      if (ribbons == null || ribbons.isEmpty) return null;
      for (final ribbon in ribbons) {
        if (ribbonMatchesSection(
          ribbon,
          sectionIndex: idx,
          sectionId: sectionId,
          volumeKey: volumeKey,
          defaultVolumeKey: defaultVolumeKey,
          isSeries: isSeries,
        )) {
          return ribbon.ribbonIndex;
        }
      }
      return null;
    }

    if (bookData.sections.isNotEmpty) {
      return [
        for (int idx = 0; idx < bookData.sections.length; idx++)
          ReaderTocEntry(
            index: idx,
            title: bookData.sections[idx].title.isNotEmpty
                ? bookData.sections[idx].title
                : (idx < bookData.toc.length ? bookData.toc[idx].title : ''),
            subtitle: bookData.sections[idx].subtitle.isNotEmpty
                ? bookData.sections[idx].subtitle
                : null,
            ribbonIndex: matchingRibbonFor(idx, bookData.sections[idx].id),
          ),
      ];
    }
    return [
      for (int idx = 0; idx < bookData.toc.length; idx++)
        ReaderTocEntry(
          index: idx,
          title: bookData.toc[idx].title,
          ribbonIndex: matchingRibbonFor(idx, bookData.toc[idx].id),
        ),
    ];
  }

  /// Groups [comments] belonging to [sectionIndex] (or matching [sectionId]
  /// when provided) by their `nodeId`, filtering out comments from other
  /// volumes when [isSeries] is true.
  static Map<String, List<UserComment>> groupCommentsForSection(
    List<UserComment> comments,
    int sectionIndex, {
    String? sectionId,
    String? currentVolumeKey,
    String? defaultVolumeKey,
    bool isSeries = false,
  }) {
    final sectionCommentsMap = <String, List<UserComment>>{};
    for (final c in comments) {
      final parsedSecId = ReaderNodeId.parseLibrarySectionId(c.nodeId);
      final matchesSection =
          (sectionId != null && sectionId.isNotEmpty && parsedSecId != null)
          ? parsedSecId == sectionId
          : c.sectionIndex == sectionIndex;
      if (matchesSection) {
        final (commentVolKey, _, _) = ReaderNodeId.parseLibrary(c.nodeId);
        final effectiveCommentVolKey =
            (commentVolKey != null && commentVolKey.isNotEmpty)
            ? commentVolKey
            : defaultVolumeKey;
        if (isSeries &&
            currentVolumeKey != null &&
            effectiveCommentVolKey != null &&
            effectiveCommentVolKey.isNotEmpty &&
            effectiveCommentVolKey != currentVolumeKey) {
          continue;
        }
        sectionCommentsMap.putIfAbsent(c.nodeId, () => []).add(c);
      }
    }
    return sectionCommentsMap;
  }

  /// Groups [bookmarks] belonging to [sectionIndex] (or matching [sectionId]
  /// when provided) by their `nodeId`, filtering out bookmarks from other
  /// volumes when [isSeries] is true.
  static Map<String, List<ReaderBookmark>> groupBookmarksForSection(
    List<ReaderBookmark> bookmarks,
    int sectionIndex, {
    String? sectionId,
    String? currentVolumeKey,
    String? defaultVolumeKey,
    bool isSeries = false,
  }) {
    final sectionBookmarksMap = <String, List<ReaderBookmark>>{};
    for (final b in bookmarks) {
      final parsedSecId = ReaderNodeId.parseLibrarySectionId(b.nodeId);
      final matchesSection =
          (sectionId != null && sectionId.isNotEmpty && parsedSecId != null)
          ? parsedSecId == sectionId
          : b.sectionIndex == sectionIndex;
      if (matchesSection) {
        final (bmVolKey, _, _) = ReaderNodeId.parseLibrary(b.nodeId);
        final effectiveBmVolKey = (bmVolKey != null && bmVolKey.isNotEmpty)
            ? bmVolKey
            : defaultVolumeKey;
        if (isSeries &&
            currentVolumeKey != null &&
            effectiveBmVolKey != null &&
            effectiveBmVolKey.isNotEmpty &&
            effectiveBmVolKey != currentVolumeKey) {
          continue;
        }
        sectionBookmarksMap.putIfAbsent(b.nodeId, () => []).add(b);
      }
    }
    return sectionBookmarksMap;
  }

  /// Groups [bookmarks] belonging to [sectionIndex] (or matching [sectionId]
  /// when provided) into a set of matching `nodeId`s, filtering out bookmarks
  /// from other volumes when [isSeries] is true.
  static Set<String> groupBookmarkedNodeIdsForSection(
    List<ReaderBookmark> bookmarks,
    int sectionIndex, {
    String? sectionId,
    String? currentVolumeKey,
    String? defaultVolumeKey,
    bool isSeries = false,
  }) {
    return groupBookmarksForSection(
      bookmarks,
      sectionIndex,
      sectionId: sectionId,
      currentVolumeKey: currentVolumeKey,
      defaultVolumeKey: defaultVolumeKey,
      isSeries: isSeries,
    ).keys.toSet();
  }

  /// Loads the parsed book data for [assetPath].
  Future<ParsedBookData> loadBookData() =>
      LibraryHelper.loadBookData(assetPath);

  /// Searches within [bookData] for [query].
  List<BookSearchResult> searchInBook(ParsedBookData bookData, String query) =>
      LibraryHelper.searchInBook(bookData, query)
          .map(
            (r) => BookSearchResult(
              bookTitle: r.bookTitle,
              sectionId: r.sectionId,
              sectionTitle: r.sectionTitle,
              matchedSnippet: r.matchedSnippet,
              bookId: r.bookId ?? bookItem.id,
              volumeKey: r.volumeKey ?? volumeKey,
              assetPath: r.assetPath ?? assetPath,
              itemIndex: r.itemIndex,
              subIndex: r.subIndex,
              questionNumber: r.questionNumber,
            ),
          )
          .toList();

  /// Loads the persisted reading position for [bookItem.id], if any.
  Future<BookReadingPosition?> getReadingPosition() async {
    try {
      return await dbHelper.getBookReadingPosition(bookItem.id);
    } catch (_) {
      return null;
    }
  }

  /// Persists the current reading position for [bookItem.id].
  Future<void> saveReadingPosition({
    required int sectionIndex,
    String? sectionId,
  }) async {
    try {
      await dbHelper.saveBookReadingPosition(
        bookId: bookItem.id,
        volumeKey: volumeKey,
        sectionIndex: sectionIndex,
        sectionId: sectionId,
      );
    } catch (_) {}
  }

  /// Loads raw [UserComment] records for [bookItem.id].
  Future<List<UserComment>> loadUserComments() async {
    try {
      return await dbHelper.getComments(documentId: bookItem.id);
    } catch (_) {
      return const [];
    }
  }

  /// Returns whether [ribbon] points to the given section within a volume.
  ///
  /// For multi-volume series, a legacy ribbon with `volumeKey == null` is
  /// treated as belonging to [defaultVolumeKey] (typically the series' first
  /// volume) so matching is consistent with tap-to-jump navigation.
  static bool ribbonMatchesSection(
    LibraryRibbon ribbon, {
    required int sectionIndex,
    String? sectionId,
    String? volumeKey,
    String? defaultVolumeKey,
    bool isSeries = false,
  }) {
    if (isSeries) {
      final fallbackVol =
          (defaultVolumeKey != null && defaultVolumeKey.isNotEmpty)
          ? defaultVolumeKey
          : null;
      final rVol = (ribbon.volumeKey != null && ribbon.volumeKey!.isNotEmpty)
          ? ribbon.volumeKey
          : fallbackVol;
      final cVol = (volumeKey != null && volumeKey.isNotEmpty)
          ? volumeKey
          : fallbackVol;
      if (rVol != cVol) return false;
    }
    final rSecId = (ribbon.sectionId != null && ribbon.sectionId!.isNotEmpty)
        ? ribbon.sectionId
        : null;
    final cSecId = (sectionId != null && sectionId.isNotEmpty)
        ? sectionId
        : null;
    if (rSecId != null && cSecId != null) {
      return rSecId == cSecId;
    }
    return ribbon.sectionIndex == sectionIndex;
  }

  /// Resolves the target 0-based section index within [data] for [ribbon],
  /// preferring [LibraryRibbon.sectionId] and falling back to a clamped
  /// [LibraryRibbon.sectionIndex].
  static int resolveRibbonSectionIndex(
    ParsedBookData data,
    LibraryRibbon ribbon,
  ) {
    if (data.sections.isEmpty) return 0;
    final secId = ribbon.sectionId;
    if (secId != null && secId.isNotEmpty) {
      final idx = data.sections.indexWhere((s) => s.id == secId);
      if (idx >= 0) return idx;
    }
    return ribbon.sectionIndex.clamp(0, data.sections.length - 1);
  }

  /// Loads all per-book bookmark ribbons for [bookItem.id].
  Future<List<LibraryRibbon>> loadRibbons() async {
    try {
      return await dbHelper.getLibraryRibbons(bookItem.id);
    } catch (_) {
      return const [];
    }
  }

  /// Atomically places [ribbonIndex] on the specified section, or removes it
  /// if [ribbonIndex] is already placed on that exact section.
  ///
  /// Returns `true` if placed/moved, `false` if removed, or `null` on error.
  Future<bool?> toggleOrPlaceRibbon({
    required int ribbonIndex,
    required int sectionIndex,
    String? sectionId,
    String? sectionTitle,
  }) async {
    final defaultVolKey =
        (bookItem.isSeries &&
            bookItem.volumes != null &&
            bookItem.volumes!.isNotEmpty)
        ? bookItem.volumes!.first.volumeKey
        : null;
    try {
      return await dbHelper.toggleLibraryRibbon(
        bookId: bookItem.id,
        ribbonIndex: ribbonIndex,
        volumeKey: bookItem.isSeries ? volumeKey : null,
        defaultVolumeKey: defaultVolKey,
        sectionIndex: sectionIndex,
        sectionId: sectionId,
        sectionTitle: sectionTitle,
      );
    } catch (_) {
      return null;
    }
  }

  /// Computes the formatted [citation], [textPreview], and canonical [nodeId]
  /// for the selected display row range `[startDisplayIndex, endDisplayIndex]`
  /// within [segmentedSection].
  static ({String citation, String textPreview, String nodeId})
  formatDisplayRowSelection({
    required SegmentedBookSection segmentedSection,
    required int startDisplayIndex,
    required int endDisplayIndex,
    String? volumeTitle,
    String? volumeKey,
  }) {
    final section = segmentedSection.section;
    final trimmedVol = volumeTitle?.trim();
    final baseCitation = (trimmedVol != null && trimmedVol.isNotEmpty)
        ? '$trimmedVol, ${section.title}'
        : section.title;

    if (segmentedSection.rows.isEmpty) {
      return (
        citation: baseCitation,
        textPreview: '',
        nodeId: ReaderNodeId.libraryItem(
          sectionId: section.id,
          itemIndex: 0,
          volumeKey: volumeKey,
        ),
      );
    }

    final maxIndex = segmentedSection.rows.length - 1;
    final clampedStart = min(
      startDisplayIndex,
      endDisplayIndex,
    ).clamp(0, maxIndex);
    final clampedEnd = max(
      startDisplayIndex,
      endDisplayIndex,
    ).clamp(0, maxIndex);
    final firstRow = segmentedSection.rows[clampedStart];

    int? minQuestion;
    int? maxQuestion;
    int? minPassage;
    int? maxPassage;
    for (int i = clampedStart; i <= clampedEnd; i++) {
      final row = segmentedSection.rows[i];
      final q = row.kind == LibraryDisplayRowKind.qa
          ? row.sourceItem.questionNumber
          : null;
      if (q != null) {
        minQuestion = minQuestion == null ? q : min(minQuestion, q);
        maxQuestion = maxQuestion == null ? q : max(maxQuestion, q);
      }
      final p = row.passageNumber;
      if (p != null) {
        minPassage = minPassage == null ? p : min(minPassage, p);
        maxPassage = maxPassage == null ? p : max(maxPassage, p);
      }
    }

    final citationSuffixes = <String>[];
    if (minQuestion != null && maxQuestion != null) {
      citationSuffixes.add(
        minQuestion == maxQuestion
            ? 'Q. $minQuestion'
            : 'QQ. $minQuestion-$maxQuestion',
      );
    }
    if (minPassage != null && maxPassage != null) {
      citationSuffixes.add(
        minPassage == maxPassage ? '§$minPassage' : '§$minPassage–$maxPassage',
      );
    }
    final citation = citationSuffixes.isEmpty
        ? baseCitation
        : '$baseCitation, ${citationSuffixes.join(', ')}';

    final parts = <String>[];
    for (int i = clampedStart; i <= clampedEnd; i++) {
      final row = segmentedSection.rows[i];
      if (row.kind == LibraryDisplayRowKind.qa) {
        final q = row.sourceItem.question ?? '';
        final a = row.sourceItem.answer ?? '';
        parts.add('Q. $q\nA. $a');
      } else {
        parts.add(row.text);
      }
    }

    final nodeId = ReaderNodeId.libraryItem(
      sectionId: section.id,
      itemIndex: firstRow.sourceItemIndex,
      subIndex: firstRow.subIndex,
      volumeKey: volumeKey,
    );

    return (
      citation: citation,
      textPreview: parts.join('\n\n').trim(),
      nodeId: nodeId,
    );
  }

  /// Computes the formatted [citation] and [textPreview] for the selected
  /// item range `[startIndex, endIndex]` within [section].
  static ({String citation, String textPreview}) formatSectionSelection({
    required BookSection section,
    required int startIndex,
    required int endIndex,
    String? volumeTitle,
  }) {
    final trimmedVol = volumeTitle?.trim();
    final baseCitation = (trimmedVol != null && trimmedVol.isNotEmpty)
        ? '$trimmedVol, ${section.title}'
        : section.title;

    if (section.content.isEmpty) {
      return (citation: baseCitation, textPreview: '');
    }

    final maxIndex = section.content.length - 1;
    final clampedStart = min(startIndex, endIndex).clamp(0, maxIndex);
    final clampedEnd = max(startIndex, endIndex).clamp(0, maxIndex);
    final firstItem = section.content[clampedStart];
    final lastItem = section.content[clampedEnd];

    String citation = baseCitation;
    final firstQ = firstItem.type == 'qa' ? firstItem.questionNumber : null;
    final lastQ = lastItem.type == 'qa' ? lastItem.questionNumber : null;
    if (firstQ != null && lastQ != null) {
      if (firstQ == lastQ) {
        citation = '$baseCitation, Q. $firstQ';
      } else {
        final qMin = min(firstQ, lastQ);
        final qMax = max(firstQ, lastQ);
        citation = '$baseCitation, QQ. $qMin-$qMax';
      }
    } else if (clampedStart == clampedEnd && firstQ != null) {
      citation = '$baseCitation, Q. $firstQ';
    }

    final parts = <String>[];
    for (int i = clampedStart; i <= clampedEnd; i++) {
      final item = section.content[i];
      if (item.type == 'qa') {
        final q = item.question ?? '';
        final a = item.answer ?? '';
        parts.add('Q. $q\nA. $a');
      } else {
        parts.add(item.text ?? '');
      }
    }

    return (citation: citation, textPreview: parts.join('\n\n').trim());
  }

  /// Resolves the target content item index in [section] from an explicit
  /// [itemIndex] or by matching [questionNumber].
  static int? resolveTargetItemIndex(
    BookSection section, {
    int? itemIndex,
    int? questionNumber,
  }) {
    if (itemIndex != null) return itemIndex;
    if (questionNumber != null) {
      final idx = section.content.indexWhere(
        (it) => it.type == 'qa' && it.questionNumber == questionNumber,
      );
      if (idx >= 0) return idx;
    }
    return null;
  }

  /// Returns the display title for this book/volume (including series edition
  /// short name when applicable).
  String get resolvedVolumeTitle {
    if (bookItem.isSeries &&
        bookItem.volumes != null &&
        bookItem.volumes!.isNotEmpty) {
      final vol = bookItem.volumes!.firstWhere(
        (v) => v.volumeKey == volumeKey,
        orElse: () => bookItem.volumes!.first,
      );
      return '${bookItem.title} (${vol.shortName})';
    }
    return bookItem.title;
  }

  /// Builds a human-readable citation for the selected item range in [section].
  String buildItemCitation(BookSection section, int startIndex, int endIndex) {
    final baseTitle = resolvedVolumeTitle;

    if (section.content.isEmpty) {
      return '$baseTitle, ${section.title}';
    }

    final maxIndex = section.content.length - 1;
    final clampedStart = min(startIndex, endIndex).clamp(0, maxIndex);
    final clampedEnd = max(startIndex, endIndex).clamp(0, maxIndex);
    final startItem = section.content[clampedStart];
    final endItem = section.content[clampedEnd];

    if (startItem.type == 'qa' &&
        endItem.type == 'qa' &&
        startItem.questionNumber != null &&
        endItem.questionNumber != null) {
      if (startItem.questionNumber == endItem.questionNumber) {
        return '$baseTitle, ${section.title}, Q. ${startItem.questionNumber}';
      } else {
        final qMin = min(startItem.questionNumber!, endItem.questionNumber!);
        final qMax = max(startItem.questionNumber!, endItem.questionNumber!);
        return '$baseTitle, ${section.title}, Q. $qMin–$qMax';
      }
    }

    return '$baseTitle, ${section.title}';
  }

  /// Builds a plain-text preview for the selected item range in [section].
  String buildItemTextPreview(
    BookSection section,
    int startIndex,
    int endIndex,
  ) => formatSectionSelection(
    section: section,
    startIndex: startIndex,
    endIndex: endIndex,
  ).textPreview;

  @override
  Future<ReaderDocument> loadDocument() async {
    final data = await loadBookData();
    final toc = buildTocEntries(data);

    return ReaderDocument(
      documentId: bookItem.id,
      title: bookItem.title,
      subtitle: bookItem.subtitle,
      author: bookItem.author,
      sectionsCount: data.sections.length,
      tocEntries: toc,
    );
  }

  @override
  Future<ReaderSection> loadSection(
    int sectionIndex, {
    String? primaryVariant,
    String? compareVariant,
  }) async {
    final data = await loadBookData();
    if (sectionIndex < 0 || sectionIndex >= data.sections.length) {
      throw RangeError('Section index out of bounds');
    }
    final section = data.sections[sectionIndex];

    final nodes = <ReaderContentNode>[];
    for (int i = 0; i < section.content.length; i++) {
      final item = section.content[i];
      final nodeType = item.type == 'qa'
          ? ReaderNodeType.qa
          : (item.type == 'heading'
                ? ReaderNodeType.heading
                : ReaderNodeType.paragraph);

      nodes.add(
        ReaderContentNode(
          id: ReaderNodeId.libraryItem(
            sectionId: section.id,
            itemIndex: i,
            volumeKey: volumeKey,
          ),
          nodeType: nodeType,
          primaryText: item.text,
          questionNumber: item.type == 'qa'
              ? item.questionNumber?.toString()
              : null,
          question: item.question,
          answer: item.answer,
          explanation: item.explanation,
          crossRefId: item.crossRefQNum?.toString(),
        ),
      );
    }

    return ReaderSection(
      sectionIndex: sectionIndex,
      title: section.title,
      subtitle: section.subtitle,
      nodes: nodes,
    );
  }

  Future<void> saveFavorite(ReaderBookmark bookmark) => saveBookmark(bookmark);

  @override
  Future<void> saveBookmark(ReaderBookmark bookmark) async {
    final docId = bookmark.documentId.isNotEmpty
        ? bookmark.documentId
        : bookItem.id;
    final existing = await dbHelper.getLibraryBookmarks(documentId: docId);
    if (existing.any((b) => b.nodeId == bookmark.nodeId)) {
      return;
    }
    await dbHelper.saveLibraryBookmark(
      LibraryBookmarksCompanion.insert(
        documentId: docId,
        sectionIndex: bookmark.sectionIndex,
        nodeId: bookmark.nodeId,
        textPreview: bookmark.textPreview,
        createdAt: bookmark.timestamp,
      ),
    );
  }

  @override
  Future<List<ReaderBookmark>> loadBookmarks() async {
    final list = await dbHelper.getLibraryBookmarks(documentId: bookItem.id);
    return list
        .map(
          (b) => ReaderBookmark(
            id: '${b.id}',
            documentId: b.documentId,
            sectionIndex: b.sectionIndex,
            nodeId: b.nodeId,
            textPreview: b.textPreview,
            timestamp: b.createdAt,
          ),
        )
        .toList();
  }

  @override
  Future<void> saveComment(ReaderComment comment) async {
    await dbHelper.saveComment(
      UserCommentsCompanion.insert(
        documentId: comment.documentId.isNotEmpty
            ? comment.documentId
            : bookItem.id,
        sectionIndex: comment.sectionIndex,
        nodeId: comment.nodeId,
        commentText: comment.text,
        textPreview: Value(comment.textPreview),
        createdAt: comment.timestamp,
      ),
    );
  }

  @override
  Future<List<ReaderComment>> loadComments({
    String? nodeId,
    int? sectionIndex,
  }) async {
    final list = await dbHelper.getComments(
      documentId: bookItem.id,
      nodeId: nodeId,
      sectionIndex: sectionIndex,
    );
    return list
        .map(
          (c) => ReaderComment(
            id: '${c.id}',
            documentId: c.documentId,
            sectionIndex: c.sectionIndex,
            nodeId: c.nodeId,
            text: c.commentText,
            textPreview: c.textPreview,
            timestamp: c.createdAt,
          ),
        )
        .toList();
  }

  @override
  Future<void> updateComment(String commentId, String updatedText) async {
    final id = int.tryParse(commentId);
    if (id != null) {
      await dbHelper.updateComment(id, updatedText);
    }
  }

  @override
  Future<void> deleteComment(String commentId) async {
    final id = int.tryParse(commentId);
    if (id != null) {
      await dbHelper.deleteComment(id);
    }
  }
}
