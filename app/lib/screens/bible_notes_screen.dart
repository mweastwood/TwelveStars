import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/bible_numbering_mapper.dart';
import 'package:twelve_stars/logic/catalog/library_annotation_resolver.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/reader/reader_node_id.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/logic/utils/layout_breakpoints.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/screens/bible_passage_screen.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/widgets/bible_annotation_card.dart';
import 'package:twelve_stars/widgets/bible_chapter_view.dart';
import 'package:twelve_stars/widgets/reader/bible_notes_filter_header.dart';
import 'package:twelve_stars/widgets/reader/bible_verse_modals.dart';

export 'package:twelve_stars/widgets/bible_annotation_card.dart'
    show
        BibleAnnotationItem,
        BibleAnnotationType,
        LibraryAnnotationCard,
        LibraryAnnotationItem,
        ReaderAnnotationCard;
export 'package:twelve_stars/widgets/reader/bible_notes_filter_header.dart'
    show
        BibleNotesFilterHeader,
        BibleNotesScope,
        LibraryNotesBookOption,
        LibraryNotesScope,
        NotesCorpus;

/// Callback invoked when the user opens a saved Library favorite or note from
/// [BibleNotesScreen] (`NotesAndFavoritesScreen`).
typedef LibraryAnnotationSelectCallback =
    void Function(
      LibraryBookItem book, {
      String? volumeKey,
      String? assetPath,
      String? sectionId,
      int? sectionIndex,
      int? itemIndex,
      int? subIndex,
      int? questionNumber,
    });

/// Unified alias for the shared Bible & Library Notes & Favorites screen.
typedef NotesAndFavoritesScreen = BibleNotesScreen;

class BibleNotesScreen extends StatefulWidget {
  static ValueNotifier<int> get annotationsRevision =>
      BibleChapterView.annotationsRevision;

  /// Optional initial source filter (`null` = All merged Bible + Library).
  final NotesCorpus? initialCorpus;
  final ValueChanged<FavoritePassage>? onSelectFavorite;
  final ValueChanged<UserComment>? onSelectComment;
  final LibraryAnnotationSelectCallback? onSelectLibraryAnnotation;
  final VoidCallback? onFavoritesOrCommentsChanged;
  final List<FavoritePassage>? initialFavorites;
  final List<UserComment>? initialComments;
  final List<LibraryBookmark>? initialLibraryFavorites;
  final List<UserComment>? initialLibraryComments;
  final List<LibraryBookItem>? libraryCatalog;
  final BibleBook? currentBook;
  final int? currentChapter;
  final BibleNotesScope? initialScope;
  final String? currentLibraryBookId;

  const BibleNotesScreen({
    super.key,
    this.initialCorpus,
    this.onSelectFavorite,
    this.onSelectComment,
    this.onSelectLibraryAnnotation,
    this.onFavoritesOrCommentsChanged,
    this.initialFavorites,
    this.initialComments,
    this.initialLibraryFavorites,
    this.initialLibraryComments,
    this.libraryCatalog,
    this.currentBook,
    this.currentChapter,
    this.initialScope,
    this.currentLibraryBookId,
  });

  @override
  State<BibleNotesScreen> createState() => _BibleNotesScreenState();
}

class _BibleNotesScreenState extends State<BibleNotesScreen>
    with UserSettingsStateMixin<BibleNotesScreen> {
  NotesCorpus? _corpus;

  // Bible state
  List<FavoritePassage> _favorites = [];
  List<UserComment> _comments = [];
  List<BibleAnnotationItem> _cachedUnifiedItems = const [];
  BibleBook? _activeBook;
  int? _activeChapter;
  late BibleNotesScope _scope;

  // Library state
  List<LibraryBookmark> _libraryFavorites = [];
  List<UserComment> _libraryComments = [];
  List<LibraryAnnotationItem> _cachedLibraryItems = const [];
  String? _activeLibraryBookId;
  late LibraryNotesScope _libraryScope;

  bool _isLoading = true;
  bool _hasMutatedBibleData = false;
  bool _hasMutatedLibraryData = false;
  int _loadGeneration = 0;

  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _listScrollController = ScrollController();
  BibleAnnotationType? _selectedTypeFilter;

  BibleNumberingSystem get _numberingSystem =>
      currentSettings.bibleNumberingSystem;

  List<LibraryBookItem> get _effectiveLibraryCatalog =>
      widget.libraryCatalog ?? LibraryHelper.getCatalog();

  @override
  void onUserSettingsChanged(UserSettings settings) {
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _corpus =
        widget.initialCorpus ??
        (widget.currentBook != null
            ? NotesCorpus.bible
            : (widget.currentLibraryBookId != null &&
                      widget.currentLibraryBookId!.isNotEmpty
                  ? NotesCorpus.library
                  : null));
    _activeBook = widget.currentBook;
    _activeChapter = widget.currentChapter;
    _scope =
        widget.initialScope ??
        (_activeBook != null
            ? (_activeChapter != null
                  ? BibleNotesScope.chapter
                  : BibleNotesScope.book)
            : BibleNotesScope.all);

    final rawLibraryBookId = widget.currentLibraryBookId;
    if (rawLibraryBookId != null && rawLibraryBookId.isNotEmpty) {
      _activeLibraryBookId = canonicalLibraryBookId(
        rawLibraryBookId,
        _effectiveLibraryCatalog,
      );
      _libraryScope = LibraryNotesScope.book;
    } else {
      _activeLibraryBookId = null;
      _libraryScope = LibraryNotesScope.all;
    }

    _loadData();
  }

  @override
  void didUpdateWidget(covariant BibleNotesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCorpus != oldWidget.initialCorpus ||
        widget.currentBook != oldWidget.currentBook ||
        widget.currentChapter != oldWidget.currentChapter ||
        widget.currentLibraryBookId != oldWidget.currentLibraryBookId) {
      setState(() {
        _corpus =
            widget.initialCorpus ??
            (widget.currentBook != null
                ? NotesCorpus.bible
                : (widget.currentLibraryBookId != null &&
                          widget.currentLibraryBookId!.isNotEmpty
                      ? NotesCorpus.library
                      : null));
        _activeBook = widget.currentBook;
        _activeChapter = widget.currentChapter;
        _scope =
            widget.initialScope ??
            (_activeBook != null
                ? (_activeChapter != null
                      ? BibleNotesScope.chapter
                      : BibleNotesScope.book)
                : BibleNotesScope.all);
        final rawLibraryBookId = widget.currentLibraryBookId;
        if (rawLibraryBookId != null && rawLibraryBookId.isNotEmpty) {
          _activeLibraryBookId = canonicalLibraryBookId(
            rawLibraryBookId,
            _effectiveLibraryCatalog,
          );
          _libraryScope = LibraryNotesScope.book;
        } else {
          _activeLibraryBookId = null;
          _libraryScope = LibraryNotesScope.all;
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _listScrollController.dispose();
    super.dispose();
  }

  void _resetScrollToTop() {
    if (_listScrollController.hasClients) {
      _listScrollController.jumpTo(0);
    }
  }

  Future<void> _loadData() async {
    final generation = ++_loadGeneration;
    final hasInjectedBible =
        !_hasMutatedBibleData &&
        widget.initialFavorites != null &&
        widget.initialComments != null;
    final hasInjectedLibrary =
        !_hasMutatedLibraryData &&
        widget.initialLibraryFavorites != null &&
        widget.initialLibraryComments != null;

    if (hasInjectedBible && hasInjectedLibrary) {
      setState(() {
        _favorites = List<FavoritePassage>.from(widget.initialFavorites!);
        _comments = widget.initialComments!
            .where(
              (c) => catholicBookAbbrevs.contains(c.documentId.toUpperCase()),
            )
            .toList();
        _libraryFavorites = List<LibraryBookmark>.from(
          widget.initialLibraryFavorites!,
        );
        _libraryComments = List<UserComment>.from(
          widget.initialLibraryComments!,
        );
        _recomputeUnifiedItems();
        _recomputeLibraryItems();
        _isLoading = false;
      });
      return;
    }

    if (hasInjectedBible) {
      _favorites = List<FavoritePassage>.from(widget.initialFavorites!);
      _comments = widget.initialComments!
          .where(
            (c) => catholicBookAbbrevs.contains(c.documentId.toUpperCase()),
          )
          .toList();
      _recomputeUnifiedItems();
    }
    if (hasInjectedLibrary) {
      _libraryFavorites = List<LibraryBookmark>.from(
        widget.initialLibraryFavorites!,
      );
      _libraryComments = List<UserComment>.from(widget.initialLibraryComments!);
      _recomputeLibraryItems();
    }

    // If the currently visible corpus already has injected data, avoid flashing
    // a spinner while the other corpus loads in the background.
    final activeCorpusReady = switch (_corpus) {
      NotesCorpus.bible => hasInjectedBible,
      NotesCorpus.library => hasInjectedLibrary,
      null => hasInjectedBible || hasInjectedLibrary,
    };
    if (!activeCorpusReady) {
      setState(() => _isLoading = true);
    } else {
      setState(() => _isLoading = false);
    }

    try {
      List<FavoritePassage> favs = _favorites;
      List<UserComment> bibleComments = _comments;
      if (!hasInjectedBible) {
        final dbFavs = await BibleDatabaseHelper.db.getFavorites();
        favs = _hasMutatedBibleData
            ? (widget.initialFavorites == null || dbFavs.isNotEmpty
                  ? dbFavs
                  : _favorites)
            : (widget.initialFavorites != null
                  ? List<FavoritePassage>.from(widget.initialFavorites!)
                  : dbFavs);

        final dbComments = await BibleDatabaseHelper.db.getBibleComments();
        bibleComments = _hasMutatedBibleData
            ? (widget.initialComments == null || dbComments.isNotEmpty
                  ? dbComments
                  : _comments)
            : (widget.initialComments != null
                  ? widget.initialComments!
                        .where(
                          (c) => catholicBookAbbrevs.contains(
                            c.documentId.toUpperCase(),
                          ),
                        )
                        .toList()
                  : dbComments);
      }

      List<LibraryBookmark> libFavs = _libraryFavorites;
      List<UserComment> libComments = _libraryComments;
      if (!hasInjectedLibrary) {
        final dbLibFavs = await BibleDatabaseHelper.db.getLibraryBookmarks();
        libFavs = _hasMutatedLibraryData
            ? (widget.initialLibraryFavorites == null || dbLibFavs.isNotEmpty
                  ? dbLibFavs
                  : _libraryFavorites)
            : (widget.initialLibraryFavorites != null
                  ? List<LibraryBookmark>.from(widget.initialLibraryFavorites!)
                  : dbLibFavs);

        final dbLibComments = await BibleDatabaseHelper.db.getLibraryComments();
        libComments = _hasMutatedLibraryData
            ? (widget.initialLibraryComments == null || dbLibComments.isNotEmpty
                  ? dbLibComments
                  : _libraryComments)
            : (widget.initialLibraryComments != null
                  ? List<UserComment>.from(widget.initialLibraryComments!)
                  : dbLibComments);
      }

      if (mounted && generation == _loadGeneration) {
        setState(() {
          _favorites = favs;
          _comments = bibleComments;
          _libraryFavorites = libFavs;
          _libraryComments = libComments;
          _recomputeUnifiedItems();
          _recomputeLibraryItems();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted && generation == _loadGeneration) {
        setState(() {
          _recomputeUnifiedItems();
          _recomputeLibraryItems();
          _isLoading = false;
        });
      }
    }
  }

  void _recomputeUnifiedItems() {
    final items = <BibleAnnotationItem>[];

    for (final fav in _favorites) {
      items.add(
        BibleAnnotationItem(
          bookNumber: fav.bookNumber,
          bookName: fav.bookName,
          chapter: fav.chapter,
          startVerse: fav.startVerse,
          endVerse: fav.endVerse,
          textPreview: fav.textPreview,
          type: BibleAnnotationType.favorite,
          favorite: fav,
          createdAt: DateTime.fromMillisecondsSinceEpoch(0),
        ),
      );
    }

    for (final comment in _comments) {
      final book =
          catholicBooksByAbbrev[comment.documentId.toUpperCase()] ??
          catholicBooks.first;
      final verseNum = ReaderNodeId.parseBibleVerseNumber(comment.nodeId);

      items.add(
        BibleAnnotationItem(
          bookNumber: book.bookNumber,
          bookName: book.bookName,
          chapter: comment.sectionIndex,
          startVerse: verseNum,
          endVerse: verseNum,
          textPreview: comment.textPreview ?? '',
          type: BibleAnnotationType.comment,
          comment: comment,
          createdAt: comment.createdAt,
        ),
      );
    }

    // Canonical biblical order sorting (Book 1..73, Chapter, Verse, Type)
    items.sort((a, b) {
      if (a.bookNumber != b.bookNumber) {
        return a.bookNumber.compareTo(b.bookNumber);
      }
      if (a.chapter != b.chapter) {
        return a.chapter.compareTo(b.chapter);
      }
      if (a.startVerse != b.startVerse) {
        return a.startVerse.compareTo(b.startVerse);
      }
      if (a.endVerse != b.endVerse) {
        return a.endVerse.compareTo(b.endVerse);
      }
      return a.type.index.compareTo(b.type.index);
    });

    _cachedUnifiedItems = items;
  }

  void _recomputeLibraryItems() {
    final catalog = _effectiveLibraryCatalog;
    final items = <LibraryAnnotationItem>[
      for (final fav in _libraryFavorites)
        LibraryAnnotationItem.fromBookmark(fav, catalog),
      for (final comment in _libraryComments)
        LibraryAnnotationItem.fromComment(comment, catalog),
    ];

    // Most recent first, with deterministic tiebreakers.
    items.sort((a, b) {
      final dateCmp = b.createdAt.compareTo(a.createdAt);
      if (dateCmp != 0) return dateCmp;
      final titleCmp = a.bookTitle.compareTo(b.bookTitle);
      if (titleCmp != 0) return titleCmp;
      return b.recordId.compareTo(a.recordId);
    });

    _cachedLibraryItems = items;
  }

  bool _matchesBibleScope(
    BibleAnnotationItem item, [
    BibleNotesScope? scopeOverride,
  ]) {
    final scope = scopeOverride ?? _scope;
    if (_activeBook == null) {
      return scope == BibleNotesScope.all;
    }
    switch (scope) {
      case BibleNotesScope.chapter:
        return _activeChapter != null &&
            item.bookNumber == _activeBook!.bookNumber &&
            item.chapter == _activeChapter;
      case BibleNotesScope.book:
        return item.bookNumber == _activeBook!.bookNumber;
      case BibleNotesScope.all:
        return true;
    }
  }

  bool _matchesLibraryScope(
    LibraryAnnotationItem item, [
    LibraryNotesScope? scopeOverride,
  ]) {
    final scope = scopeOverride ?? _libraryScope;
    if (scope == LibraryNotesScope.all || _activeLibraryBookId == null) {
      return true;
    }
    return item.canonicalBookId == _activeLibraryBookId;
  }

  List<BibleAnnotationItem> _getFilteredBibleItems([
    List<BibleAnnotationItem>? items,
  ]) {
    final unified = items ?? _cachedUnifiedItems;
    final query = _searchQuery.trim().toLowerCase();

    return unified.where((item) {
      if (_selectedTypeFilter != null && item.type != _selectedTypeFilter) {
        return false;
      }

      if (_corpus == NotesCorpus.bible && !_matchesBibleScope(item)) {
        return false;
      }

      if (query.isEmpty) return true;

      final matchBook = item.bookName.toLowerCase().contains(query);
      final matchCitation =
          item
              .formatCitation(BibleNumberingSystem.vulgate)
              .toLowerCase()
              .contains(query) ||
          item
              .formatCitation(BibleNumberingSystem.modern)
              .toLowerCase()
              .contains(query) ||
          item
              .formatCitation(BibleNumberingSystem.dual)
              .toLowerCase()
              .contains(query);
      final matchPreview = item.textPreview.toLowerCase().contains(query);
      final matchComment =
          item.comment != null &&
          item.comment!.commentText.toLowerCase().contains(query);

      return matchBook || matchCitation || matchPreview || matchComment;
    }).toList();
  }

  List<LibraryAnnotationItem> _getFilteredLibraryItems([
    List<LibraryAnnotationItem>? items,
  ]) {
    final unified = items ?? _cachedLibraryItems;
    final query = _searchQuery.trim().toLowerCase();

    return unified.where((item) {
      if (_selectedTypeFilter != null && item.type != _selectedTypeFilter) {
        return false;
      }
      if (_corpus == NotesCorpus.library && !_matchesLibraryScope(item)) {
        return false;
      }
      if (query.isEmpty) return true;

      final matchBook = item.bookTitle.toLowerCase().contains(query);
      final matchCitation = item.citation.toLowerCase().contains(query);
      final matchPreview = item.textPreview.toLowerCase().contains(query);
      final matchComment =
          item.comment != null &&
          item.comment!.commentText.toLowerCase().contains(query);

      return matchBook || matchCitation || matchPreview || matchComment;
    }).toList();
  }

  List<LibraryNotesBookOption> _buildLibraryBookOptions() {
    final titlesById = <String, String>{};
    final catalog = _effectiveLibraryCatalog;

    for (final item in _cachedLibraryItems) {
      titlesById.putIfAbsent(item.canonicalBookId, () => item.bookTitle);
    }
    if (_activeLibraryBookId != null &&
        !titlesById.containsKey(_activeLibraryBookId)) {
      final book = LibraryCatalog.findBookById(
        _activeLibraryBookId!,
        catalog: catalog,
      );
      titlesById[_activeLibraryBookId!] = book?.title ?? _activeLibraryBookId!;
    }

    final options = titlesById.entries
        .map((e) => LibraryNotesBookOption(bookId: e.key, title: e.value))
        .toList();
    options.sort((a, b) => a.title.compareTo(b.title));
    return options;
  }

  String? _resolveLibraryBookTitle(String? bookId) {
    if (bookId == null) return null;
    final book = LibraryCatalog.findBookById(
      bookId,
      catalog: _effectiveLibraryCatalog,
    );
    if (book != null) return book.title;
    for (final item in _cachedLibraryItems) {
      if (item.canonicalBookId == bookId) return item.bookTitle;
    }
    return bookId;
  }

  void _onOpenBibleItem(BibleAnnotationItem item) {
    final router = GoRouter.maybeOf(context);
    if (item.type == BibleAnnotationType.favorite && item.favorite != null) {
      final fav = item.favorite!;
      if (widget.onSelectFavorite != null) {
        widget.onSelectFavorite!(fav);
        return;
      }
      if (router != null) {
        final path = AppRoutes.bibleReadPathForFavorite(fav);
        if (path == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not locate this passage in the Bible.'),
            ),
          );
          return;
        }
        router.push(path).then((_) {
          if (mounted) _loadData();
        });
      } else {
        final book = catholicBooksByNumber[fav.bookNumber];
        if (book == null ||
            fav.chapter < 1 ||
            fav.chapter > book.chaptersCount) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not locate this passage in the Bible.'),
            ),
          );
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => BiblePassageScreen(
              target: BibleDeepLinkTarget(
                book: book,
                chapter: fav.chapter,
                verse: fav.startVerse,
                endVerse: fav.endVerse,
              ),
            ),
          ),
        ).then((_) {
          if (mounted) _loadData();
        });
      }
    } else if (item.type == BibleAnnotationType.comment &&
        item.comment != null) {
      final comment = item.comment!;
      if (widget.onSelectComment != null) {
        widget.onSelectComment!(comment);
        return;
      }
      if (router != null) {
        final path = AppRoutes.bibleReadPathForComment(comment);
        if (path == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not locate this passage in the Bible.'),
            ),
          );
          return;
        }
        router.push(path).then((_) {
          if (mounted) _loadData();
        });
      } else {
        final book =
            catholicBooksByAbbrev[comment.documentId.toUpperCase()] ??
            AppRoutes.findBibleBook(comment.documentId);
        if (book == null ||
            comment.sectionIndex < 1 ||
            comment.sectionIndex > book.chaptersCount) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not locate this passage in the Bible.'),
            ),
          );
          return;
        }
        final verse = ReaderNodeId.parseBibleVerseNumber(comment.nodeId);
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => BiblePassageScreen(
              target: BibleDeepLinkTarget(
                book: book,
                chapter: comment.sectionIndex,
                verse: verse,
              ),
            ),
          ),
        ).then((_) {
          if (mounted) _loadData();
        });
      }
    }
  }

  void _onOpenLibraryItem(LibraryAnnotationItem item) {
    final resolved = item.resolved;
    final book = resolved.book;
    if (book == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not locate this book in the library.'),
        ),
      );
      return;
    }

    if (widget.onSelectLibraryAnnotation != null) {
      widget.onSelectLibraryAnnotation!(
        book,
        volumeKey: resolved.volumeKey,
        assetPath: resolved.assetPath,
        sectionId: resolved.sectionId,
        sectionIndex: item.sectionIndex,
        itemIndex: resolved.itemIndex,
        subIndex: resolved.subIndex,
        questionNumber: resolved.questionNumber,
      );
      return;
    }

    final router = GoRouter.maybeOf(context);
    final sessionId = DateTime.now().millisecondsSinceEpoch.toString();
    final Future<Object?> navFuture = router != null
        ? router.push(
            AppRoutes.libraryBookPath(
              book.id,
              volumeKey: resolved.volumeKey,
              sectionId: resolved.sectionId,
              questionNumber: resolved.questionNumber,
              itemIndex: resolved.itemIndex,
              subIndex: resolved.subIndex,
            ),
            extra: LibraryReaderRouteExtra(
              bookItem: book,
              initialVolumeKey: resolved.volumeKey,
              initialAssetPath: resolved.assetPath,
              initialSectionId: resolved.sectionId,
              initialSectionIndex: item.sectionIndex,
              initialQuestionNumber: resolved.questionNumber,
              initialItemIndex: resolved.itemIndex,
              initialSubIndex: resolved.subIndex,
              navigationSessionId: sessionId,
            ),
          )
        : Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => LibraryReaderScreen(
                bookItem: book,
                initialVolumeKey: resolved.volumeKey,
                initialAssetPath: resolved.assetPath,
                initialSectionId: resolved.sectionId,
                initialSectionIndex: item.sectionIndex,
                initialQuestionNumber: resolved.questionNumber,
                initialItemIndex: resolved.itemIndex,
                initialSubIndex: resolved.subIndex,
                navigationSessionId: sessionId,
              ),
            ),
          );
    navFuture.then((_) {
      if (mounted) _loadData();
    });
  }

  Future<void> _copyAnnotation({
    required String citation,
    required String textPreview,
    String? commentText,
  }) async {
    final buffer = StringBuffer(citation);
    if (textPreview.isNotEmpty) {
      buffer.write('\n"$textPreview"');
    }
    if (commentText != null && commentText.isNotEmpty) {
      buffer.write('\nNote: $commentText');
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString()));

    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Copied $citation to clipboard'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _editBibleComment(UserComment comment) async {
    final book =
        catholicBooksByAbbrev[comment.documentId.toUpperCase()] ??
        catholicBooks.first;
    final verseNum = ReaderNodeId.parseBibleVerseNumber(comment.nodeId);
    final citation = BibleVerseResolver.formatVerseCitation(
      bookNumber: book.bookNumber,
      bookName: book.bookName,
      startChapter: comment.sectionIndex,
      startVerse: verseNum,
      numberingSystem: _numberingSystem,
    );

    await showEditCommentDialog(
      context: context,
      citation: citation,
      textPreview: comment.textPreview ?? '',
      commentId: comment.id,
      initialText: comment.commentText,
      onCommentUpdated: (updatedText) async {
        _hasMutatedBibleData = true;
        _comments = _comments
            .map(
              (c) =>
                  c.id == comment.id ? c.copyWith(commentText: updatedText) : c,
            )
            .toList();
        await _loadData();
        BibleChapterView.annotationsRevision.value++;
        widget.onFavoritesOrCommentsChanged?.call();
      },
    );
  }

  Future<void> _editLibraryComment(LibraryAnnotationItem item) async {
    final comment = item.comment;
    if (comment == null) return;

    await showEditCommentDialog(
      context: context,
      citation: item.citation,
      textPreview: item.textPreview,
      commentId: comment.id,
      initialText: comment.commentText,
      onCommentUpdated: (updatedText) async {
        _hasMutatedLibraryData = true;
        _libraryComments = _libraryComments
            .map(
              (c) =>
                  c.id == comment.id ? c.copyWith(commentText: updatedText) : c,
            )
            .toList();
        await _loadData();
        widget.onFavoritesOrCommentsChanged?.call();
      },
    );
  }

  Future<void> _deleteBibleItem(BibleAnnotationItem item) async {
    final isFav = item.type == BibleAnnotationType.favorite;
    final confirmed = await showDeleteConfirmationDialog(
      context: context,
      title: isFav ? 'Remove Favorite' : 'Delete Comment',
      content: isFav
          ? 'Are you sure you want to remove "${item.citation}" from your favorites?'
          : 'Are you sure you want to delete your note on ${item.citation}?',
      confirmLabel: isFav ? 'Remove' : 'Delete',
    );
    if (!confirmed || !mounted) return;

    if (item.type == BibleAnnotationType.favorite && item.favorite != null) {
      await BibleDatabaseHelper.db.deleteFavorite(item.favorite!.id);
      _favorites = _favorites.where((f) => f.id != item.favorite!.id).toList();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Removed ${item.citation} from Favorites'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } else if (item.type == BibleAnnotationType.comment &&
        item.comment != null) {
      await BibleDatabaseHelper.db.deleteComment(item.comment!.id);
      _comments = _comments.where((c) => c.id != item.comment!.id).toList();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted note on ${item.citation}'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
    _hasMutatedBibleData = true;
    await _loadData();
    BibleChapterView.annotationsRevision.value++;
    widget.onFavoritesOrCommentsChanged?.call();
  }

  Future<void> _deleteLibraryItem(LibraryAnnotationItem item) async {
    final isFav = item.type == BibleAnnotationType.favorite;
    final confirmed = await showDeleteConfirmationDialog(
      context: context,
      title: isFav ? 'Remove Favorite' : 'Delete Comment',
      content: isFav
          ? 'Are you sure you want to remove "${item.citation}" from your favorites?'
          : 'Are you sure you want to delete your note on ${item.citation}?',
      confirmLabel: isFav ? 'Remove' : 'Delete',
    );
    if (!confirmed || !mounted) return;

    if (isFav && item.bookmark != null) {
      await BibleDatabaseHelper.db.deleteLibraryBookmark(item.bookmark!.id);
      _libraryFavorites = _libraryFavorites
          .where((f) => f.id != item.bookmark!.id)
          .toList();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Removed ${item.citation} from Favorites'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } else if (!isFav && item.comment != null) {
      await BibleDatabaseHelper.db.deleteComment(item.comment!.id);
      _libraryComments = _libraryComments
          .where((c) => c.id != item.comment!.id)
          .toList();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Deleted note on ${item.citation}'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
    _hasMutatedLibraryData = true;
    await _loadData();
    widget.onFavoritesOrCommentsChanged?.call();
  }

  List<Widget> _buildMergedAllCards({
    required List<BibleAnnotationItem> bibleItems,
    required List<LibraryAnnotationItem> libraryItems,
  }) {
    final entries =
        <
          ({DateTime createdAt, bool hasTimestamp, int tieOrder, Widget card})
        >[];

    for (int i = 0; i < bibleItems.length; i++) {
      final item = bibleItems[i];
      entries.add((
        createdAt: item.createdAt,
        hasTimestamp: item.createdAt.millisecondsSinceEpoch > 0,
        tieOrder: i,
        card: _buildBibleAnnotationCard(item, showSourceIcon: true),
      ));
    }
    for (int i = 0; i < libraryItems.length; i++) {
      final item = libraryItems[i];
      entries.add((
        createdAt: item.createdAt,
        hasTimestamp: item.createdAt.millisecondsSinceEpoch > 0,
        tieOrder: bibleItems.length + i,
        card: _buildLibraryAnnotationCard(item, showSourceIcon: true),
      ));
    }

    // Timestamped items newest-first, followed by untimestamped Bible favorites
    // in canonical biblical order.
    entries.sort((a, b) {
      if (a.hasTimestamp != b.hasTimestamp) {
        return a.hasTimestamp ? -1 : 1;
      }
      if (a.hasTimestamp && b.hasTimestamp) {
        final dateCmp = b.createdAt.compareTo(a.createdAt);
        if (dateCmp != 0) return dateCmp;
      }
      return a.tieOrder.compareTo(b.tieOrder);
    });

    return entries.map((e) => e.card).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isWide = isWideScreen(context);
    final isBible = _corpus == NotesCorpus.bible;
    final isLibrary = _corpus == NotesCorpus.library;

    int chapterCount = 0;
    int bookCount = 0;
    int allCount = 0;
    int favCount = 0;
    int noteCount = 0;

    final bibleItemsAll = _cachedUnifiedItems;
    final libraryItemsAll = _cachedLibraryItems;

    int bibleCount = 0;
    for (final item in bibleItemsAll) {
      if (_selectedTypeFilter == null || item.type == _selectedTypeFilter) {
        bibleCount++;
      }
    }
    int libraryCount = 0;
    for (final item in libraryItemsAll) {
      if (_selectedTypeFilter == null || item.type == _selectedTypeFilter) {
        libraryCount++;
      }
    }

    final List<Widget> cards;
    if (isLibrary) {
      for (final item in libraryItemsAll) {
        final matchesType =
            _selectedTypeFilter == null || item.type == _selectedTypeFilter;
        if (matchesType) {
          allCount++;
          if (_matchesLibraryScope(item, LibraryNotesScope.book)) {
            bookCount++;
          }
        }
        if (_matchesLibraryScope(item)) {
          if (item.type == BibleAnnotationType.favorite) {
            favCount++;
          } else {
            noteCount++;
          }
        }
      }
      final filtered = _getFilteredLibraryItems(libraryItemsAll);
      cards = filtered.map(_buildLibraryAnnotationCard).toList();
    } else if (isBible) {
      for (final item in bibleItemsAll) {
        final matchesType =
            _selectedTypeFilter == null || item.type == _selectedTypeFilter;
        if (matchesType) {
          if (_matchesBibleScope(item, BibleNotesScope.all)) allCount++;
          if (_matchesBibleScope(item, BibleNotesScope.book)) bookCount++;
          if (_matchesBibleScope(item, BibleNotesScope.chapter)) chapterCount++;
        }
        if (_matchesBibleScope(item)) {
          if (item.type == BibleAnnotationType.favorite) {
            favCount++;
          } else {
            noteCount++;
          }
        }
      }
      final filtered = _getFilteredBibleItems(bibleItemsAll);
      cards = filtered.map(_buildBibleAnnotationCard).toList();
    } else {
      // Merged All view: show both Bible & Library annotations together
      for (final item in bibleItemsAll) {
        if (item.type == BibleAnnotationType.favorite) {
          favCount++;
        } else {
          noteCount++;
        }
      }
      for (final item in libraryItemsAll) {
        if (item.type == BibleAnnotationType.favorite) {
          favCount++;
        } else {
          noteCount++;
        }
      }
      allCount = bibleCount + libraryCount;

      final filteredBible = _getFilteredBibleItems(bibleItemsAll);
      final filteredLibrary = _getFilteredLibraryItems(libraryItemsAll);
      cards = _buildMergedAllCards(
        bibleItems: filteredBible,
        libraryItems: filteredLibrary,
      );
    }

    final libraryOptions = isLibrary
        ? _buildLibraryBookOptions()
        : const <LibraryNotesBookOption>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Notes & Favorites')),
      body: Column(
        children: [
          // 1. Search Bar, Filter Chips & Contextual Scope Pickers
          BibleNotesFilterHeader(
            corpus: _corpus,
            onCorpusChanged: (nextCorpus) {
              if (nextCorpus == _corpus) return;
              _resetScrollToTop();
              setState(() {
                _corpus = nextCorpus;
                // When clearing source filter back to All, reset book/chapter scopes
                // so the merged All view shows everything across both corpora.
                if (nextCorpus == null) {
                  _activeBook = null;
                  _activeChapter = null;
                  _scope = BibleNotesScope.all;
                  _activeLibraryBookId = null;
                  _libraryScope = LibraryNotesScope.all;
                }
              });
            },
            searchController: _searchController,
            searchQuery: _searchQuery,
            onSearchChanged: (val) {
              setState(() => _searchQuery = val);
            },
            onSearchCleared: () {
              _searchController.clear();
              setState(() => _searchQuery = '');
            },
            scope: _scope,
            activeBook: _activeBook,
            activeChapter: _activeChapter,
            numberingSystem: _numberingSystem,
            libraryScope: _libraryScope,
            activeLibraryBookId: _activeLibraryBookId,
            activeLibraryBookTitle: _resolveLibraryBookTitle(
              _activeLibraryBookId,
            ),
            libraryBookOptions: libraryOptions,
            selectedTypeFilter: _selectedTypeFilter,
            bibleCount: bibleCount,
            libraryCount: libraryCount,
            favCount: favCount,
            noteCount: noteCount,
            allCount: allCount,
            bookCount: bookCount,
            chapterCount: chapterCount,
            onBookChanged: (newBook) {
              _resetScrollToTop();
              setState(() {
                _activeBook = newBook;
                if (newBook != null) {
                  _activeChapter = null;
                  _scope = BibleNotesScope.book;
                } else {
                  _activeChapter = null;
                  _scope = BibleNotesScope.all;
                }
              });
            },
            onChapterChanged: (newChapter) {
              _resetScrollToTop();
              setState(() {
                _activeChapter = newChapter;
                if (newChapter != null) {
                  _scope = BibleNotesScope.chapter;
                } else {
                  _scope = BibleNotesScope.book;
                }
              });
            },
            onSelectBibleScope: () {
              _resetScrollToTop();
              setState(() {
                _activeBook = null;
                _activeChapter = null;
                _scope = BibleNotesScope.all;
              });
            },
            onSelectBookScope: () {
              _resetScrollToTop();
              setState(() {
                _activeChapter = null;
                _scope = BibleNotesScope.book;
              });
            },
            onLibraryBookChanged: (newBookId) {
              _resetScrollToTop();
              setState(() {
                _activeLibraryBookId = newBookId;
                _libraryScope = newBookId != null
                    ? LibraryNotesScope.book
                    : LibraryNotesScope.all;
              });
            },
            onSelectAllLibraryScope: () {
              _resetScrollToTop();
              setState(() {
                _activeLibraryBookId = null;
                _libraryScope = LibraryNotesScope.all;
              });
            },
            onToggleTypeFilter: (type) {
              _resetScrollToTop();
              setState(() {
                if (_selectedTypeFilter == type) {
                  _selectedTypeFilter = null;
                } else {
                  _selectedTypeFilter = type;
                }
              });
            },
          ),
          const Divider(height: 1),

          // 2. Main Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : cards.isEmpty
                ? _buildEmptyState(theme)
                : isWide
                ? _buildMasonryWideLayout(cards)
                : _buildSingleColumnLayout(cards),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    final isLibrary = _corpus == NotesCorpus.library;
    final isBible = _corpus == NotesCorpus.bible;
    String message;
    String subMessage;

    final typeLabel = switch (_selectedTypeFilter) {
      BibleAnnotationType.favorite => 'favorites',
      BibleAnnotationType.comment => 'notes',
      null => 'notes or favorites',
    };

    if (_searchQuery.isNotEmpty) {
      final searchTarget = switch (_selectedTypeFilter) {
        BibleAnnotationType.favorite => 'favorites',
        BibleAnnotationType.comment => 'notes',
        null => 'annotations',
      };
      message = 'No $searchTarget found matching "$_searchQuery"';
      subMessage = 'Try checking for typos or clear your search query.';
    } else if (isLibrary) {
      if (_libraryScope == LibraryNotesScope.book &&
          _activeLibraryBookId != null) {
        final bookTitle =
            _resolveLibraryBookTitle(_activeLibraryBookId) ??
            _activeLibraryBookId!;
        message = 'No $typeLabel in $bookTitle.';
        subMessage =
            'Try switching to "Library" above or selecting another book.';
      } else if (_selectedTypeFilter == BibleAnnotationType.favorite) {
        message = 'No saved Library favorites yet.';
        subMessage =
            'Long-press any passage in a Library book to save passages to your favorites.';
      } else if (_selectedTypeFilter == BibleAnnotationType.comment) {
        message = 'No saved Library notes yet.';
        subMessage =
            'Long-press any passage in a Library book to add personal notes.';
      } else {
        message = 'No saved Library favorites or notes yet.';
        subMessage =
            'Long-press any passage in a Library book to add notes or save passages to your favorites.';
      }
    } else if (isBible &&
        _scope == BibleNotesScope.chapter &&
        _activeBook != null &&
        _activeChapter != null) {
      final chapterRef = BibleVerseResolver.formatChapterReference(
        bookNumber: _activeBook!.bookNumber,
        bookName: _activeBook!.bookName,
        chapter: _activeChapter!,
        numberingSystem: _numberingSystem,
      );
      message = 'No $typeLabel in $chapterRef.';
      subMessage =
          'Try switching to "${_activeBook!.bookName}" or "All Bible" above.';
    } else if (isBible &&
        _scope == BibleNotesScope.book &&
        _activeBook != null) {
      message = 'No $typeLabel in ${_activeBook!.bookName}.';
      subMessage = 'Try switching to "All Bible" or selecting another book.';
    } else if (_selectedTypeFilter == BibleAnnotationType.favorite) {
      message = 'No saved favorites yet.';
      subMessage = isBible
          ? 'Long-press any verse in the Bible reader to save passages to your favorites.'
          : 'Long-press any passage in the Bible or Library reader to save passages to your favorites.';
    } else if (_selectedTypeFilter == BibleAnnotationType.comment) {
      message = 'No saved notes yet.';
      subMessage = isBible
          ? 'Long-press any verse in the Bible reader to add notes.'
          : 'Long-press any passage in the Bible or Library reader to add notes.';
    } else {
      message = 'No saved favorites or notes yet.';
      subMessage = isBible
          ? 'Long-press any verse in the Bible reader to add notes or save passages to your favorites.'
          : 'Long-press any passage in the Bible or Library reader to add notes or save passages to your favorites.';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _searchQuery.isNotEmpty
                  ? Icons.search_off_rounded
                  : Icons.edit_note_rounded,
              size: 56,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subMessage,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.outline,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBibleAnnotationCard(
    BibleAnnotationItem item, {
    bool showSourceIcon = false,
  }) {
    return BibleAnnotationCard(
      item: item,
      showSourceIcon: showSourceIcon,
      onOpen: () => _onOpenBibleItem(item),
      onCopy: () => _copyAnnotation(
        citation: item.citation,
        textPreview: item.textPreview,
        commentText: item.comment?.commentText,
      ),
      onEdit: item.comment != null
          ? () => _editBibleComment(item.comment!)
          : null,
      onDelete: () => _deleteBibleItem(item),
    );
  }

  Widget _buildLibraryAnnotationCard(
    LibraryAnnotationItem item, {
    bool showSourceIcon = false,
  }) {
    return LibraryAnnotationCard(
      item: item,
      showSourceIcon: showSourceIcon,
      onOpen: () => _onOpenLibraryItem(item),
      onCopy: () => _copyAnnotation(
        citation: item.citation,
        textPreview: item.textPreview,
        commentText: item.comment?.commentText,
      ),
      onEdit: item.comment != null ? () => _editLibraryComment(item) : null,
      onDelete: () => _deleteLibraryItem(item),
    );
  }

  Widget _buildSingleColumnLayout(List<Widget> cards) {
    return ListView.builder(
      controller: _listScrollController,
      padding: const EdgeInsets.all(16.0),
      itemCount: cards.length,
      itemBuilder: (context, index) => cards[index],
    );
  }

  Widget _buildMasonryWideLayout(List<Widget> cards) {
    final col1 = <Widget>[];
    final col2 = <Widget>[];

    for (int i = 0; i < cards.length; i++) {
      if (i % 2 == 0) {
        col1.add(cards[i]);
      } else {
        col2.add(cards[i]);
      }
    }

    return SingleChildScrollView(
      controller: _listScrollController,
      padding: const EdgeInsets.all(16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Column(children: col1)),
          const SizedBox(width: 16.0),
          Expanded(child: Column(children: col2)),
        ],
      ),
    );
  }
}
