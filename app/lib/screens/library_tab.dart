import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_models.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/screens/bible_notes_screen.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/thematic_quote_browser_screen.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';
import 'package:twelve_stars/widgets/easter_eggs/easter_egg_dialog.dart';
import 'package:twelve_stars/widgets/library/library_catalog_view.dart';
import 'package:twelve_stars/widgets/library/library_daily_folio_banner.dart';

class LibraryTabController {
  VoidCallback? _onOpenNotes;
  VoidCallback? _onOpenPassages;

  void openNotesScreen() {
    _onOpenNotes?.call();
  }

  void openPassagesScreen() {
    _onOpenPassages?.call();
  }

  /// Legacy alias for [openNotesScreen].
  void showSavedModalSheet() {
    openNotesScreen();
  }

  void attach({
    required VoidCallback onOpenNotes,
    VoidCallback? onOpenPassages,
  }) {
    _onOpenNotes = onOpenNotes;
    _onOpenPassages = onOpenPassages;
  }

  void detach() {
    _onOpenNotes = null;
    _onOpenPassages = null;
  }
}

class LibraryTab extends StatefulWidget {
  static DateTime? mockNow;

  final LibraryTabController? controller;
  final List<LibraryBookItem>? catalog;
  final ValueChanged<FavoritePassage>? onSelectBibleFavorite;
  final ValueChanged<UserComment>? onSelectBibleComment;
  final void Function(BibleBook book, int chapter, {int? verse, int? endVerse})?
  onNavigateToBible;

  const LibraryTab({
    super.key,
    this.controller,
    this.catalog,
    this.onSelectBibleFavorite,
    this.onSelectBibleComment,
    this.onNavigateToBible,
  });

  @override
  State<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends State<LibraryTab> {
  BookReadingPosition? _latestReadingPosition;
  Map<String, BookReadingPosition> _readingPositionsByBook = const {};
  List<LibraryDeskBook> _deskBooks = const [];
  int _deskLoadGeneration = 0;
  Map<String, List<LibraryRibbon>> _ribbonsByBook = const {};

  ThematicPassage? _featuredPassage;
  bool _isOpeningPassages = false;

  List<LibraryBookItem> get _catalog =>
      widget.catalog ?? LibraryHelper.getCatalog();

  @override
  void initState() {
    super.initState();
    widget.controller?.attach(
      onOpenNotes: _openNotesScreen,
      onOpenPassages: () => _openThemeBrowser(
        themeId: ThematicHelper.allPassagesStreamId,
        initialPassage: _featuredPassage,
      ),
    );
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
      widget.controller?.attach(
        onOpenNotes: _openNotesScreen,
        onOpenPassages: () => _openThemeBrowser(
          themeId: ThematicHelper.allPassagesStreamId,
          initialPassage: _featuredPassage,
        ),
      );
    }
  }

  @override
  void dispose() {
    widget.controller?.detach();
    super.dispose();
  }

  Future<void> _loadThematicPassages() async {
    try {
      final now = LibraryTab.mockNow ?? DateTime.now();
      final featured = await ThematicHelper.getDailyFeaturedPassage(now);
      if (mounted && featured != null) {
        setState(() {
          _featuredPassage = featured;
        });
      }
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

  void _openThemeBrowser({String? themeId, ThematicPassage? initialPassage}) {
    if (_isOpeningPassages) return;
    _isOpeningPassages = true;
    final effectiveThemeId = themeId ?? ThematicHelper.allPassagesStreamId;
    final router = GoRouter.maybeOf(context);
    final Future<Object?> navFuture = router != null
        ? router.push(
            AppRoutes.libraryThemePath(effectiveThemeId),
            extra: initialPassage != null
                ? ThematicBrowserRouteExtra(initialPassage: initialPassage)
                : null,
          )
        : Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ThematicQuoteBrowserScreen(
                initialThemeId: effectiveThemeId,
                initialPassage: initialPassage,
              ),
            ),
          );
    navFuture.whenComplete(() {
      _isOpeningPassages = false;
      if (!mounted) return;
      _loadLatestReadingPosition();
      _loadDeskBooks();
      _loadAllRibbons();
      _loadThematicPassages();
    });
  }

  Future<bool> _hasPassagesForBook(LibraryBookItem book) async {
    final count = await ThematicHelper.getPassageCountForBook(book);
    return count > 0;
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
    final webTarget = bookItem.resolveWebTarget(
      volumeKey: volumeKey,
      assetPath: assetPath,
    );
    if (webTarget != null) {
      if (!context.mounted) return;
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.push(
          AppRoutes.libraryWebPath(webTarget.url, title: webTarget.title),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                WebsiteViewerScreen(title: webTarget.title, url: webTarget.url),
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
              ),
            ),
          );
    navFuture.then((_) {
      if (!mounted) return;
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
              ),
            ),
          );
    navFuture.then((_) {
      if (!mounted) return;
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
      hasPassagesForBook: _hasPassagesForBook,
      onSwipeBookPassages: (book) =>
          _openThemeBrowser(themeId: ThematicHelper.bookStreamId(book.id)),
      header: _featuredPassage != null
          ? LibraryDailyFolioBanner(
              passage: _featuredPassage!,
              catalog: widget.catalog,
              onOpenPassages: () => _openThemeBrowser(
                themeId: ThematicHelper.allPassagesStreamId,
                initialPassage: _featuredPassage,
              ),
              onLongPress: () {
                final egg = EasterEggCatalog.byId(EasterEggId.tolleLege);
                final target = egg.bibleTarget;
                final romans = target != null
                    ? catholicBooksByAbbrev[target.bookAbbrev]
                    : null;
                final onNav = widget.onNavigateToBible;
                EasterEggDialog.trigger(
                  context,
                  egg,
                  actionLabel: (romans != null && onNav != null)
                      ? target!.label
                      : null,
                  onAction: (romans != null && onNav != null)
                      ? () => onNav(
                          romans,
                          target!.chapter,
                          verse: target.verse,
                          endVerse: target.endVerse,
                        )
                      : null,
                );
              },
            )
          : null,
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
