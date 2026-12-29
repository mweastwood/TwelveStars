import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/thematic_bookmark_helper.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/logic/user_settings_model.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/routing/web_url_sync.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';
import 'package:twelve_stars/widgets/library/library_book_detail_sheet.dart';
import 'package:twelve_stars/widgets/mouse_drag_scroll_configuration.dart';
import 'package:twelve_stars/widgets/saint_details_sheet.dart';
import 'package:twelve_stars/widgets/thematic_quote_card.dart';
import 'package:twelve_stars/widgets/thematic_theme_picker_sheet.dart';

class ThematicQuoteBrowserScreen extends StatefulWidget {
  final String? initialThemeId;
  final ThematicPassage? initialPassage;
  final bool embedded;

  /// Optional curated passages (for example, Sacred Scripture quotes on
  /// Confirmation) to interleave into the initial theme stream — or display
  /// exclusively when [curatedPassagesOnly] is `true`.
  final List<ThematicPassage>? curatedPassages;

  /// When `true`, displays only [curatedPassages] until the user switches to
  /// another stream in the theme picker.
  final bool curatedPassagesOnly;

  /// Optional title displayed in the header selector while viewing the initial
  /// curated stream.
  final String? customStreamTitle;

  /// Optional override for opening a [BiblePassageLink] from a Scripture card
  /// (defaults to navigating via [GoRouter] to [AppRoutes.biblePath]).
  final void Function(BiblePassageLink link)? onOpenBibleLink;

  const ThematicQuoteBrowserScreen({
    super.key,
    this.initialThemeId,
    this.initialPassage,
    this.embedded = false,
    this.curatedPassages,
    this.curatedPassagesOnly = false,
    this.customStreamTitle,
    this.onOpenBibleLink,
  });

  @override
  State<ThematicQuoteBrowserScreen> createState() =>
      _ThematicQuoteBrowserScreenState();
}

class _ThematicQuoteBrowserScreenState extends State<ThematicQuoteBrowserScreen>
    with UserSettingsStateMixin<ThematicQuoteBrowserScreen> {
  late String _selectedThemeId;
  late bool _isOnCuratedStream;
  late PageController _pageController;
  List<ThematicPassage> _passages = [];
  Map<String, int> _themeCounts = {};
  int? _totalPassageCount;
  int? _deskPassageCount;
  bool _isLoading = true;
  int _currentIndex = 0;
  List<LibraryBookmark> _bookmarks = [];
  List<UserComment> _comments = [];
  Set<String> _deskBookIds = const {};
  Map<String, BookReadingPosition> _readingPositionsByBook = const {};
  Map<String, List<LibraryRibbon>> _ribbonsByBook = const {};
  late double _fontSize;
  int _loadGeneration = 0;
  bool _hasPinnedInitialPassage = false;
  bool _isOpeningModal = false;
  final Set<String> _inFlightBookmarkKeys = <String>{};

  bool get _hasCuratedPassages =>
      widget.curatedPassages != null && widget.curatedPassages!.isNotEmpty;

  @override
  void onUserSettingsChanged(UserSettings settings) {
    final next = sanitizeReaderFontSize(settings.fontSize);
    if (_fontSize != next && mounted) {
      setState(() => _fontSize = next);
    }
  }

  late String _curatedThemeId;

  @override
  void initState() {
    super.initState();
    _selectedThemeId =
        widget.initialThemeId ?? ThematicHelper.allPassagesStreamId;
    _curatedThemeId = _selectedThemeId;
    _isOnCuratedStream = _hasCuratedPassages;
    _fontSize = sanitizeReaderFontSize(currentSettings.fontSize);
    _pageController = PageController();
    _loadPersistedFontSize();
    _loadThemeData();
  }

  @override
  void didUpdateWidget(covariant ThematicQuoteBrowserScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextTheme =
        widget.initialThemeId ?? ThematicHelper.allPassagesStreamId;
    final oldTheme =
        oldWidget.initialThemeId ?? ThematicHelper.allPassagesStreamId;
    final themeChanged = nextTheme != oldTheme && nextTheme != _selectedThemeId;
    final passageChanged =
        (widget.initialPassage == null) != (oldWidget.initialPassage == null) ||
        (widget.initialPassage != null &&
            oldWidget.initialPassage != null &&
            !_samePassage(widget.initialPassage!, oldWidget.initialPassage!));
    final curatedChanged =
        widget.curatedPassagesOnly != oldWidget.curatedPassagesOnly ||
        !_samePassageList(widget.curatedPassages, oldWidget.curatedPassages);
    if (themeChanged || passageChanged || curatedChanged) {
      _selectedThemeId = nextTheme;
      if (curatedChanged) {
        _curatedThemeId = nextTheme;
      }
      _isOnCuratedStream = _hasCuratedPassages;
      _hasPinnedInitialPassage = false;
      _loadThemeData(reshuffle: true, pinInitialPassage: true);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadPersistedFontSize() async {
    try {
      final settings = await ensureUserSettingsLoaded();
      final next = sanitizeReaderFontSize(settings.fontSize);
      if (mounted && _fontSize != next) {
        setState(() => _fontSize = next);
      }
    } catch (_) {}
  }

  Future<void> _loadUserState() async {
    try {
      final results = await Future.wait([
        BibleDatabaseHelper.db.getLibraryBookmarks(),
        BibleDatabaseHelper.db.getLibraryComments(),
        BibleDatabaseHelper.db.getLibraryDeskBooks(),
        BibleDatabaseHelper.db.getAllBookReadingPositions(),
        BibleDatabaseHelper.db.getAllLibraryRibbons(),
      ]);
      final bookmarks = results[0] as List<LibraryBookmark>;
      final comments = results[1] as List<UserComment>;
      final deskBooks = results[2] as List<LibraryDeskBook>;
      final positions = results[3] as List<BookReadingPosition>;
      final ribbons = results[4] as List<LibraryRibbon>;

      final deskIds = deskBooks.map((d) => d.bookId).toSet();
      final deskCount = await ThematicHelper.getPassageCountForDeskBooks(
        deskIds.toList(),
      );
      final ribbonsGrouped = <String, List<LibraryRibbon>>{};
      for (final r in ribbons) {
        ribbonsGrouped.putIfAbsent(r.bookId, () => []).add(r);
      }
      if (!mounted) return;
      setState(() {
        _bookmarks = bookmarks;
        _comments = comments;
        _deskBookIds = deskIds;
        _deskPassageCount = deskCount;
        _readingPositionsByBook = {for (final p in positions) p.bookId: p};
        _ribbonsByBook = ribbonsGrouped;
      });
    } catch (_) {}
  }

  bool _samePassage(ThematicPassage a, ThematicPassage b) {
    return a.bookId == b.bookId &&
        a.sectionId == b.sectionId &&
        a.itemIndex == b.itemIndex &&
        a.keyExcerpt == b.keyExcerpt &&
        a.primaryTheme == b.primaryTheme &&
        a.bibleLink == b.bibleLink;
  }

  bool _samePassageList(List<ThematicPassage>? a, List<ThematicPassage>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (!_samePassage(a[i], b[i])) return false;
    }
    return true;
  }

  String _bookmarkLockKey(ThematicPassage p) =>
      '${p.bookId}|${p.sectionId}|${p.itemIndex}';

  Future<void> _loadThemeData({
    bool reshuffle = true,
    bool pinInitialPassage = true,
  }) async {
    final generation = ++_loadGeneration;
    setState(() => _isLoading = true);
    final selectedStream = _selectedThemeId;

    List<LibraryBookmark> bookmarks = _bookmarks;
    List<UserComment> comments = _comments;
    Set<String> deskIds = _deskBookIds;
    Map<String, BookReadingPosition> positionsByBook = _readingPositionsByBook;
    Map<String, List<LibraryRibbon>> ribbonsByBook = _ribbonsByBook;

    try {
      final results = await Future.wait([
        BibleDatabaseHelper.db.getLibraryBookmarks(),
        BibleDatabaseHelper.db.getLibraryComments(),
        BibleDatabaseHelper.db.getLibraryDeskBooks(),
        BibleDatabaseHelper.db.getAllBookReadingPositions(),
        BibleDatabaseHelper.db.getAllLibraryRibbons(),
      ]);
      bookmarks = results[0] as List<LibraryBookmark>;
      comments = results[1] as List<UserComment>;
      final deskBooks = results[2] as List<LibraryDeskBook>;
      deskIds = deskBooks.map((d) => d.bookId).toSet();
      final positions = results[3] as List<BookReadingPosition>;
      positionsByBook = {for (final p in positions) p.bookId: p};
      final ribbons = results[4] as List<LibraryRibbon>;
      final grouped = <String, List<LibraryRibbon>>{};
      for (final r in ribbons) {
        grouped.putIfAbsent(r.bookId, () => []).add(r);
      }
      ribbonsByBook = grouped;
    } catch (_) {}

    final counts = await ThematicHelper.getThemeCounts();
    final totalCount = await ThematicHelper.getTotalPassageCount();
    final deskCount = await ThematicHelper.getPassageCountForDeskBooks(
      deskIds.toList(),
    );
    List<ThematicPassage> items;
    if (_isOnCuratedStream &&
        _hasCuratedPassages &&
        widget.curatedPassagesOnly) {
      items = List<ThematicPassage>.from(widget.curatedPassages!);
      if (reshuffle && !pinInitialPassage && items.length > 1) {
        items.shuffle(ThematicHelper.mockRandom);
      }
    } else {
      items = await ThematicHelper.getPassagesForStream(
        selectedStream,
        deskBookIds: deskIds.toList(),
        shuffle: reshuffle,
      );
      if (_isOnCuratedStream && _hasCuratedPassages) {
        final curated = List<ThematicPassage>.from(widget.curatedPassages!);
        if (reshuffle && !pinInitialPassage && curated.length > 1) {
          curated.shuffle(ThematicHelper.mockRandom);
        }
        items = ThematicHelper.interleavePassages(
          curated: curated,
          streamItems: items,
        );
      }
    }

    if (pinInitialPassage &&
        !_hasPinnedInitialPassage &&
        widget.initialPassage != null) {
      final pinned = widget.initialPassage!;
      items = [pinned, ...items.where((p) => !_samePassage(p, pinned))];
      _hasPinnedInitialPassage = true;
    }

    if (!mounted || generation != _loadGeneration) return;

    setState(() {
      _themeCounts = counts;
      _totalPassageCount = totalCount;
      _deskPassageCount = deskCount;
      _passages = items;
      _bookmarks = bookmarks;
      _comments = comments;
      _deskBookIds = deskIds;
      _readingPositionsByBook = positionsByBook;
      _ribbonsByBook = ribbonsByBook;
      _currentIndex = 0;
      _isLoading = false;
    });
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  void _syncThemeBrowserUrl(String themeId) {
    if (widget.embedded || !mounted) return;
    WebUrlSync.syncRouteLocation(
      context,
      AppRoutes.libraryThemePath(themeId),
      extra: ThematicBrowserRouteExtra(
        initialPassage: widget.initialPassage,
        curatedPassages: widget.curatedPassages,
        curatedPassagesOnly: widget.curatedPassagesOnly,
        customStreamTitle: widget.customStreamTitle,
        onOpenBibleLink: widget.onOpenBibleLink,
      ),
    );
  }

  void _selectTheme(String themeId) {
    if (themeId == ThematicHelper.curatedStreamId && _hasCuratedPassages) {
      if (_isOnCuratedStream) return;
      setState(() {
        _selectedThemeId = _curatedThemeId;
        _isOnCuratedStream = true;
      });
      _syncThemeBrowserUrl(_curatedThemeId);
      _loadThemeData(reshuffle: true, pinInitialPassage: true);
      return;
    }
    if (_selectedThemeId == themeId && !_isOnCuratedStream) return;
    setState(() {
      _selectedThemeId = themeId;
      _isOnCuratedStream = false;
    });
    _syncThemeBrowserUrl(themeId);
    _loadThemeData(reshuffle: true, pinInitialPassage: false);
  }

  Future<void> _toggleBookmark(ThematicPassage passage) async {
    final lockKey = _bookmarkLockKey(passage);
    if (!_inFlightBookmarkKeys.add(lockKey)) return;
    try {
      final result = await ThematicBookmarkHelper.togglePassageBookmark(
        passage: passage,
        currentBookmarks: _bookmarks,
      );
      if (!mounted) return;
      setState(() {
        _bookmarks = result.updatedBookmarks;
      });
      if (result.isNowBookmarked) {
        HapticFeedback.lightImpact();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.isNowBookmarked
                ? 'Saved to favorites'
                : 'Removed from favorites',
          ),
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (e) {
      debugPrint('Error toggling bookmark: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update favorite'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } finally {
      _inFlightBookmarkKeys.remove(lockKey);
    }
  }

  Future<void> _copyPassage(ThematicPassage passage) async {
    final text = ThematicBookmarkHelper.formatShareText(passage);
    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.selectionClick();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Passage copied to clipboard'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _openPassageNotesSheet(ThematicPassage passage) async {
    if (_isOpeningModal) return;
    _isOpeningModal = true;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (sheetCtx) => _PassageNotesSheet(
          passage: passage,
          initialComments: ThematicBookmarkHelper.commentsForPassage(
            passage,
            _comments,
          ),
          onCommentsUpdated: (allLibraryComments) {
            if (!mounted) return;
            setState(() => _comments = allLibraryComments);
          },
        ),
      );
    } finally {
      _isOpeningModal = false;
    }
  }

  Future<void> _openBookDetailSheet(ThematicPassage passage) async {
    if (_isOpeningModal) return;
    final target = ThematicBookmarkHelper.resolveReaderLaunchTarget(
      passage,
      fallbackIfMissing: true,
    );
    if (target == null) return;
    final bookItem = target.bookItem;
    final isOnDesk = _deskBookIds.contains(bookItem.id);
    final bookStreamId = ThematicHelper.bookStreamId(bookItem.id);

    _isOpeningModal = true;
    try {
      await LibraryBookDetailSheet.show(
        context,
        bookItem: bookItem,
        isOnDesk: isOnDesk,
        readingPosition: _readingPositionsByBook[bookItem.id],
        ribbons: _ribbonsByBook[bookItem.id] ?? const [],
        onToggleDesk: (addToDesk) async {
          if (addToDesk) {
            await BibleDatabaseHelper.db.addBookToDesk(bookItem.id);
            HapticFeedback.lightImpact();
          } else {
            await BibleDatabaseHelper.db.removeBookFromDesk(bookItem.id);
          }
          await _loadUserState();
          if (mounted &&
              _selectedThemeId == ThematicHelper.deskPassagesStreamId) {
            await _loadThemeData(reshuffle: false, pinInitialPassage: false);
          }
        },
        onSwipePassages: _selectedThemeId == bookStreamId
            ? null
            : () => _selectTheme(bookStreamId),
        onOpenReader: (book, {volumeKey, assetPath, sectionId, sectionIndex}) =>
            _pushReader(
              book,
              volumeKey: volumeKey,
              assetPath: assetPath,
              sectionId: sectionId,
              sectionIndex: sectionIndex,
            ),
      );
    } finally {
      _isOpeningModal = false;
    }
  }

  void _openBibleLink(BiblePassageLink link) {
    AppRoutes.openBiblePassageLink(
      context,
      link,
      onOpenBibleLink: widget.onOpenBibleLink,
    );
  }

  void _openReaderContext(ThematicPassage passage) {
    if (passage.bibleLink != null) {
      _openBibleLink(passage.bibleLink!);
      return;
    }
    final target = ThematicBookmarkHelper.resolveReaderLaunchTarget(
      passage,
      fallbackIfMissing: true,
    );
    if (target == null) return;
    _pushReader(
      target.bookItem,
      volumeKey: target.initialVolume?.volumeKey,
      assetPath:
          target.initialVolume?.assetPath ?? target.bookItem.defaultAssetPath,
      sectionId: target.initialSectionId,
      itemIndex: passage.itemIndex,
      questionNumber: target.initialQuestionNumber,
      highlightText: passage.keyExcerpt.isNotEmpty ? passage.keyExcerpt : null,
    );
  }

  void _pushReader(
    LibraryBookItem matchedBook, {
    String? volumeKey,
    String? assetPath,
    String? sectionId,
    int? sectionIndex,
    int? itemIndex,
    int? questionNumber,
    String? highlightText,
  }) {
    final webTarget = matchedBook.resolveWebTarget(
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

    final router = GoRouter.maybeOf(context);
    final sessionId = DateTime.now().millisecondsSinceEpoch.toString();
    final Future<Object?> navFuture = router != null
        ? router.push(
            AppRoutes.libraryBookPath(
              matchedBook.id,
              volumeKey: volumeKey,
              sectionId: sectionId,
              questionNumber: questionNumber,
              itemIndex: itemIndex,
            ),
            extra: LibraryReaderRouteExtra(
              bookItem: matchedBook,
              initialVolumeKey: volumeKey,
              initialAssetPath: assetPath ?? matchedBook.defaultAssetPath,
              initialSectionId: sectionId,
              initialSectionIndex: sectionIndex,
              initialItemIndex: itemIndex,
              initialQuestionNumber: questionNumber,
              initialHighlightText: highlightText,
              navigationSessionId: sessionId,
            ),
          )
        : Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => LibraryReaderScreen(
                bookItem: matchedBook,
                initialVolumeKey: volumeKey,
                initialAssetPath: assetPath ?? matchedBook.defaultAssetPath,
                initialSectionId: sectionId,
                initialSectionIndex: sectionIndex,
                initialItemIndex: itemIndex,
                initialQuestionNumber: questionNumber,
                initialHighlightText: highlightText,
                navigationSessionId: sessionId,
              ),
            ),
          );
    navFuture.then((_) async {
      if (!mounted) return;
      final prevDesk = Set<String>.from(_deskBookIds);
      await _loadUserState();
      if (mounted &&
          _selectedThemeId == ThematicHelper.deskPassagesStreamId &&
          !setEquals(prevDesk, _deskBookIds)) {
        await _loadThemeData(reshuffle: false, pinInitialPassage: false);
      }
    });
  }

  Future<void> _showSaintSheet(String saintId) async {
    if (_isOpeningModal) return;
    _isOpeningModal = true;
    try {
      final saint = await SaintDatabase.getSaintById(saintId);
      if (saint != null && mounted) {
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          builder: (ctx) => SaintDetailsSheet(saint: saint),
        );
      }
    } catch (_) {
    } finally {
      _isOpeningModal = false;
    }
  }

  int? _curatedStreamPassageCount() {
    if (!_hasCuratedPassages) return null;
    final curatedCount = widget.curatedPassages!.length;
    if (widget.curatedPassagesOnly) return curatedCount;
    final baseTheme =
        widget.initialThemeId ?? ThematicHelper.allPassagesStreamId;
    final int? baseCount;
    if (baseTheme == ThematicHelper.allPassagesStreamId) {
      baseCount = _totalPassageCount;
    } else if (baseTheme == ThematicHelper.deskPassagesStreamId) {
      baseCount = _deskPassageCount;
    } else {
      baseCount = _themeCounts[baseTheme];
    }
    if (baseCount != null) return curatedCount + baseCount;
    return _isOnCuratedStream ? _passages.length : curatedCount;
  }

  Future<void> _showThemePickerSheet() async {
    if (_isOpeningModal) return;
    _isOpeningModal = true;
    try {
      final curatedTitle = _hasCuratedPassages
          ? (widget.customStreamTitle ??
                ThematicHelper.getStreamTitle(
                  widget.initialThemeId ?? ThematicHelper.allPassagesStreamId,
                ))
          : null;
      await ThematicThemePickerSheet.show(
        context,
        selectedThemeId: _isOnCuratedStream
            ? ThematicHelper.curatedStreamId
            : _selectedThemeId,
        themeCounts: _themeCounts,
        totalPassageCount: _totalPassageCount,
        deskPassageCount: _deskPassageCount,
        deskBookCount: _deskBookIds.length,
        curatedStreamTitle: curatedTitle,
        curatedStreamSubtitle: widget.curatedPassagesOnly
            ? 'Curated Sacred Scripture passages with direct Bible links'
            : 'Interleaved Sacred Scripture & Church Fathers',
        curatedStreamCount: _curatedStreamPassageCount(),
        onThemeSelected: _selectTheme,
      );
    } finally {
      _isOpeningModal = false;
    }
  }

  Widget _buildThemeSelectorButton(ThemeData theme, String streamTitle) {
    return InkWell(
      key: const Key('thematic_stream_selector'),
      borderRadius: BorderRadius.circular(20),
      onTap: _showThemePickerSheet,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                streamTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down,
              size: 20,
              color: theme.colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCounterPill(ThemeData theme) {
    if (_isLoading || _passages.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      key: const Key('thematic_counter_pill'),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Text(
        '${_currentIndex + 1} / ${_passages.length}',
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final streamTitle =
        (_isOnCuratedStream &&
            widget.customStreamTitle != null &&
            widget.customStreamTitle!.isNotEmpty)
        ? widget.customStreamTitle!
        : ThematicHelper.getStreamTitle(_selectedThemeId);
    final headerBg = isDark
        ? theme.colorScheme.surface
        : const Color(0xFFFBF8F1);

    final bodyContent = _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _passages.isEmpty
        ? _buildEmptyState(theme)
        : MouseDragScrollConfiguration(
            child: PageView.builder(
              controller: _pageController,
              scrollDirection: Axis.vertical,
              itemCount: _passages.length,
              onPageChanged: (idx) {
                setState(() => _currentIndex = idx);
              },
              itemBuilder: (context, index) {
                final passage = _passages[index];
                final isScripture = passage.isScripturePassage;
                final target = isScripture
                    ? null
                    : ThematicBookmarkHelper.resolveReaderLaunchTarget(
                        passage,
                        fallbackIfMissing: true,
                      );
                final resolvedBook = target?.bookItem;
                final isBookmarked = isScripture
                    ? false
                    : ThematicBookmarkHelper.isPassageBookmarked(
                        passage,
                        _bookmarks,
                      );
                final passageComments = isScripture
                    ? const <UserComment>[]
                    : ThematicBookmarkHelper.commentsForPassage(
                        passage,
                        _comments,
                      );
                final isOnDesk =
                    resolvedBook != null &&
                    _deskBookIds.contains(resolvedBook.id);
                final progress = _passages.length > 1
                    ? (index + 1) / _passages.length
                    : null;

                return ThematicQuoteCard(
                  passage: passage,
                  resolvedBook: resolvedBook,
                  isBookmarked: isBookmarked,
                  isOnDesk: isOnDesk,
                  noteCount: passageComments.length,
                  fontSize: _fontSize,
                  progressFraction: progress,
                  onToggleBookmark: () {
                    if (!isScripture) {
                      _toggleBookmark(passage);
                    }
                  },
                  onOpenReaderContext: () => _openReaderContext(passage),
                  onShowSaintDetails: isScripture ? null : _showSaintSheet,
                  onOpenBookSheet: isScripture
                      ? null
                      : () => _openBookDetailSheet(passage),
                  onOpenNotes: isScripture
                      ? null
                      : () => _openPassageNotesSheet(passage),
                  onShare: () => _copyPassage(passage),
                  onSelectTheme: _selectTheme,
                );
              },
            ),
          );

    if (widget.embedded) {
      return ColoredBox(
        color: headerBg,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _buildThemeSelectorButton(theme, streamTitle),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildCounterPill(theme),
                  IconButton(
                    tooltip: 'Reshuffle Passages',
                    icon: const Icon(Icons.shuffle_rounded),
                    onPressed: () => _loadThemeData(
                      reshuffle: true,
                      pinInitialPassage: false,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: bodyContent),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: headerBg,
      appBar: AppBar(
        backgroundColor: headerBg,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        title: _buildThemeSelectorButton(theme, streamTitle),
        actions: [
          Center(child: _buildCounterPill(theme)),
          IconButton(
            tooltip: 'Reshuffle Passages',
            icon: const Icon(Icons.shuffle_rounded),
            onPressed: () =>
                _loadThemeData(reshuffle: true, pinInitialPassage: false),
          ),
        ],
      ),
      body: SafeArea(top: false, child: bodyContent),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    final isDeskEmpty = _selectedThemeId == ThematicHelper.deskPassagesStreamId;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isDeskEmpty
                  ? Icons.auto_stories_rounded
                  : Icons.format_quote_rounded,
              size: 64,
              color: theme.colorScheme.outlineVariant,
            ),
            const SizedBox(height: 16),
            Text(
              isDeskEmpty
                  ? 'No Passages on Your Desk Yet'
                  : 'No Passages Available for this Theme',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              isDeskEmpty
                  ? 'Tap any book on your Library shelves and choose Add to Desk to build a personal stream here.'
                  : 'Try choosing another spiritual theme or browsing All Passages across the library.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _showThemePickerSheet,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: const Text('Change Theme'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dedicated StatefulWidget for the Passage Notes modal sheet so its
/// [TextEditingController] lives for the full route exit animation and is
/// disposed safely in [State.dispose].
class _PassageNotesSheet extends StatefulWidget {
  final ThematicPassage passage;
  final List<UserComment> initialComments;
  final ValueChanged<List<UserComment>> onCommentsUpdated;

  const _PassageNotesSheet({
    required this.passage,
    required this.initialComments,
    required this.onCommentsUpdated,
  });

  @override
  State<_PassageNotesSheet> createState() => _PassageNotesSheetState();
}

class _PassageNotesSheetState extends State<_PassageNotesSheet> {
  final TextEditingController _controller = TextEditingController();
  late List<UserComment> _passageComments;
  bool _isSaving = false;
  final Set<int> _deletingIds = <int>{};
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _passageComments = List<UserComment>.from(widget.initialComments);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSaving) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final updatedAll = await ThematicBookmarkHelper.savePassageComment(
        passage: widget.passage,
        commentText: text,
      );
      widget.onCommentsUpdated(updatedAll);
      if (!mounted) return;
      _controller.clear();
      setState(() {
        _passageComments = ThematicBookmarkHelper.commentsForPassage(
          widget.passage,
          updatedAll,
        );
      });
      HapticFeedback.lightImpact();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not save note. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteNote(int commentId) async {
    if (!_deletingIds.add(commentId)) return;
    setState(() => _errorMessage = null);
    try {
      await BibleDatabaseHelper.db.deleteComment(commentId);
      final updatedAll = await BibleDatabaseHelper.db.getLibraryComments();
      widget.onCommentsUpdated(updatedAll);
      if (!mounted) return;
      setState(() {
        _passageComments = ThematicBookmarkHelper.commentsForPassage(
          widget.passage,
          updatedAll,
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not delete note. Please try again.';
      });
    } finally {
      _deletingIds.remove(commentId);
      if (mounted) {
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Icon(Icons.edit_note_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Passage Notes',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  tooltip: 'Close',
                  onPressed: () {
                    if (ModalRoute.of(context)?.isCurrent ?? false) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ],
            ),
            Text(
              widget.passage.sectionTitle.isNotEmpty
                  ? '${widget.passage.bookTitle} · ${widget.passage.sectionTitle}'
                  : widget.passage.bookTitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            if (_errorMessage != null) ...[
              Text(
                _errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_passageComments.isNotEmpty) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _passageComments.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final c = _passageComments[i];
                    final isDeleting = _deletingIds.contains(c.id);
                    return Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              c.commentText,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete note',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: theme.colorScheme.error,
                            ),
                            onPressed: isDeleting
                                ? null
                                : () => _deleteNote(c.id),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              key: const Key('passage_note_text_field'),
              controller: _controller,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Write a personal reflection or note…',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('passage_note_save_button'),
              onPressed: _isSaving ? null : _saveNote,
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text('Save Note'),
            ),
          ],
        ),
      ),
    );
  }
}
