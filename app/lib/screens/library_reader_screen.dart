import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/catalog/library_annotation_resolver.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/reader/library_reader_adapter.dart';
import 'package:twelve_stars/logic/reader/reader_models.dart';
import 'package:twelve_stars/logic/reader/reader_selection_controller.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/logic/user_settings_model.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/routing/web_url_sync.dart';
import 'package:twelve_stars/screens/bible_notes_screen.dart';
import 'package:twelve_stars/screens/search_screen.dart';
import 'package:twelve_stars/widgets/library/library_reader_modals.dart';
import 'package:twelve_stars/widgets/reader/library_edition_selector_bar.dart';
import 'package:twelve_stars/widgets/reader/library_ribbons_widget.dart';
import 'package:twelve_stars/widgets/reader/library_search_results_view.dart';
import 'package:twelve_stars/widgets/reader/reader_section_navigation_bar.dart';

class LibraryReaderScreen extends StatefulWidget {
  final LibraryBookItem bookItem;
  final String? initialAssetPath;
  final String? initialVolumeKey;
  final String? initialSectionId;
  final int? initialSectionIndex;
  final int? initialQuestionNumber;
  final int? initialItemIndex;
  final int? initialSubIndex;
  final String? initialHighlightText;
  final String? navigationSessionId;
  final VoidCallback? onFavoriteSaved;

  const LibraryReaderScreen({
    super.key,
    required this.bookItem,
    this.initialAssetPath,
    this.initialVolumeKey,
    this.initialSectionId,
    this.initialSectionIndex,
    this.initialQuestionNumber,
    this.initialItemIndex,
    this.initialSubIndex,
    this.initialHighlightText,
    this.navigationSessionId,
    this.onFavoriteSaved,
  });

  @override
  State<LibraryReaderScreen> createState() => _LibraryReaderScreenState();
}

class _LibraryReaderScreenState extends State<LibraryReaderScreen>
    with UserSettingsStateMixin<LibraryReaderScreen> {
  late String _currentAssetPath;
  String? _currentVolumeKey;
  late LibraryReaderAdapter _adapter;
  final ReaderSelectionController _selectionController =
      ReaderSelectionController();

  bool _isLoading = true;
  String? _error;
  ParsedBookData? _bookData;

  late PageController _pageController;
  final Set<PageController> _pendingDisposeControllers = {};
  int _currentSectionIndex = 0;
  double _fontSize = kDefaultReaderFontSize;
  final Map<int, Map<int, GlobalKey>> _sectionQuestionKeys = {};
  final Map<int, Map<int, GlobalKey>> _sectionItemKeys = {};
  int _loadGeneration = 0;
  int _commentsLoadGeneration = 0;
  int _bookmarksLoadGeneration = 0;
  int _ribbonsLoadGeneration = 0;
  bool _isMutatingRibbon = false;
  bool _isOpeningNotesSheet = false;

  List<UserComment> _comments = [];
  List<ReaderBookmark> _bookmarks = [];
  List<LibraryRibbon> _ribbons = const [];

  bool _isSearching = false;
  String _searchQuery = '';
  List<BookSearchResult> _searchResults = [];
  final TextEditingController _searchController = TextEditingController();

  String? get _defaultVolumeKey =>
      (widget.bookItem.isSeries &&
          widget.bookItem.volumes != null &&
          widget.bookItem.volumes!.isNotEmpty)
      ? widget.bookItem.volumes!.first.volumeKey
      : null;

  void _scheduleDisposeController(PageController controller) {
    _pendingDisposeControllers.add(controller);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pendingDisposeControllers.remove(controller)) {
        controller.dispose();
      }
    });
  }

  @override
  void onUserSettingsChanged(UserSettings settings) {
    final nextFontSize = sanitizeReaderFontSize(settings.fontSize);
    if (_fontSize != nextFontSize && mounted) {
      setState(() => _fontSize = nextFontSize);
    }
  }

  Future<void> _loadPersistedFontSize() async {
    try {
      final settings = await ensureUserSettingsLoaded();
      final nextFontSize = sanitizeReaderFontSize(settings.fontSize);
      if (mounted && _fontSize != nextFontSize) {
        setState(() => _fontSize = nextFontSize);
      }
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _fontSize = sanitizeReaderFontSize(currentSettings.fontSize);
    _loadPersistedFontSize();
    _currentSectionIndex = widget.initialSectionIndex ?? 0;
    _pageController = PageController(initialPage: _currentSectionIndex);

    final resolved = LibraryReaderAdapter.resolveInitialSource(
      widget.bookItem,
      initialVolumeKey: widget.initialVolumeKey,
      initialAssetPath: widget.initialAssetPath,
    );
    _currentVolumeKey = resolved.volumeKey;
    if (resolved.assetPath == null || resolved.assetPath!.isEmpty) {
      _currentAssetPath = '';
      _adapter = LibraryReaderAdapter(
        bookItem: widget.bookItem,
        assetPath: '',
        volumeKey: _currentVolumeKey,
      );
      _isLoading = false;
      _error = 'No reader content available for this title.';
      return;
    }

    _currentAssetPath = resolved.assetPath!;
    _adapter = LibraryReaderAdapter(
      bookItem: widget.bookItem,
      assetPath: _currentAssetPath,
      volumeKey: _currentVolumeKey,
    );

    _loadComments();
    _loadBookmarks();
    _loadRibbons();
    _loadBookData(
      isInitialLoad: true,
      initialSectionIndex: _currentSectionIndex,
    );
  }

  @override
  void dispose() {
    _selectionController.dispose();
    _pageController.dispose();
    for (final controller in _pendingDisposeControllers) {
      controller.dispose();
    }
    _pendingDisposeControllers.clear();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(LibraryReaderScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.navigationSessionId != oldWidget.navigationSessionId &&
        !_isLoading &&
        _bookData != null) {
      _scrollToAndHighlightTarget();
    }
  }

  Future<void> _loadComments() async {
    final generation = ++_commentsLoadGeneration;
    final adapter = _adapter;
    final comments = await adapter.loadUserComments();
    if (!mounted ||
        generation != _commentsLoadGeneration ||
        !identical(adapter, _adapter)) {
      return;
    }
    setState(() => _comments = comments);
  }

  Future<void> _loadBookmarks() async {
    final generation = ++_bookmarksLoadGeneration;
    final adapter = _adapter;
    try {
      final bookmarks = await adapter.loadBookmarks();
      if (!mounted ||
          generation != _bookmarksLoadGeneration ||
          !identical(adapter, _adapter)) {
        return;
      }
      setState(() => _bookmarks = bookmarks);
    } catch (_) {}
  }

  Future<void> _loadRibbons() async {
    final generation = ++_ribbonsLoadGeneration;
    final ribbons = await _adapter.loadRibbons();
    if (!mounted || generation != _ribbonsLoadGeneration) return;
    setState(() => _ribbons = ribbons);
  }

  void _populateKeys(ParsedBookData? data, int sectionIndex) {
    if (data == null ||
        sectionIndex < 0 ||
        sectionIndex >= data.sections.length ||
        (_sectionItemKeys.containsKey(sectionIndex) &&
            _sectionQuestionKeys.containsKey(sectionIndex))) {
      return;
    }
    final sec = data.sections[sectionIndex];
    final segmented = LibraryPassageSegmenter.segmentSection(sec);
    final itemKeys = <int, GlobalKey>{};
    final questionKeys = <int, GlobalKey>{};
    for (final row in segmented.rows) {
      final key = GlobalKey();
      itemKeys[row.displayIndex] = key;
      if (row.kind == LibraryDisplayRowKind.qa &&
          row.sourceItem.questionNumber != null) {
        questionKeys.putIfAbsent(row.sourceItem.questionNumber!, () => key);
      }
    }
    _sectionItemKeys[sectionIndex] = itemKeys;
    _sectionQuestionKeys[sectionIndex] = questionKeys;
  }

  void _highlightAndScrollTo({
    int? itemIndex,
    int? subIndex,
    int? questionNumber,
    String? highlightText,
    String? navigationSessionId,
  }) {
    final hasValidSection =
        _bookData != null &&
        _currentSectionIndex >= 0 &&
        _currentSectionIndex < _bookData!.sections.length;

    ({int start, int end})? highlightRange;
    if (hasValidSection) {
      final segmented = LibraryPassageSegmenter.segmentSection(
        _bookData!.sections[_currentSectionIndex],
      );
      highlightRange = segmented.resolveHighlightRange(
        itemIndex: itemIndex,
        subIndex: subIndex,
        questionNumber: questionNumber,
        highlightText: highlightText,
      );
    } else if (itemIndex != null) {
      highlightRange = (start: itemIndex, end: itemIndex);
    }

    if (highlightRange == null && questionNumber == null) return;

    final startIdx = highlightRange?.start;
    final endIdx = highlightRange?.end;

    setState(() {
      _selectionController.activateTemporaryHighlight(
        start: startIdx,
        end: endIdx,
        navigationSessionId: navigationSessionId,
        onExpired: () {
          if (mounted) setState(() {});
        },
      );
    });

    _selectionController.scrollToKeyPostFrame(() {
      final itemKeys = _sectionItemKeys[_currentSectionIndex];
      if (startIdx != null &&
          itemKeys != null &&
          itemKeys.containsKey(startIdx)) {
        return itemKeys[startIdx];
      }
      final questionKeys = _sectionQuestionKeys[_currentSectionIndex];
      if (questionNumber != null &&
          questionKeys != null &&
          questionKeys.containsKey(questionNumber)) {
        return questionKeys[questionNumber];
      }
      return null;
    }, alignment: 0.1);
  }

  void _scrollToAndHighlightTarget() {
    final hasTarget =
        widget.initialItemIndex != null ||
        widget.initialQuestionNumber != null ||
        (widget.initialHighlightText != null &&
            widget.initialHighlightText!.trim().isNotEmpty);
    if (!_selectionController.shouldProcessTarget(
      hasTarget: hasTarget,
      navigationSessionId: widget.navigationSessionId,
    )) {
      return;
    }

    _highlightAndScrollTo(
      itemIndex: widget.initialItemIndex,
      subIndex: widget.initialSubIndex,
      questionNumber: widget.initialQuestionNumber,
      highlightText: widget.initialHighlightText,
      navigationSessionId: widget.navigationSessionId,
    );
  }

  Future<void> _saveReadingPosition(int sectionIndex) async {
    if (_bookData == null ||
        sectionIndex < 0 ||
        sectionIndex >= _bookData!.sections.length) {
      return;
    }
    await _adapter.saveReadingPosition(
      sectionIndex: sectionIndex,
      sectionId: _bookData!.sections[sectionIndex].id,
    );
  }

  void _syncLibraryBrowserUrl({String? sectionId}) {
    if (!mounted) return;
    final sections = _bookData?.sections;
    final resolvedSectionId =
        sectionId ??
        ((sections != null &&
                _currentSectionIndex >= 0 &&
                _currentSectionIndex < sections.length)
            ? sections[_currentSectionIndex].id
            : null);
    WebUrlSync.syncRouteLocation(
      context,
      AppRoutes.libraryBookPath(
        widget.bookItem.id,
        volumeKey: widget.bookItem.isSeries ? _currentVolumeKey : null,
        sectionId: resolvedSectionId,
      ),
      extra: LibraryReaderRouteExtra(
        bookItem: widget.bookItem,
        initialAssetPath: _currentAssetPath.isNotEmpty
            ? _currentAssetPath
            : widget.initialAssetPath,
        initialVolumeKey: _currentVolumeKey,
        initialSectionId: resolvedSectionId,
        initialSectionIndex: _currentSectionIndex,
        initialQuestionNumber: widget.initialQuestionNumber,
        initialItemIndex: widget.initialItemIndex,
        initialSubIndex: widget.initialSubIndex,
        initialHighlightText: widget.initialHighlightText,
        navigationSessionId: widget.navigationSessionId,
        onFavoriteSaved: widget.onFavoriteSaved,
      ),
    );
  }

  Future<void> _loadBookData({
    bool isInitialLoad = false,
    bool syncUrlAfterLoad = false,
    int initialSectionIndex = 0,
    String? targetSectionId,
    int? targetQuestionNumber,
    int? targetItemIndex,
    int? targetSubIndex,
    String? targetHighlightText,
  }) async {
    final generation = ++_loadGeneration;
    setState(() {
      _isLoading = true;
      _error = null;
      _sectionQuestionKeys.clear();
      _sectionItemKeys.clear();
      _selectionController.clear();
    });

    try {
      BookReadingPosition? savedPos;
      final hasInitialHighlightText =
          widget.initialHighlightText != null &&
          widget.initialHighlightText!.trim().isNotEmpty;
      if (isInitialLoad &&
          widget.initialSectionIndex == null &&
          widget.initialSectionId == null &&
          widget.initialQuestionNumber == null &&
          widget.initialItemIndex == null &&
          !hasInitialHighlightText) {
        savedPos = await _adapter.getReadingPosition();
        if (!mounted || generation != _loadGeneration) return;
      }

      if (isInitialLoad &&
          savedPos != null &&
          widget.bookItem.isSeries &&
          widget.initialVolumeKey == null &&
          widget.initialAssetPath == null &&
          savedPos.volumeKey != null) {
        final matchingVol = widget.bookItem.volumes?.firstWhere(
          (v) => v.volumeKey == savedPos!.volumeKey,
          orElse: () => widget.bookItem.volumes!.first,
        );
        if (matchingVol != null) {
          _currentVolumeKey = matchingVol.volumeKey;
          _currentAssetPath = matchingVol.assetPath;
          _adapter = LibraryReaderAdapter(
            bookItem: widget.bookItem,
            assetPath: _currentAssetPath,
            volumeKey: _currentVolumeKey,
          );
          _loadComments();
          _loadBookmarks();
        }
      }

      final data = await _adapter.loadBookData();
      if (!mounted || generation != _loadGeneration) return;

      final resolvedIndex = isInitialLoad
          ? LibraryReaderAdapter.resolveInitialSectionIndex(
              data,
              bookItem: widget.bookItem,
              currentVolumeKey: _currentVolumeKey,
              initialSectionId: widget.initialSectionId,
              initialSectionIndex: widget.initialSectionIndex,
              initialQuestionNumber: widget.initialQuestionNumber,
              savedPos: savedPos,
              fallbackIndex: initialSectionIndex,
            )
          : LibraryReaderAdapter.resolveInitialSectionIndex(
              data,
              bookItem: widget.bookItem,
              currentVolumeKey: _currentVolumeKey,
              initialSectionId: targetSectionId,
              initialSectionIndex: initialSectionIndex,
              initialQuestionNumber: targetQuestionNumber,
              fallbackIndex: initialSectionIndex,
            );

      final oldController = _pageController;
      final newController = PageController(initialPage: resolvedIndex);
      setState(() {
        _pageController = newController;
        _bookData = data;
        _currentSectionIndex = resolvedIndex;
        _populateKeys(data, resolvedIndex);
        _isLoading = false;
      });
      _scheduleDisposeController(oldController);

      _saveReadingPosition(resolvedIndex);
      if (syncUrlAfterLoad) {
        _syncLibraryBrowserUrl();
      }
      if (targetItemIndex != null ||
          targetQuestionNumber != null ||
          (targetHighlightText != null &&
              targetHighlightText.trim().isNotEmpty)) {
        _highlightAndScrollTo(
          itemIndex: targetItemIndex,
          subIndex: targetSubIndex,
          questionNumber: targetQuestionNumber,
          highlightText: targetHighlightText,
          navigationSessionId:
              'volswitch_${DateTime.now().microsecondsSinceEpoch}',
        );
      } else if (isInitialLoad) {
        _scrollToAndHighlightTarget();
      }
    } catch (e) {
      if (mounted && generation == _loadGeneration) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  void _switchVolume(
    BaltimoreVolume vol, {
    int initialSectionIndex = 0,
    String? targetSectionId,
    int? targetQuestionNumber,
    int? targetItemIndex,
    int? targetSubIndex,
    String? targetHighlightText,
  }) {
    if (_currentVolumeKey == vol.volumeKey) {
      ++_loadGeneration;
      int resolvedIndex = initialSectionIndex;
      if (_bookData != null && _bookData!.sections.isNotEmpty) {
        resolvedIndex = LibraryReaderAdapter.resolveInitialSectionIndex(
          _bookData!,
          bookItem: widget.bookItem,
          currentVolumeKey: _currentVolumeKey,
          initialSectionId: targetSectionId,
          initialSectionIndex: initialSectionIndex,
          initialQuestionNumber: targetQuestionNumber,
          fallbackIndex: initialSectionIndex,
        );
      }
      if (_currentSectionIndex != resolvedIndex) {
        _jumpToSection(resolvedIndex);
      } else {
        setState(
          () => _selectionController.clear(clearTemporaryHighlight: true),
        );
      }
      if (targetItemIndex != null ||
          targetQuestionNumber != null ||
          (targetHighlightText != null &&
              targetHighlightText.trim().isNotEmpty)) {
        _populateKeys(_bookData, resolvedIndex);
        _highlightAndScrollTo(
          itemIndex: targetItemIndex,
          subIndex: targetSubIndex,
          questionNumber: targetQuestionNumber,
          highlightText: targetHighlightText,
          navigationSessionId:
              'crossref_${DateTime.now().microsecondsSinceEpoch}',
        );
      }
      return;
    }
    setState(() {
      _currentVolumeKey = vol.volumeKey;
      _currentAssetPath = vol.assetPath;
      _adapter = LibraryReaderAdapter(
        bookItem: widget.bookItem,
        assetPath: _currentAssetPath,
        volumeKey: _currentVolumeKey,
      );
      _selectionController.clear(clearTemporaryHighlight: true);
    });
    _loadComments();
    _loadBookmarks();
    _loadBookData(
      syncUrlAfterLoad: true,
      initialSectionIndex: initialSectionIndex,
      targetSectionId: targetSectionId,
      targetQuestionNumber: targetQuestionNumber,
      targetItemIndex: targetItemIndex,
      targetSubIndex: targetSubIndex,
      targetHighlightText: targetHighlightText,
    );
  }

  void _onRibbonTap(int ribbonIndex, LibraryRibbon? ribbon) {
    if (ribbon == null) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Long press this ribbon to bookmark the current section',
          ),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (widget.bookItem.isSeries) {
      final targetVolKey =
          (ribbon.volumeKey != null && ribbon.volumeKey!.isNotEmpty)
          ? ribbon.volumeKey
          : _defaultVolumeKey;
      if (targetVolKey != null && targetVolKey != _currentVolumeKey) {
        BaltimoreVolume? matchingVol;
        final volumes = widget.bookItem.volumes;
        if (volumes != null) {
          for (final v in volumes) {
            if (v.volumeKey == targetVolKey) {
              matchingVol = v;
              break;
            }
          }
        }
        if (matchingVol != null) {
          _switchVolume(
            matchingVol,
            initialSectionIndex: ribbon.sectionIndex,
            targetSectionId: ribbon.sectionId,
          );
        } else {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not find volume for this ribbon'),
              duration: Duration(seconds: 2),
            ),
          );
        }
        return;
      }
    }

    final book = _bookData;
    if (book == null || book.sections.isEmpty) return;
    final targetIndex = LibraryReaderAdapter.resolveRibbonSectionIndex(
      book,
      ribbon,
    );
    if (targetIndex != _currentSectionIndex) {
      _jumpToSection(targetIndex);
    }
  }

  Future<void> _onRibbonLongPress(int ribbonIndex) async {
    final book = _bookData;
    if (_isMutatingRibbon ||
        _isLoading ||
        book == null ||
        book.sections.isEmpty ||
        _currentSectionIndex < 0 ||
        _currentSectionIndex >= book.sections.length) {
      return;
    }

    _isMutatingRibbon = true;
    try {
      if (UserSettingsController.instance.value.hapticsEnabled) {
        HapticFeedback.mediumImpact();
      }

      final sectionIndex = _currentSectionIndex;
      final section = book.sections[sectionIndex];
      final placed = await _adapter.toggleOrPlaceRibbon(
        ribbonIndex: ribbonIndex,
        sectionIndex: sectionIndex,
        sectionId: section.id,
        sectionTitle: section.title,
      );
      if (!mounted || placed == null) return;

      await _loadRibbons();
      if (!mounted) return;

      if (!placed) {
        final name =
            (ribbonIndex >= 0 &&
                ribbonIndex < LibraryRibbonsWidget.ribbonNames.length)
            ? LibraryRibbonsWidget.ribbonNames[ribbonIndex]
            : 'Ribbon ${ribbonIndex + 1}';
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

  void _jumpToSection(int idx) {
    setState(() {
      _currentSectionIndex = idx;
      _populateKeys(_bookData, idx);
      _selectionController.clear(clearTemporaryHighlight: true);
    });
    if (_pageController.hasClients) {
      _pageController.jumpToPage(idx);
    }
    _saveReadingPosition(idx);
  }

  void _stepSection(int delta) {
    _clearSelection();
    if (_pageController.hasClients) {
      final future = delta < 0
          ? _pageController.previousPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            )
          : _pageController.nextPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
      future.ignore();
    } else {
      setState(() {
        _currentSectionIndex += delta;
        _populateKeys(_bookData, _currentSectionIndex);
      });
      _saveReadingPosition(_currentSectionIndex);
    }
  }

  void _onItemLongPress(int displayIndex) =>
      setState(() => _selectionController.onLongPress(displayIndex));

  void _onItemTap(int displayIndex) {
    if (_selectionController.hasSelection) {
      setState(() => _selectionController.onTap(displayIndex));
    }
  }

  void _clearSelection() =>
      setState(() => _selectionController.clear(clearTemporaryHighlight: true));

  Widget? _buildSelectionActionBar() {
    if (_bookData == null ||
        _currentSectionIndex < 0 ||
        _currentSectionIndex >= _bookData!.sections.length ||
        !_selectionController.hasSelection) {
      return null;
    }

    final section = _bookData!.sections[_currentSectionIndex];
    final segmented = LibraryPassageSegmenter.segmentSection(section);
    if (segmented.rows.isEmpty) return null;

    final maxIndex = segmented.rows.length - 1;
    final rawStart = _selectionController.start!.clamp(0, maxIndex);
    final rawEnd = _selectionController.end!.clamp(0, maxIndex);
    final start = rawStart <= rawEnd ? rawStart : rawEnd;
    final end = rawStart <= rawEnd ? rawEnd : rawStart;

    final (
      :citation,
      :textPreview,
      :nodeId,
    ) = LibraryReaderAdapter.formatDisplayRowSelection(
      segmentedSection: segmented,
      startDisplayIndex: start,
      endDisplayIndex: end,
      volumeTitle: _adapter.resolvedVolumeTitle,
      volumeKey: _currentVolumeKey,
    );

    return buildLibraryReaderSelectionActionBar(
      context: context,
      adapter: _adapter,
      documentId: widget.bookItem.id,
      sectionIndex: _currentSectionIndex,
      nodeId: nodeId,
      citation: citation,
      textPreview: textPreview,
      selectedCount: end - start + 1,
      onClearSelection: _clearSelection,
      onCommentSaved: _loadComments,
      onFavoriteSaved: () {
        _loadBookmarks();
        widget.onFavoriteSaved?.call();
      },
    );
  }

  void _openTocSheet(BuildContext context) {
    final book = _bookData;
    if (book == null) return;
    showLibraryReaderTocSheet(
      context: context,
      book: book,
      currentSectionIndex: _currentSectionIndex,
      onSectionSelected: _jumpToSection,
      ribbons: _ribbons,
      volumeKey: _currentVolumeKey,
      defaultVolumeKey: _defaultVolumeKey,
      isSeries: widget.bookItem.isSeries,
    );
  }

  void _openFontDialog(BuildContext context) {
    showLibraryReaderTextOptionsSheet(
      context: context,
      fontSize: _fontSize,
      onFontSizeChanged: (val) {
        final clamped = sanitizeReaderFontSize(val);
        setState(() => _fontSize = clamped);
        UserSettingsController.instance.mutate((s) {
          s.fontSize = clamped;
        });
      },
    );
  }

  Future<void> _openNotesScreen(BuildContext context) async {
    if (_isOpeningNotesSheet || _isSearching) return;
    _isOpeningNotesSheet = true;
    try {
      final catalog = LibraryHelper.getCatalog();
      final currentCanonicalId = canonicalLibraryBookId(
        widget.bookItem.id,
        catalog,
      );
      final router = GoRouter.maybeOf(context);

      void handleSelectLibraryAnnotation(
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
        final targetCanonicalId = canonicalLibraryBookId(book.id, catalog);
        if (targetCanonicalId == currentCanonicalId) {
          _jumpFromSavedSheet(
            volumeKey: volumeKey,
            assetPath: assetPath,
            sectionIndex: sectionIndex,
            sectionId: sectionId,
            itemIndex: itemIndex,
            subIndex: subIndex,
            questionNumber: questionNumber,
          );
        } else {
          final sessionId = DateTime.now().millisecondsSinceEpoch.toString();
          if (router != null) {
            router.push(
              AppRoutes.libraryBookPath(
                book.id,
                volumeKey: volumeKey,
                sectionId: sectionId,
                questionNumber: questionNumber,
                itemIndex: itemIndex,
                subIndex: subIndex,
              ),
              extra: LibraryReaderRouteExtra(
                bookItem: book,
                initialVolumeKey: volumeKey,
                initialAssetPath: assetPath,
                initialSectionId: sectionId,
                initialSectionIndex: sectionIndex,
                initialQuestionNumber: questionNumber,
                initialItemIndex: itemIndex,
                initialSubIndex: subIndex,
                navigationSessionId: sessionId,
              ),
            );
          } else {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => LibraryReaderScreen(
                  bookItem: book,
                  initialVolumeKey: volumeKey,
                  initialAssetPath: assetPath,
                  initialSectionId: sectionId,
                  initialSectionIndex: sectionIndex,
                  initialQuestionNumber: questionNumber,
                  initialItemIndex: itemIndex,
                  initialSubIndex: subIndex,
                  navigationSessionId: sessionId,
                ),
              ),
            );
          }
        }
      }

      void handleChanged() {
        _loadBookmarks();
        _loadComments();
        widget.onFavoriteSaved?.call();
      }

      if (router != null) {
        await router.push(
          AppRoutes.notes,
          extra: BibleNotesRouteExtra(
            initialCorpus: NotesCorpus.library,
            libraryCatalog: catalog,
            currentLibraryBookId: widget.bookItem.id,
            onSelectLibraryAnnotation: handleSelectLibraryAnnotation,
            onFavoritesOrCommentsChanged: handleChanged,
          ),
        );
      } else {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BibleNotesScreen(
              initialCorpus: NotesCorpus.library,
              libraryCatalog: catalog,
              currentLibraryBookId: widget.bookItem.id,
              onSelectLibraryAnnotation: handleSelectLibraryAnnotation,
              onFavoritesOrCommentsChanged: handleChanged,
            ),
          ),
        );
      }
      if (mounted) {
        _loadBookmarks();
        _loadComments();
      }
    } finally {
      _isOpeningNotesSheet = false;
    }
  }

  void _jumpFromSavedSheet({
    String? volumeKey,
    String? assetPath,
    int? sectionIndex,
    String? sectionId,
    int? itemIndex,
    int? subIndex,
    int? questionNumber,
    String? highlightText,
  }) {
    if (!mounted) return;
    if (widget.bookItem.isSeries && widget.bookItem.volumes != null) {
      BaltimoreVolume? targetVol;
      if (volumeKey != null && volumeKey.isNotEmpty) {
        for (final v in widget.bookItem.volumes!) {
          if (v.volumeKey == volumeKey) {
            targetVol = v;
            break;
          }
        }
      }
      if (targetVol == null && assetPath != null && assetPath.isNotEmpty) {
        for (final v in widget.bookItem.volumes!) {
          if (v.assetPath == assetPath) {
            targetVol = v;
            break;
          }
        }
      }
      if (targetVol == null &&
          (volumeKey == null || volumeKey.isEmpty) &&
          (assetPath == null || assetPath.isEmpty) &&
          _defaultVolumeKey != null) {
        for (final v in widget.bookItem.volumes!) {
          if (v.volumeKey == _defaultVolumeKey) {
            targetVol = v;
            break;
          }
        }
      }
      if (targetVol != null && targetVol.volumeKey != _currentVolumeKey) {
        _switchVolume(
          targetVol,
          initialSectionIndex: sectionIndex ?? 0,
          targetSectionId: sectionId,
          targetQuestionNumber: questionNumber,
          targetItemIndex: itemIndex,
          targetSubIndex: subIndex,
          targetHighlightText: highlightText,
        );
        return;
      }
    }

    final book = _bookData;
    if (book == null || book.sections.isEmpty) return;
    final resolvedIdx = LibraryReaderAdapter.resolveInitialSectionIndex(
      book,
      bookItem: widget.bookItem,
      currentVolumeKey: _currentVolumeKey,
      initialSectionId: sectionId,
      initialSectionIndex: sectionIndex,
      initialQuestionNumber: questionNumber,
      fallbackIndex: _currentSectionIndex,
    );
    if (resolvedIdx != _currentSectionIndex) {
      _jumpToSection(resolvedIdx);
    }
    if (itemIndex != null ||
        questionNumber != null ||
        (highlightText != null && highlightText.trim().isNotEmpty)) {
      _populateKeys(book, resolvedIdx);
      _highlightAndScrollTo(
        itemIndex: itemIndex,
        subIndex: subIndex,
        questionNumber: questionNumber,
        highlightText: highlightText,
        navigationSessionId: 'notes_${DateTime.now().microsecondsSinceEpoch}',
      );
    }
  }

  void _performSearch(String query) {
    if (_bookData == null) return;
    setState(() => _searchResults = _adapter.searchInBook(_bookData!, query));
  }

  void _closeSearch() {
    _pageController.dispose();
    _pageController = PageController(initialPage: _currentSectionIndex);
    setState(() {
      _isSearching = false;
      _searchQuery = '';
      _searchController.clear();
      _searchResults = [];
    });
  }

  void _onSearchResultSelected(BookSearchResult res) {
    final secIdx =
        _bookData?.sections.indexWhere((s) => s.id == res.sectionId) ?? -1;
    if (secIdx < 0) return;

    _selectionController.clear(clearTemporaryHighlight: true);
    _pageController.dispose();
    _pageController = PageController(initialPage: secIdx);
    setState(() {
      _currentSectionIndex = secIdx;
      _populateKeys(_bookData, secIdx);
      _isSearching = false;
      _searchQuery = '';
      _searchController.clear();
      _searchResults = [];
    });
    _saveReadingPosition(secIdx);
    if (res.itemIndex != null || res.questionNumber != null) {
      _highlightAndScrollTo(
        itemIndex: res.itemIndex,
        subIndex: res.subIndex,
        questionNumber: res.questionNumber,
        navigationSessionId: 'search_${DateTime.now().microsecondsSinceEpoch}',
      );
    }
  }

  void _openBookScopedSearch(BuildContext context) {
    _clearSelection();
    void handleSelect(
      LibraryBookItem book, {
      String? volumeKey,
      String? assetPath,
      String? sectionId,
      int? sectionIndex,
      int? itemIndex,
      int? questionNumber,
      String? highlightText,
    }) {
      _jumpFromSavedSheet(
        volumeKey: volumeKey,
        assetPath: assetPath,
        sectionIndex: sectionIndex,
        sectionId: sectionId,
        itemIndex: itemIndex,
        questionNumber: questionNumber,
        highlightText: highlightText,
      );
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        AppRoutes.searchPath(
          bookId: widget.bookItem.id,
          bookTitle: widget.bookItem.title,
        ),
        extra: SearchRouteExtra(
          bookIdFilter: widget.bookItem.id,
          bookTitleFilter: widget.bookItem.title,
          onSelectLibraryResult: handleSelect,
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SearchScreen(
            bookIdFilter: widget.bookItem.id,
            bookTitleFilter: widget.bookItem.title,
            onSelectLibraryResult: handleSelect,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final book = _bookData;

    return PopScope(
      canPop: !_isSearching && !_selectionController.hasSelection,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isSearching) {
          _closeSearch();
        } else if (_selectionController.hasSelection) {
          _clearSelection();
        }
      },
      child: Scaffold(
        appBar: buildLibraryReaderAppBar(
          theme: theme,
          bookTitle: widget.bookItem.title,
          book: book,
          isSearching: _isSearching,
          searchController: _searchController,
          onSearchChanged: (val) {
            setState(() => _searchQuery = val);
            _performSearch(val);
          },
          onClearSearch: () => setState(() {
            _searchController.clear();
            _searchQuery = '';
            _searchResults = [];
          }),
          onStartSearch: () => _openBookScopedSearch(context),
          onCloseSearch: _closeSearch,
          onOpenToc: () => _openTocSheet(context),
          onOpenFontOptions: () => _openFontDialog(context),
          onOpenNotes: () => _openNotesScreen(context),
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (widget.bookItem.isSeries && !_isSearching)
                LibraryEditionSelectorBar(
                  volumes: widget.bookItem.volumes!,
                  selectedVolumeKey: _currentVolumeKey,
                  onVolumeSelected: _switchVolume,
                ),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Text(
                            'Error loading book: $_error',
                            style: TextStyle(color: theme.colorScheme.error),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : _isSearching
                    ? LibrarySearchResultsView(
                        searchQuery: _searchQuery,
                        searchResults: _searchResults,
                        onResultTap: _onSearchResultSelected,
                      )
                    : _buildSectionContentView(book!),
              ),
              if (!_isSearching && book != null && book.sections.isNotEmpty)
                ReaderSectionNavigationBar(
                  currentIndex: _currentSectionIndex,
                  totalSections: book.sections.length,
                  onPrevious: () => _stepSection(-1),
                  onNext: () => _stepSection(1),
                  onTapCenter: () => _openTocSheet(context),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionContentView(ParsedBookData book) {
    final currentSectionId =
        (_currentSectionIndex >= 0 &&
            _currentSectionIndex < book.sections.length)
        ? book.sections[_currentSectionIndex].id
        : null;
    final sectionCommentsMap = LibraryReaderAdapter.groupCommentsForSection(
      _comments,
      _currentSectionIndex,
      sectionId: currentSectionId,
      currentVolumeKey: _currentVolumeKey,
      defaultVolumeKey: _defaultVolumeKey,
      isSeries: widget.bookItem.isSeries,
    );
    final sectionBookmarksMap = LibraryReaderAdapter.groupBookmarksForSection(
      _bookmarks,
      _currentSectionIndex,
      sectionId: currentSectionId,
      currentVolumeKey: _currentVolumeKey,
      defaultVolumeKey: _defaultVolumeKey,
      isSeries: widget.bookItem.isSeries,
    );

    return buildLibraryReaderSectionContentView(
      context: context,
      book: book,
      bookItem: widget.bookItem,
      pageController: _pageController,
      currentSectionIndex: _currentSectionIndex,
      fontSize: _fontSize,
      currentVolumeKey: _currentVolumeKey,
      sectionQuestionKeys: _sectionQuestionKeys,
      sectionItemKeys: _sectionItemKeys,
      sectionCommentsMap: sectionCommentsMap,
      sectionBookmarkedNodeIds: sectionBookmarksMap.keys.toSet(),
      sectionBookmarksMap: sectionBookmarksMap,
      ribbons: _ribbons,
      onRibbonTap: _onRibbonTap,
      onRibbonLongPress: _onRibbonLongPress,
      selectedStartIndex: _selectionController.effectiveHighlightStart,
      selectedEndIndex: _selectionController.effectiveHighlightEnd,
      onPageChanged: (index) {
        setState(() {
          _currentSectionIndex = index;
          _populateKeys(_bookData, index);
          _selectionController.clear(clearTemporaryHighlight: true);
        });
        _saveReadingPosition(index);
        _syncLibraryBrowserUrl();
      },
      onItemLongPress: _onItemLongPress,
      onItemTap: _onItemTap,
      onCommentsChanged: _loadComments,
      onFavoritesChanged: () async {
        await _loadBookmarks();
        widget.onFavoriteSaved?.call();
      },
      onSwitchVolume: (vol, idx, [targetQNum]) => _switchVolume(
        vol,
        initialSectionIndex: idx,
        targetQuestionNumber: targetQNum,
      ),
      selectionActionBar: _buildSelectionActionBar(),
    );
  }
}
