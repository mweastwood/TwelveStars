import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/thematic_bookmark_helper.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/screens/bible_notes_screen.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/thematic_quote_browser_screen.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';
import 'package:twelve_stars/widgets/library/library_catalog_view.dart';
import 'package:twelve_stars/widgets/library/library_thematic_shelf.dart';
import 'package:twelve_stars/widgets/library/library_thematic_spark_card.dart';

class LibraryTabController {
  VoidCallback? _onOpenNotes;

  void openNotesScreen() {
    _onOpenNotes?.call();
  }

  /// Legacy alias for [openNotesScreen].
  void showSavedModalSheet() {
    openNotesScreen();
  }

  void attach({required VoidCallback onOpenNotes}) {
    _onOpenNotes = onOpenNotes;
  }

  void detach() {
    _onOpenNotes = null;
  }
}

class LibraryTab extends StatefulWidget {
  static DateTime? mockNow;

  final LibraryTabController? controller;
  final List<LibraryBookItem>? catalog;
  final ValueChanged<FavoritePassage>? onSelectBibleFavorite;
  final ValueChanged<UserComment>? onSelectBibleComment;

  const LibraryTab({
    super.key,
    this.controller,
    this.catalog,
    this.onSelectBibleFavorite,
    this.onSelectBibleComment,
  });

  @override
  State<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends State<LibraryTab> {
  List<LibraryBookmark> _favorites = [];

  BookReadingPosition? _latestReadingPosition;
  Map<String, BookReadingPosition> _readingPositionsByBook = const {};
  List<LibraryDeskBook> _deskBooks = const [];
  int _deskLoadGeneration = 0;
  Map<String, List<LibraryRibbon>> _ribbonsByBook = const {};

  ThematicPassage? _featuredPassage;

  List<LibraryBookItem> get _catalog =>
      widget.catalog ?? LibraryHelper.getCatalog();

  @override
  void initState() {
    super.initState();
    widget.controller?.attach(onOpenNotes: _openNotesScreen);
    _loadFavorites();
    _loadLatestReadingPosition();
    _loadDeskBooks();
    _loadAllRibbons();
    _loadThematicPassages();
  }

  @override
  void didUpdateWidget(covariant LibraryTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.detach();
      widget.controller?.attach(onOpenNotes: _openNotesScreen);
    }
  }

  @override
  void dispose() {
    widget.controller?.detach();
    super.dispose();
  }

  Future<void> _loadThematicPassages() async {
    try {
      final passages = await ThematicHelper.loadAllPassages();
      if (mounted) {
        setState(() {
          if (passages.isNotEmpty && _featuredPassage == null) {
            final now = LibraryTab.mockNow ?? DateTime.now();
            _featuredPassage =
                ThematicBookmarkHelper.selectDailyFeaturedPassage(
                  passages,
                  now,
                );
          }
        });
      }
    } catch (_) {}
  }

  bool _isPassageBookmarked(ThematicPassage passage) {
    return ThematicBookmarkHelper.isPassageBookmarked(
      passage,
      _favorites,
      catalog: _catalog,
    );
  }

  Future<void> _toggleFeaturedBookmark(ThematicPassage passage) async {
    try {
      final result = await ThematicBookmarkHelper.togglePassageBookmark(
        passage: passage,
        currentBookmarks: _favorites,
        catalog: _catalog,
      );
      if (result.isNowBookmarked) {
        HapticFeedback.lightImpact();
      }
      if (!mounted) return;
      setState(() {
        _favorites = result.updatedBookmarks;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.isNowBookmarked
                ? 'Saved to bookmarks ❤️'
                : 'Removed from saved bookmarks',
          ),
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (_) {}
  }

  Future<void> _loadLatestReadingPosition() async {
    try {
      final positions = await BibleDatabaseHelper.db
          .getAllBookReadingPositions();
      if (mounted) {
        setState(() {
          _latestReadingPosition = positions.isNotEmpty
              ? positions.first
              : null;
          _readingPositionsByBook = {for (final p in positions) p.bookId: p};
        });
      }
    } catch (_) {}
  }

  Future<void> _loadDeskBooks() async {
    final generation = ++_deskLoadGeneration;
    try {
      final desk = await BibleDatabaseHelper.db.getLibraryDeskBooks();
      if (mounted && generation == _deskLoadGeneration) {
        setState(() {
          _deskBooks = desk;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadAllRibbons() async {
    try {
      final ribbons = await BibleDatabaseHelper.db.getAllLibraryRibbons();
      final grouped = <String, List<LibraryRibbon>>{};
      for (final ribbon in ribbons) {
        grouped.putIfAbsent(ribbon.bookId, () => []).add(ribbon);
      }
      if (mounted) {
        setState(() {
          _ribbonsByBook = grouped;
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleDeskBook(LibraryBookItem book, bool addToDesk) async {
    if (addToDesk) {
      await BibleDatabaseHelper.db.addBookToDesk(book.id);
      HapticFeedback.lightImpact();
    } else {
      await BibleDatabaseHelper.db.removeBookFromDesk(book.id);
    }
    await _loadDeskBooks();
  }

  Future<void> _loadFavorites() async {
    if (!mounted) return;
    try {
      final favs = await BibleDatabaseHelper.db.getLibraryBookmarks();
      if (mounted) {
        setState(() {
          _favorites = favs;
        });
      }
    } catch (_) {}
  }

  void _openThemeBrowser({String? themeId}) {
    final router = GoRouter.maybeOf(context);
    final Future<Object?> navFuture = router != null
        ? router.push(
            AppRoutes.libraryThemePath(themeId ?? 'sacraments.eucharist'),
          )
        : Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  ThematicQuoteBrowserScreen(initialThemeId: themeId),
            ),
          );
    navFuture.then((_) {
      if (!mounted) return;
      _loadFavorites();
      _loadLatestReadingPosition();
      _loadDeskBooks();
      _loadAllRibbons();
    });
  }

  void _openReaderForPassage(ThematicPassage passage) {
    final target = ThematicBookmarkHelper.resolveReaderLaunchTarget(
      passage,
      catalog: _catalog,
    );

    if (target != null) {
      _openReader(
        context,
        target.bookItem,
        volumeKey: target.initialVolume?.volumeKey,
        assetPath:
            target.initialVolume?.assetPath ?? target.bookItem.defaultAssetPath,
        sectionId: target.initialSectionId,
        itemIndex: passage.itemIndex,
        questionNumber: target.initialQuestionNumber,
      );
    }
  }

  Future<void> _openReader(
    BuildContext context,
    LibraryBookItem bookItem, {
    String? volumeKey,
    String? assetPath,
    String? sectionId,
    int? sectionIndex,
    int? questionNumber,
    int? itemIndex,
    int? subIndex,
  }) async {
    if (bookItem.isWeb) {
      if (!context.mounted) return;
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.push(
          AppRoutes.libraryWebPath(bookItem.webUrl!, title: bookItem.title),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => WebsiteViewerScreen(
              title: bookItem.title,
              url: bookItem.webUrl!,
            ),
          ),
        );
      }
      return;
    }

    String? targetVolumeKey = volumeKey;
    String? targetAssetPath = assetPath;
    String? targetSectionId = sectionId;
    int? targetSectionIndex = sectionIndex;

    if (volumeKey == null &&
        assetPath == null &&
        sectionId == null &&
        sectionIndex == null &&
        questionNumber == null &&
        itemIndex == null) {
      try {
        final savedPos = await BibleDatabaseHelper.db.getBookReadingPosition(
          bookItem.id,
        );
        if (savedPos != null) {
          if (bookItem.isSeries && savedPos.volumeKey != null) {
            final vol = bookItem.resolveVolume(volumeKey: savedPos.volumeKey);
            if (vol != null) {
              targetVolumeKey = vol.volumeKey;
              targetAssetPath = vol.assetPath;
            }
          }
          targetSectionIndex = savedPos.sectionIndex;
          targetSectionId = savedPos.sectionId;
        }
      } catch (_) {}
    }

    if (!context.mounted) return;

    final router = GoRouter.maybeOf(context);
    final sessionId = DateTime.now().millisecondsSinceEpoch.toString();
    final Future<Object?> navFuture = router != null
        ? router.push(
            AppRoutes.libraryBookPath(
              bookItem.id,
              volumeKey: targetVolumeKey,
              sectionId: targetSectionId,
              questionNumber: questionNumber,
              itemIndex: itemIndex,
              subIndex: subIndex,
            ),
            extra: LibraryReaderRouteExtra(
              bookItem: bookItem,
              initialVolumeKey: targetVolumeKey,
              initialAssetPath: targetAssetPath,
              initialSectionId: targetSectionId,
              initialSectionIndex: targetSectionIndex,
              initialQuestionNumber: questionNumber,
              initialItemIndex: itemIndex,
              initialSubIndex: subIndex,
              navigationSessionId: sessionId,
              onFavoriteSaved: _loadFavorites,
            ),
          )
        : Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => LibraryReaderScreen(
                bookItem: bookItem,
                initialVolumeKey: targetVolumeKey,
                initialAssetPath: targetAssetPath,
                initialSectionId: targetSectionId,
                initialSectionIndex: targetSectionIndex,
                initialQuestionNumber: questionNumber,
                initialItemIndex: itemIndex,
                initialSubIndex: subIndex,
                navigationSessionId: sessionId,
                onFavoriteSaved: _loadFavorites,
              ),
            ),
          );
    navFuture.then((_) {
      if (!mounted) return;
      _loadFavorites();
      _loadLatestReadingPosition();
      _loadDeskBooks();
      _loadAllRibbons();
    });
  }

  void _openNotesScreen() {
    final router = GoRouter.maybeOf(context);

    void onSelectLibrary(
      LibraryBookItem book, {
      String? volumeKey,
      String? assetPath,
      String? sectionId,
      int? sectionIndex,
      int? itemIndex,
      int? subIndex,
      int? questionNumber,
    }) {
      if (router != null) {
        if (router.canPop()) router.pop();
      } else if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      if (!mounted) return;
      _openReader(
        context,
        book,
        volumeKey: volumeKey,
        assetPath: assetPath,
        sectionId: sectionId,
        sectionIndex: sectionIndex,
        itemIndex: itemIndex,
        subIndex: subIndex,
        questionNumber: questionNumber,
      );
    }

    final Future<Object?> navFuture = router != null
        ? router.push(
            AppRoutes.notes,
            extra: BibleNotesRouteExtra(
              initialCorpus: NotesCorpus.library,
              libraryCatalog: _catalog,
              onSelectFavorite: widget.onSelectBibleFavorite,
              onSelectComment: widget.onSelectBibleComment,
              onSelectLibraryAnnotation: onSelectLibrary,
              onFavoritesOrCommentsChanged: _loadFavorites,
            ),
          )
        : Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BibleNotesScreen(
                initialCorpus: NotesCorpus.library,
                libraryCatalog: _catalog,
                onSelectFavorite: widget.onSelectBibleFavorite,
                onSelectComment: widget.onSelectBibleComment,
                onSelectLibraryAnnotation: onSelectLibrary,
                onFavoritesOrCommentsChanged: _loadFavorites,
              ),
            ),
          );
    navFuture.then((_) {
      if (!mounted) return;
      _loadFavorites();
      _loadLatestReadingPosition();
      _loadDeskBooks();
      _loadAllRibbons();
    });
  }

  @override
  Widget build(BuildContext context) {
    return LibraryCatalogView(
      catalog: widget.catalog,
      latestReadingPosition: _latestReadingPosition,
      deskBooks: _deskBooks,
      readingPositionsByBook: _readingPositionsByBook,
      ribbonsByBook: _ribbonsByBook,
      onToggleDesk: _toggleDeskBook,
      topicsContent: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_featuredPassage != null) ...[
            LibraryThematicSparkCard(
              passage: _featuredPassage!,
              isBookmarked: _isPassageBookmarked(_featuredPassage!),
              onToggleBookmark: () =>
                  _toggleFeaturedBookmark(_featuredPassage!),
              onOpenTheme: (themeId) => _openThemeBrowser(themeId: themeId),
              onOpenReader: () => _openReaderForPassage(_featuredPassage!),
            ),
            const SizedBox(height: 20),
          ],
          LibraryThematicShelf(
            onOpenTheme: (themeId) => _openThemeBrowser(themeId: themeId),
          ),
        ],
      ),
      onOpenReader:
          (
            book, {
            volumeKey,
            assetPath,
            sectionId,
            sectionIndex,
            questionNumber,
            itemIndex,
            subIndex,
          }) => _openReader(
            context,
            book,
            volumeKey: volumeKey,
            assetPath: assetPath,
            sectionId: sectionId,
            sectionIndex: sectionIndex,
            questionNumber: questionNumber,
            itemIndex: itemIndex,
            subIndex: subIndex,
          ),
    );
  }
}
