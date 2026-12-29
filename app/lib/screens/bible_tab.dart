import 'dart:async';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:twelve_stars/logic/bible_citation_parser.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/bible_translation_info.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_models.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/reader/bible_reader_adapter.dart';
import 'package:twelve_stars/logic/reader/paged_scroll_controller_pool.dart';
import 'package:twelve_stars/logic/reader/reader_node_id.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/routing/web_url_sync.dart';
import 'package:twelve_stars/screens/bible_notes_screen.dart';
import 'package:twelve_stars/widgets/bible_chapter_view.dart';
import 'package:twelve_stars/widgets/bible_translation_selector_card.dart';
import 'package:twelve_stars/widgets/bible_translation_selector_dialog.dart';
import 'package:twelve_stars/widgets/collapsible_selector_bar.dart';
import 'package:twelve_stars/widgets/easter_eggs/easter_egg_dialog.dart';
import 'package:twelve_stars/widgets/reader/bible_bottom_navigation_panel.dart';
import 'package:twelve_stars/widgets/reader/bible_ribbons_widget.dart';

class BibleChapterRef {
  final BibleBook book;
  final int chapter;

  const BibleChapterRef({required this.book, required this.chapter});
}

/// Static canonical list of all 1,334 Catholic Bible chapters across 73 books.
final List<BibleChapterRef> canonicalBibleChapters = List.unmodifiable([
  for (final book in catholicBooks)
    for (int c = 1; c <= book.chaptersCount; c++)
      BibleChapterRef(book: book, chapter: c),
]);

final Map<String, int> _canonicalChapterIndexMap = Map.unmodifiable({
  for (int i = 0; i < canonicalBibleChapters.length; i++)
    '${canonicalBibleChapters[i].book.bookNumber}:${canonicalBibleChapters[i].chapter}':
        i,
});

/// Returns the 0-based canonical page index for the given [bookNumber] and [chapterNum],
/// or -1 if the chapter does not exist in the Catholic canon.
int getCanonicalChapterIndex(int bookNumber, int chapterNum) =>
    _canonicalChapterIndexMap['$bookNumber:$chapterNum'] ?? -1;

class BibleTab extends StatefulWidget {
  final List<BibleVerse>? initialVerses;
  final double fontSize;
  final BibleDeepLinkTarget? initialTarget;
  final bool persistReadingPosition;
  final VoidCallback? onBackStateChanged;
  final ValueChanged<DateTime>? onOpenMissalDate;

  const BibleTab({
    super.key,
    this.initialVerses,
    this.fontSize = 16.0,
    this.initialTarget,
    this.persistReadingPosition = true,
    this.onBackStateChanged,
    this.onOpenMissalDate,
  });

  @override
  BibleTabState createState() => BibleTabState();
}

class BibleTabState extends State<BibleTab>
    with TickerProviderStateMixin, UserSettingsStateMixin<BibleTab> {
  List<BibleChapterRef> get _allChapters => canonicalBibleChapters;
  late PageController _pageController;
  int _currentPageIndex = 0;
  late final ValueNotifier<int> _currentPageIndexNotifier;
  final ValueNotifier<int> _clearSelectionRevision = ValueNotifier<int>(0);

  // Bottom Peeking Panel Animation
  late AnimationController _panelController;
  late Animation<double> _panelHeightAnimation;
  bool _isPanelExpanded = false;

  // Selected book for the chapter picker grid
  late BibleBook _selectedBookForPicker;
  late final ValueNotifier<BibleBook> _selectedBookForPickerNotifier;

  @visibleForTesting
  BibleBook get selectedBookForPicker => _selectedBookForPicker;

  // TabController inside bottom sheet
  late TabController _sheetTabController;

  UserSettings? _settings;
  String _primaryTranslation = 'CPDV';
  String _compareTranslation = 'none';
  BibleNumberingSystem _numberingSystem = BibleNumberingSystem.vulgate;
  List<BibleRibbonBookmark>? _bibleRibbons;
  bool _isSelectingVerses = false;
  bool _showTranslationSelectors = false;

  bool get isPanelExpanded => _isPanelExpanded;
  bool get isSelectingVerses => _isSelectingVerses;
  bool get _isPanelOpenOrOpening =>
      _isPanelExpanded ||
      (_panelController.value > 0.0 &&
          _panelController.status != AnimationStatus.reverse);
  bool get canHandleBackPress => _isPanelOpenOrOpening || _isSelectingVerses;
  bool get showTranslationSelectors => _showTranslationSelectors;

  /// Consumes a single system Back press if the book/chapter picker is open or
  /// verse selection is active. Returns `true` if handled.
  bool handleBackPress() {
    if (_isPanelOpenOrOpening) {
      _collapsePanel();
      return true;
    }
    if (_isSelectingVerses) {
      setState(() => _isSelectingVerses = false);
      _clearSelectionRevision.value++;
      widget.onBackStateChanged?.call();
      return true;
    }
    return false;
  }

  late final CollapsibleSelectorController _translationSelectorController;
  late final CurvedAnimation _panelHeightCurvedAnimation;

  static const double _kTranslationSelectorTopSpacerHeight = 72.0;
  static const int _maxCachedControllers = 10;
  late final PagedScrollControllerPool _scrollControllerPool =
      PagedScrollControllerPool(
        maxCachedControllers: _maxCachedControllers,
        activePageIndex: () => _currentPageIndex,
      );

  @visibleForTesting
  Map<int, ScrollController> get chapterScrollControllers =>
      _scrollControllerPool.cachedControllers;

  ScrollController? get _currentChapterScrollController {
    return _scrollControllerPool[_currentPageIndex];
  }

  // Navigation target for favorite scrolling/highlighting
  int? _targetBookNumber;
  int? _targetChapter;
  int? _scrollToVerse;
  int? _highlightStartVerse;
  int? _highlightEndVerse;
  String? _navigationSessionId;
  bool _hasExplicitNavigation = false;

  @override
  void dispose() {
    _translationSelectorController.dispose();
    _scrollControllerPool.dispose();
    _currentPageIndexNotifier.dispose();
    _clearSelectionRevision.dispose();
    _selectedBookForPickerNotifier.dispose();
    _panelHeightCurvedAnimation.dispose();
    _panelController.dispose();
    _pageController.dispose();
    _sheetTabController.dispose();
    super.dispose();
  }

  @override
  void onUserSettingsChanged(UserSettings settings) {
    final showSelectorsChanged =
        _showTranslationSelectors != settings.showBibleTranslationSelectors;
    final translationChanged =
        _primaryTranslation != settings.primaryBibleTranslation ||
        _compareTranslation != settings.compareBibleTranslation;
    final numberingChanged = _numberingSystem != settings.bibleNumberingSystem;
    final ribbonsChanged = !listEquals(_bibleRibbons, settings.bibleRibbons);
    _settings = settings;
    if (showSelectorsChanged ||
        translationChanged ||
        numberingChanged ||
        ribbonsChanged) {
      final clearedSelection = translationChanged && _isSelectingVerses;
      setState(() {
        _primaryTranslation = settings.primaryBibleTranslation;
        _compareTranslation = settings.compareBibleTranslation;
        _numberingSystem = settings.bibleNumberingSystem;
        if (clearedSelection) {
          _isSelectingVerses = false;
        }
        _bibleRibbons = settings.bibleRibbons != null
            ? List<BibleRibbonBookmark>.from(settings.bibleRibbons!)
            : null;
        if (showSelectorsChanged) {
          _showTranslationSelectors = settings.showBibleTranslationSelectors;
          _translationSelectorController.syncExpanded(
            _showTranslationSelectors,
          );
        }
      });
      if (clearedSelection) {
        widget.onBackStateChanged?.call();
      }
      if (translationChanged || ribbonsChanged) {
        _prefetchSurroundingChapters(_currentPageIndex);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    final initialTarget = widget.initialTarget;
    final initialPageIndex = initialTarget != null
        ? getCanonicalChapterIndex(
            initialTarget.book.bookNumber,
            initialTarget.chapter,
          )
        : -1;
    if (initialPageIndex != -1 && initialTarget != null) {
      _currentPageIndex = initialPageIndex;
      _selectedBookForPicker = initialTarget.book;
      _hasExplicitNavigation = true;
      if (initialTarget.verse != null) {
        final effectiveEnd =
            (initialTarget.endVerse != null &&
                initialTarget.endVerse! >= initialTarget.verse!)
            ? initialTarget.endVerse
            : initialTarget.verse;
        _targetBookNumber = initialTarget.book.bookNumber;
        _targetChapter = initialTarget.chapter;
        _scrollToVerse = initialTarget.verse;
        _highlightStartVerse = initialTarget.verse;
        _highlightEndVerse = effectiveEnd;
        _navigationSessionId = DateTime.now().millisecondsSinceEpoch.toString();
      }
    } else {
      _selectedBookForPicker = catholicBooks.first;
    }

    _currentPageIndexNotifier = ValueNotifier<int>(_currentPageIndex);
    _selectedBookForPickerNotifier = ValueNotifier<BibleBook>(
      _selectedBookForPicker,
    );
    _translationSelectorController = CollapsibleSelectorController(
      vsync: this,
      topSpacerHeight: _kTranslationSelectorTopSpacerHeight,
      activeScrollController: () => _currentChapterScrollController,
      initiallyExpanded: _showTranslationSelectors,
    );

    _pageController = PageController(initialPage: _currentPageIndex);

    // Panel controller
    _panelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _panelHeightCurvedAnimation = CurvedAnimation(
      parent: _panelController,
      curve: Curves.easeInOutCubic,
    );

    _panelHeightAnimation = Tween<double>(
      begin: 72.0, // collapsed peeking height
      end: 500.0, // expanded picker height
    ).animate(_panelHeightCurvedAnimation);

    _sheetTabController = TabController(length: 2, vsync: this);
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await ensureUserSettingsLoaded();
      if (mounted) {
        final targetIndex = getCanonicalChapterIndex(
          settings.lastBibleBookNumber,
          settings.lastBibleChapter,
        );
        final initialIndex = targetIndex != -1 ? targetIndex : 0;
        if (!_hasExplicitNavigation &&
            _targetBookNumber == null &&
            _currentPageIndex != initialIndex) {
          if (_pageController.hasClients) {
            _pageController.jumpToPage(initialIndex);
          } else {
            _pageController.dispose();
            _pageController = PageController(initialPage: initialIndex);
          }
          _currentPageIndex = initialIndex;
          _selectedBookForPicker = _allChapters[initialIndex].book;
          _selectedBookForPickerNotifier.value = _selectedBookForPicker;
          _currentPageIndexNotifier.value = initialIndex;
        }

        setState(() {
          _settings = settings;
          _primaryTranslation = settings.primaryBibleTranslation;
          _compareTranslation = settings.compareBibleTranslation;
          _numberingSystem = settings.bibleNumberingSystem;
          _bibleRibbons = settings.bibleRibbons != null
              ? List<BibleRibbonBookmark>.from(settings.bibleRibbons!)
              : null;
          _showTranslationSelectors = settings.showBibleTranslationSelectors;
          _translationSelectorController.syncExpanded(
            _showTranslationSelectors,
          );
        });
        _prefetchSurroundingChapters(_currentPageIndex);
      }
    } catch (_) {}
  }

  void _prefetchSurroundingChapters(int centerIndex) {
    if (widget.initialVerses != null || _allChapters.isEmpty) return;
    final indicesToPrefetch = <int>{
      if (centerIndex > 0) centerIndex - 1,
      if (centerIndex + 1 < _allChapters.length) centerIndex + 1,
    };
    final ribbons = _bibleRibbons;
    if (ribbons != null) {
      for (final bookmark in ribbons) {
        final idx = getCanonicalChapterIndex(
          bookmark.bookNumber,
          bookmark.chapter,
        );
        if (idx != -1 && idx != centerIndex) {
          indicesToPrefetch.add(idx);
        }
      }
    }
    final rev = BibleChapterView.annotationsRevision.value;
    final primary = _primaryTranslation;
    final compare = _compareTranslation;
    for (final idx in indicesToPrefetch) {
      final ref = _allChapters[idx];
      unawaited(
        BibleReaderAdapter(bibleBook: ref.book).prefetchChapterData(
          ref.chapter,
          primaryTranslation: primary,
          compareTranslation: compare,
          annotationsRevision: rev,
        ),
      );
    }
  }

  void _saveReadingPosition(int index) {
    if (!widget.persistReadingPosition) return;
    if (index >= 0 && index < _allChapters.length) {
      final ref = _allChapters[index];
      _settings?.lastBibleBookNumber = ref.book.bookNumber;
      _settings?.lastBibleChapter = ref.chapter;
      UserSettingsController.instance.mutate((s) {
        s.lastBibleBookNumber = ref.book.bookNumber;
        s.lastBibleChapter = ref.chapter;
      });
    }
  }

  void _syncSelectedBookToCurrentChapter() {
    if (_allChapters.isNotEmpty && _currentPageIndex < _allChapters.length) {
      final currentBook = _allChapters[_currentPageIndex].book;
      _selectedBookForPicker = currentBook;
      _selectedBookForPickerNotifier.value = currentBook;
    }
  }

  void _togglePanel() {
    _syncSelectedBookToCurrentChapter();
    setState(() {
      _isPanelExpanded = !_isPanelExpanded;
      if (_isPanelExpanded) {
        _panelController.forward();
      } else {
        _panelController.reverse();
      }
    });
    widget.onBackStateChanged?.call();
  }

  void _collapsePanel() {
    if (_isPanelExpanded || _panelController.value > 0.0) {
      final wasHandling = _isPanelOpenOrOpening;
      _syncSelectedBookToCurrentChapter();
      setState(() {
        _isPanelExpanded = false;
        _panelController.reverse();
      });
      if (wasHandling) {
        widget.onBackStateChanged?.call();
      }
    }
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    final wasHandling = _isPanelOpenOrOpening;
    if (!_isPanelExpanded && _panelController.value == 0.0) {
      _syncSelectedBookToCurrentChapter();
    }
    _panelController.value -= details.primaryDelta! / (500.0 - 72.0);
    if (wasHandling != _isPanelOpenOrOpening) {
      widget.onBackStateChanged?.call();
    }
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    final wasHandling = _isPanelOpenOrOpening;
    final double velocity = details.primaryVelocity ?? 0.0;
    if (velocity < -100.0) {
      _panelController.animateTo(1.0, curve: Curves.easeOutCubic);
      setState(() => _isPanelExpanded = true);
    } else if (velocity > 100.0) {
      _syncSelectedBookToCurrentChapter();
      _panelController.animateTo(0.0, curve: Curves.easeOutCubic);
      setState(() => _isPanelExpanded = false);
    } else {
      if (_panelController.value > 0.5) {
        _panelController.animateTo(1.0, curve: Curves.easeOutCubic);
        setState(() => _isPanelExpanded = true);
      } else {
        _syncSelectedBookToCurrentChapter();
        _panelController.animateTo(0.0, curve: Curves.easeOutCubic);
        setState(() => _isPanelExpanded = false);
      }
    }
    if (wasHandling != _isPanelOpenOrOpening) {
      widget.onBackStateChanged?.call();
    }
  }

  Widget _buildTranslationSelectors(ThemeData theme) {
    return CollapsibleSelectorBar(
      animation: _translationSelectorController.animation,
      padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 4.0),
      child: BibleTranslationSelectorCard(
        primaryCode: _primaryTranslation,
        compareCode: _compareTranslation == 'none' ? null : _compareTranslation,
        onOpenSelector: (target) => _showTranslationSelectorDialog(target),
        onSwap: () {
          if (_compareTranslation != 'none') {
            final nextPrimary = _compareTranslation;
            final nextCompare = _primaryTranslation;
            final clearedSelection = _isSelectingVerses;
            setState(() {
              _primaryTranslation = nextPrimary;
              _compareTranslation = nextCompare;
              if (clearedSelection) _isSelectingVerses = false;
            });
            if (clearedSelection) widget.onBackStateChanged?.call();
            UserSettingsController.instance.mutate((s) {
              s.primaryBibleTranslation = nextPrimary;
              s.compareBibleTranslation = nextCompare;
            });
          }
        },
        onClearCompare: () {
          final clearedSelection = _isSelectingVerses;
          setState(() {
            _compareTranslation = 'none';
            if (clearedSelection) _isSelectingVerses = false;
          });
          if (clearedSelection) widget.onBackStateChanged?.call();
          UserSettingsController.instance.mutate((s) {
            s.compareBibleTranslation = 'none';
          });
        },
      ),
    );
  }

  Future<void> _showTranslationSelectorDialog(
    BibleTranslationTarget target,
  ) async {
    final currentBookNumber =
        _allChapters.isNotEmpty && _currentPageIndex < _allChapters.length
        ? _allChapters[_currentPageIndex].book.bookNumber
        : null;
    await BibleTranslationSelectorDialog.show(
      context,
      currentPrimaryCode: _primaryTranslation,
      currentCompareCode: _compareTranslation == 'none'
          ? null
          : _compareTranslation,
      initialTarget: target,
      currentBookNumber: currentBookNumber,
      onPrimarySelected: (newPrimary) async {
        final nextCompare = _compareTranslation == newPrimary
            ? 'none'
            : _compareTranslation;
        final clearedSelection =
            _isSelectingVerses &&
            (_primaryTranslation != newPrimary ||
                _compareTranslation != nextCompare);
        setState(() {
          _primaryTranslation = newPrimary;
          _compareTranslation = nextCompare;
          if (clearedSelection) _isSelectingVerses = false;
        });
        if (clearedSelection) widget.onBackStateChanged?.call();
        await UserSettingsController.instance.mutate((s) {
          s.primaryBibleTranslation = newPrimary;
          s.compareBibleTranslation = nextCompare;
        });
      },
      onCompareSelected: (newCompare) async {
        final nextCompare = newCompare ?? 'none';
        var nextPrimary = _primaryTranslation;
        if (_primaryTranslation == newCompare) {
          final options = BibleTranslationInfo.allTranslations
              .map((t) => t.code)
              .toList();
          nextPrimary = options.firstWhere((o) => o != newCompare);
        }
        final clearedSelection =
            _isSelectingVerses &&
            (_primaryTranslation != nextPrimary ||
                _compareTranslation != nextCompare);
        setState(() {
          _primaryTranslation = nextPrimary;
          _compareTranslation = nextCompare;
          if (clearedSelection) _isSelectingVerses = false;
        });
        if (clearedSelection) widget.onBackStateChanged?.call();
        await UserSettingsController.instance.mutate((s) {
          s.primaryBibleTranslation = nextPrimary;
          s.compareBibleTranslation = nextCompare;
        });
      },
    );
  }

  void toggleTranslationSelectors() {
    final nextShow = _translationSelectorController.toggle();
    setState(() {
      _showTranslationSelectors = nextShow;
    });
    UserSettingsController.instance.mutate((s) {
      s.showBibleTranslationSelectors = nextShow;
    });
  }

  String? _lastSelfSyncedTargetKey;

  static String _bibleTargetSyncKey(
    int bookNumber,
    int chapter,
    int? verse,
    int? endVerse,
  ) => '$bookNumber:$chapter:${verse ?? ''}:${endVerse ?? ''}';

  void _syncBibleBrowserUrl(BibleChapterRef ref) {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final router = GoRouter.maybeOf(context);
    if (router != null &&
        !router.routeInformationProvider.value.uri.path.startsWith(
          AppRoutes.bible,
        )) {
      return;
    }
    final isTargetedChapter =
        _targetBookNumber == ref.book.bookNumber &&
        _targetChapter == ref.chapter;
    final int? verse = isTargetedChapter ? _highlightStartVerse : null;
    final int? endVerse =
        (isTargetedChapter &&
            verse != null &&
            _highlightEndVerse != null &&
            _highlightEndVerse! > verse)
        ? _highlightEndVerse
        : null;
    final targetPath = AppRoutes.biblePath(
      bookSlug: AppRoutes.bookSlug(ref.book),
      chapter: ref.chapter,
      verse: verse,
      endVerse: endVerse,
    );
    if (router != null &&
        router.routeInformationProvider.value.uri.toString() != targetPath) {
      _lastSelfSyncedTargetKey = _bibleTargetSyncKey(
        ref.book.bookNumber,
        ref.chapter,
        verse,
        endVerse,
      );
    }
    WebUrlSync.syncTabLocation(context, targetPath);
  }

  void _jumpToPageAndSync(int pageIndex) {
    _hasExplicitNavigation = true;
    final book = _allChapters[pageIndex].book;
    _selectedBookForPicker = book;
    _selectedBookForPickerNotifier.value = book;
    final previousPageIndex = _currentPageIndex;
    final hadClients = _pageController.hasClients;
    if (hadClients) {
      _pageController.jumpToPage(pageIndex);
    } else {
      _pageController.dispose();
      _pageController = PageController(initialPage: pageIndex);
    }
    if (_currentPageIndex == previousPageIndex) {
      _currentPageIndex = pageIndex;
      _currentPageIndexNotifier.value = pageIndex;
      if (_isSelectingVerses && pageIndex != previousPageIndex) {
        setState(() => _isSelectingVerses = false);
        widget.onBackStateChanged?.call();
      }
      _saveReadingPosition(pageIndex);
      _prefetchSurroundingChapters(pageIndex);
      if (!hadClients || pageIndex == previousPageIndex) {
        _syncBibleBrowserUrl(_allChapters[pageIndex]);
      }
    }
  }

  void navigateToChapter(
    BibleBook book,
    int chapterNum, {
    int? verse,
    int? endVerse,
    bool fromRouterEcho = false,
  }) => _navigateToChapter(
    book,
    chapterNum,
    verse: verse,
    endVerse: endVerse,
    fromRouterEcho: fromRouterEcho,
  );

  void _navigateToChapter(
    BibleBook book,
    int chapterNum, {
    int? verse,
    int? endVerse,
    bool fromRouterEcho = false,
  }) {
    final normalizedEnd =
        (verse != null && endVerse != null && endVerse > verse)
        ? endVerse
        : null;
    final targetKey = _bibleTargetSyncKey(
      book.bookNumber,
      chapterNum,
      verse,
      normalizedEnd,
    );
    if (fromRouterEcho && _lastSelfSyncedTargetKey == targetKey) {
      _lastSelfSyncedTargetKey = null;
      return;
    }
    if (!fromRouterEcho) {
      _lastSelfSyncedTargetKey = null;
    }

    final pageIndex = getCanonicalChapterIndex(book.bookNumber, chapterNum);
    if (pageIndex != -1) {
      final effectiveEnd =
          (verse != null && endVerse != null && endVerse >= verse)
          ? endVerse
          : verse;
      final isExactEcho =
          pageIndex == _currentPageIndex &&
          ((verse == null &&
                  _targetBookNumber == null &&
                  _highlightStartVerse == null) ||
              (verse != null &&
                  _targetBookNumber == book.bookNumber &&
                  _targetChapter == chapterNum &&
                  _highlightStartVerse == verse &&
                  _highlightEndVerse == effectiveEnd));
      if (isExactEcho) {
        return;
      }

      if (verse != null) {
        setState(() {
          _targetBookNumber = book.bookNumber;
          _targetChapter = chapterNum;
          _scrollToVerse = verse;
          _highlightStartVerse = verse;
          _highlightEndVerse = effectiveEnd;
          _navigationSessionId = DateTime.now().millisecondsSinceEpoch
              .toString();
        });
      } else if (_targetBookNumber != null) {
        setState(() {
          _targetBookNumber = null;
          _targetChapter = null;
          _scrollToVerse = null;
          _highlightStartVerse = null;
          _highlightEndVerse = null;
          _navigationSessionId = null;
        });
      }
      _jumpToPageAndSync(pageIndex);
      _collapsePanel();
    }
  }

  void navigateToFavorite(FavoritePassage fav) {
    final pageIndex = getCanonicalChapterIndex(fav.bookNumber, fav.chapter);
    if (pageIndex != -1) {
      setState(() {
        _targetBookNumber = fav.bookNumber;
        _targetChapter = fav.chapter;
        _scrollToVerse = fav.startVerse;
        _highlightStartVerse = fav.startVerse;
        _highlightEndVerse = fav.endVerse;
        _navigationSessionId = DateTime.now().millisecondsSinceEpoch.toString();
      });
      _jumpToPageAndSync(pageIndex);
      _collapsePanel();
    }
  }

  void navigateToComment(UserComment comment) {
    final verseNum = ReaderNodeId.parseBibleVerseNumber(comment.nodeId);
    final book =
        catholicBooksByAbbrev[comment.documentId.toUpperCase()] ??
        catholicBooks.first;
    final pageIndex = getCanonicalChapterIndex(
      book.bookNumber,
      comment.sectionIndex,
    );
    if (pageIndex != -1) {
      setState(() {
        _targetBookNumber = book.bookNumber;
        _targetChapter = comment.sectionIndex;
        _scrollToVerse = verseNum;
        _highlightStartVerse = verseNum;
        _highlightEndVerse = verseNum;
        _navigationSessionId = DateTime.now().millisecondsSinceEpoch.toString();
      });
      _jumpToPageAndSync(pageIndex);
      _collapsePanel();
    }
  }

  /// Parses a user scripture reference query (e.g., "Psalm 23", "Psalm 23:1",
  /// "Psalm 10", "Numbers 17:16") and resolves it to canonical Vulgate
  /// `(book, chapter, verse)` coordinates according to [numberingSystem]
  /// (defaults to the active [_numberingSystem]).
  ({BibleBook book, int chapter, int? verse})? resolveReferenceQuery(
    String query, {
    BibleNumberingSystem? numberingSystem,
  }) {
    final effectiveSystem = numberingSystem ?? _numberingSystem;
    final segments = BibleCitationParser.parse(query.trim());
    final citation = segments
        .where((s) => s.isCitation)
        .map((s) => s.citation!)
        .firstOrNull;
    if (citation == null) return null;
    final book = catholicBooksByNumber[citation.bookNumber];
    if (book == null) return null;
    final resolved = BibleVerseResolver.resolveReferenceToVulgate(
      bookNumber: book.bookNumber,
      chapter: citation.chapter,
      verse: citation.verse,
      numberingSystem: effectiveSystem,
    );
    if (resolved.chapter < 1 || resolved.chapter > book.chaptersCount) {
      return null;
    }
    return (book: book, chapter: resolved.chapter, verse: resolved.verse);
  }

  /// Navigates to a user scripture reference query under the active numbering system.
  bool navigateToReference(String query) {
    final target = resolveReferenceQuery(query);
    if (target == null) return false;
    final pageIndex = getCanonicalChapterIndex(
      target.book.bookNumber,
      target.chapter,
    );
    if (pageIndex == -1) return false;
    setState(() {
      _targetBookNumber = target.book.bookNumber;
      _targetChapter = target.chapter;
      _scrollToVerse = target.verse;
      _highlightStartVerse = target.verse;
      _highlightEndVerse = target.verse;
      _navigationSessionId = DateTime.now().millisecondsSinceEpoch.toString();
    });
    _jumpToPageAndSync(pageIndex);
    _collapsePanel();
    return true;
  }

  void openNotesScreen() {
    final currentRef =
        _allChapters.isNotEmpty && _currentPageIndex < _allChapters.length
        ? _allChapters[_currentPageIndex]
        : null;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        AppRoutes.notes,
        extra: BibleNotesRouteExtra(
          initialCorpus: NotesCorpus.bible,
          currentBook: currentRef?.book,
          currentChapter: currentRef?.chapter,
          onSelectFavorite: (fav) {
            if (router.canPop()) {
              router.pop();
            }
            navigateToFavorite(fav);
          },
          onSelectComment: (comment) {
            if (router.canPop()) {
              router.pop();
            }
            navigateToComment(comment);
          },
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BibleNotesScreen(
            initialCorpus: NotesCorpus.bible,
            currentBook: currentRef?.book,
            currentChapter: currentRef?.chapter,
            onSelectFavorite: (fav) {
              Navigator.pop(context);
              navigateToFavorite(fav);
            },
            onSelectComment: (comment) {
              Navigator.pop(context);
              navigateToComment(comment);
            },
          ),
        ),
      );
    }
  }

  void _onRibbonTap(int index, BibleRibbonBookmark? bookmark) {
    if (bookmark != null) {
      final book =
          catholicBooksByNumber[bookmark.bookNumber] ?? catholicBooks.first;
      _navigateToChapter(book, bookmark.chapter);
    } else {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Long press this ribbon to bookmark the current chapter',
          ),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  bool _isMutatingRibbon = false;

  Future<void> _onRibbonLongPress(int index) async {
    if (_isMutatingRibbon ||
        _currentPageIndex < 0 ||
        _currentPageIndex >= _allChapters.length) {
      return;
    }
    _isMutatingRibbon = true;
    try {
      final currentRef = _allChapters[_currentPageIndex];
      if (_settings?.hapticsEnabled ?? true) {
        HapticFeedback.mediumImpact();
      }

      bool wasRemoved = false;
      await UserSettingsController.instance.mutate((s) {
        final updatedRibbons = List<BibleRibbonBookmark>.from(
          s.bibleRibbons ?? [],
        );
        final alreadyOnCurrent = updatedRibbons.any(
          (b) =>
              b.ribbonIndex == index &&
              b.bookNumber == currentRef.book.bookNumber &&
              b.chapter == currentRef.chapter,
        );
        if (alreadyOnCurrent) {
          updatedRibbons.removeWhere((b) => b.ribbonIndex == index);
          wasRemoved = true;
        } else {
          final newBookmark = BibleRibbonBookmark(
            ribbonIndex: index,
            bookNumber: currentRef.book.bookNumber,
            chapter: currentRef.chapter,
          );
          updatedRibbons.removeWhere((b) => b.ribbonIndex == index);
          updatedRibbons.removeWhere(
            (b) =>
                b.bookNumber == currentRef.book.bookNumber &&
                b.chapter == currentRef.chapter,
          );
          updatedRibbons.add(newBookmark);
        }
        updatedRibbons.sort((a, b) => a.ribbonIndex.compareTo(b.ribbonIndex));
        s.bibleRibbons = updatedRibbons;
      });

      if (wasRemoved && mounted) {
        final name =
            (index >= 0 && index < BibleRibbonsWidget.ribbonNames.length)
            ? BibleRibbonsWidget.ribbonNames[index]
            : 'Ribbon ${index + 1}';
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Removed $name'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      _isMutatingRibbon = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // If initialVerses is provided (e.g. for testing), render a static scrollable view
    if (widget.initialVerses != null) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Genesis 1',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Catholic Public Domain Version (CPDV)',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontStyle: FontStyle.italic,
                color: theme.colorScheme.outline,
              ),
            ),
            const Divider(height: 24),
            ...widget.initialVerses!.map((verse) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    SizedBox(
                      width: 28,
                      child: Text(
                        '${verse.verseNumber}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        verse.verseText,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontSize: widget.fontSize == 16.0
                              ? null
                              : widget.fontSize,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          // 1. Main PageView containing the chapters
          PageView.builder(
            controller: _pageController,
            itemCount: _allChapters.length,
            onPageChanged: (index) {
              _hasExplicitNavigation = true;
              final ref = _allChapters[index];
              final book = ref.book;
              _currentPageIndex = index;
              _selectedBookForPicker = book;
              _selectedBookForPickerNotifier.value = book;
              _currentPageIndexNotifier.value = index;
              final movedOffTarget =
                  _targetBookNumber != null &&
                  (_targetBookNumber != book.bookNumber ||
                      _targetChapter != ref.chapter);
              if (_isSelectingVerses || movedOffTarget) {
                final hadSelection = _isSelectingVerses;
                setState(() {
                  if (_isSelectingVerses) _isSelectingVerses = false;
                  if (movedOffTarget) {
                    _targetBookNumber = null;
                    _targetChapter = null;
                    _scrollToVerse = null;
                    _highlightStartVerse = null;
                    _highlightEndVerse = null;
                    _navigationSessionId = null;
                  }
                });
                if (hadSelection) {
                  widget.onBackStateChanged?.call();
                }
              }
              _saveReadingPosition(index);
              _prefetchSurroundingChapters(index);
              _syncBibleBrowserUrl(ref);
            },
            itemBuilder: (context, index) {
              final ref = _allChapters[index];
              final isTarget =
                  _targetBookNumber == ref.book.bookNumber &&
                  _targetChapter == ref.chapter;
              final scrollController = _scrollControllerPool.getController(
                index,
              );
              return BibleChapterView(
                book: ref.book,
                chapter: ref.chapter,
                primaryTranslation: _primaryTranslation,
                compareTranslation: _compareTranslation,
                numberingSystem: _numberingSystem,
                fontSize: widget.fontSize,
                translationSelectorAnimation:
                    _translationSelectorController.animation,
                scrollController: scrollController,
                scrollToVerse: isTarget ? _scrollToVerse : null,
                highlightStartVerse: isTarget ? _highlightStartVerse : null,
                highlightEndVerse: isTarget ? _highlightEndVerse : null,
                navigationSessionId: isTarget ? _navigationSessionId : null,
                bookmarks: _bibleRibbons,
                pageIndex: index,
                activePageListenable: _currentPageIndexNotifier,
                keepAliveListenable: _scrollControllerPool.keepAliveRevision,
                isKeptAlive: () => _scrollControllerPool.isKeptAlive(index),
                onScrollControllerMounted: () =>
                    _scrollControllerPool.onControllerMounted(scrollController),
                onScrollControllerUnmounted: () => _scrollControllerPool
                    .onControllerUnmounted(scrollController),
                clearSelectionListenable: _clearSelectionRevision,
                onOpenMissalDate: widget.onOpenMissalDate,
                onSelectionChanged: (isSelecting) {
                  if (index == _currentPageIndex &&
                      _isSelectingVerses != isSelecting) {
                    setState(() => _isSelectingVerses = isSelecting);
                    widget.onBackStateChanged?.call();
                  }
                },
              );
            },
          ),

          // 2. Ribbons Bookmark Overlay
          Positioned(
            top: 0,
            right: 0,
            child: BibleRibbonsWidget(
              bookmarks: _bibleRibbons,
              onRibbonTap: _onRibbonTap,
              onRibbonLongPress: _onRibbonLongPress,
              numberingSystem: _numberingSystem,
            ),
          ),

          // 3. Floating Translation Selector
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _buildTranslationSelectors(theme),
          ),

          // 3. Backdrop Barrier to collapse sheet on tap
          if (_isPanelExpanded)
            Positioned.fill(
              child: GestureDetector(
                onTap: _collapsePanel,
                child: Container(color: Colors.black26),
              ),
            ),

          // 4. Persistent Peeking Bottom Panel
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ListenableBuilder(
              listenable: Listenable.merge([
                _currentPageIndexNotifier,
                _selectedBookForPickerNotifier,
              ]),
              builder: (context, _) {
                final currentRef =
                    _allChapters[_currentPageIndexNotifier.value];
                return BibleBottomNavigationPanel(
                  panelHeightAnimation: _panelHeightAnimation,
                  isPanelExpanded: _isPanelExpanded,
                  currentBook: currentRef.book,
                  currentChapter: currentRef.chapter,
                  numberingSystem: _numberingSystem,
                  sheetTabController: _sheetTabController,
                  selectedBookForPicker: _selectedBookForPickerNotifier.value,
                  onBookSelectedForPicker: (book) {
                    _selectedBookForPicker = book;
                    _selectedBookForPickerNotifier.value = book;
                  },
                  onChapterSelected: _navigateToChapter,
                  onTogglePanel: _togglePanel,
                  onVerticalDragUpdate: _onVerticalDragUpdate,
                  onVerticalDragEnd: _onVerticalDragEnd,
                  onHeaderLongPress: () {
                    final egg = EasterEggCatalog.byId(
                      EasterEggId.shortestVerse,
                    );
                    final target = egg.bibleTarget;
                    final john = target != null
                        ? catholicBooksByAbbrev[target.bookAbbrev]
                        : null;
                    EasterEggDialog.trigger(
                      context,
                      egg,
                      actionLabel: john != null ? target!.label : null,
                      onAction: john != null
                          ? () => navigateToChapter(
                              john,
                              target!.chapter,
                              verse: target.verse,
                              endVerse: target.endVerse,
                            )
                          : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
