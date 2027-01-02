import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_controller.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_models.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/reader/reader_node_id.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/search/recent_searches_store.dart';
import 'package:twelve_stars/logic/search/search_engine.dart';
import 'package:twelve_stars/logic/search/search_models.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/routing/web_url_sync.dart';
import 'package:twelve_stars/screens/bible_passage_screen.dart';
import 'package:twelve_stars/screens/focused_prayer_screen.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/thematic_quote_browser_screen.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';
import 'package:twelve_stars/widgets/easter_eggs/easter_egg_dialog.dart';
import 'package:twelve_stars/widgets/library/library_book_detail_sheet.dart';
import 'package:twelve_stars/widgets/saint_details_sheet.dart';
import 'package:twelve_stars/widgets/search/search_result_cards.dart';

typedef SearchBibleSelectCallback =
    void Function(
      BibleBook book,
      int chapter, {
      int? verse,
      int? endVerse,
      String? matchedTranslation,
    });

typedef SearchLibrarySelectCallback =
    void Function(
      LibraryBookItem book, {
      String? volumeKey,
      String? assetPath,
      String? sectionId,
      int? sectionIndex,
      int? itemIndex,
      int? questionNumber,
      String? highlightText,
    });

typedef SearchPrayerSelectCallback =
    void Function(String prayerId, {String? matchedLanguage});

typedef SearchRunner =
    Future<SearchResponse> Function({
      required String query,
      SearchCorpus? corpusFilter,
      SearchEra? eraFilter,
      String? bookIdFilter,
      SearchSortMode sortMode,
      String activeBibleTranslation,
      String activePrayerLanguage,
      String verseSystem,
      bool includePersonalNotes,
    });

/// Unified offline cross-corpus Search screen covering Bible (all 7 translations),
/// Library (all 122 books/volumes), Prayers (all languages), Saints, and Personal
/// Notes & Favorites.
class SearchScreen extends StatefulWidget {
  final String? initialQuery;
  final SearchCorpus? initialCorpus;
  final String? bookIdFilter;
  final String? bookTitleFilter;
  final SearchBibleSelectCallback? onSelectBibleResult;
  final SearchLibrarySelectCallback? onSelectLibraryResult;
  final SearchPrayerSelectCallback? onSelectPrayerResult;
  final bool autofocus;
  final SearchRunner? searchRunnerOverride;

  const SearchScreen({
    super.key,
    this.initialQuery,
    this.initialCorpus,
    this.bookIdFilter,
    this.bookTitleFilter,
    this.onSelectBibleResult,
    this.onSelectLibraryResult,
    this.onSelectPrayerResult,
    this.autofocus = true,
    this.searchRunnerOverride,
  });

  static const List<({String label, String query})> quickStartChips = [
    (label: 'The Eucharist', query: 'Eucharist'),
    (label: 'Our Lady', query: 'Mary'),
    (label: 'Purgatory', query: 'Purgatory'),
    (label: 'Confession', query: 'Confession'),
    (label: 'Faith & Works', query: 'faith works'),
    (label: 'Jn 6:54; Rom 8:28', query: 'John 6:54; Rom 8:28'),
    (label: '"full of grace"', query: '"full of grace"'),
  ];

  static const Set<String> _validBibleTranslations = {
    'cpdv',
    'drc',
    'vul',
    'jun',
    'tam',
    'lxx',
    'orig',
  };

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  Timer? _debounce;
  int _searchGeneration = 0;

  SearchCorpus? _selectedCorpus;
  SearchEra? _selectedEra;
  String? _activeBookIdFilter;
  String? _activeBookTitleFilter;
  SearchSortMode _sortMode = SearchSortMode.relevance;

  bool _isSearching = false;
  SearchResponse? _response;
  List<String> _recentSearches = const [];
  final Set<EasterEggId> _newlyDiscoveredEggIds = <EasterEggId>{};
  bool _hasSyncedUrl = false;
  String _lastSyncedQuery = '';
  SearchCorpus? _lastSyncedCorpus;
  String? _lastSyncedBookId;

  @override
  void initState() {
    super.initState();
    _selectedCorpus = widget.initialCorpus;
    _activeBookIdFilter = widget.bookIdFilter;
    _activeBookTitleFilter = widget.bookTitleFilter;
    if (widget.initialQuery != null && widget.initialQuery!.trim().isNotEmpty) {
      _searchController.text = widget.initialQuery!.trim();
    }
    _loadRecentSearches();
    if (_searchController.text.isNotEmpty) {
      _executeSearch(
        _searchController.text,
        recordRecent: false,
        syncUrl: false,
      );
    }
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incomingQuery = (widget.initialQuery ?? '').trim();
    // Ignore router echoes of our own debounced URL sync so characters typed
    // or deleted while router.replace is in flight are never overwritten.
    if (_hasSyncedUrl &&
        incomingQuery == _lastSyncedQuery &&
        widget.initialCorpus == _lastSyncedCorpus &&
        widget.bookIdFilter == _lastSyncedBookId) {
      return;
    }
    final queryChanged =
        widget.initialQuery != oldWidget.initialQuery &&
        incomingQuery != _searchController.text.trim();
    final corpusChanged =
        widget.initialCorpus != oldWidget.initialCorpus &&
        widget.initialCorpus != _selectedCorpus;
    final bookChanged =
        widget.bookIdFilter != oldWidget.bookIdFilter &&
        widget.bookIdFilter != _activeBookIdFilter;
    if (queryChanged || corpusChanged || bookChanged) {
      _hasSyncedUrl = false;
      setState(() {
        if (corpusChanged) _selectedCorpus = widget.initialCorpus;
        if (bookChanged) {
          _activeBookIdFilter = widget.bookIdFilter;
          _activeBookTitleFilter = widget.bookTitleFilter;
        }
        if (queryChanged) {
          _searchController.text = incomingQuery;
        }
      });
      if (_searchController.text.trim().isNotEmpty) {
        _executeSearch(
          _searchController.text,
          recordRecent: false,
          syncUrl: false,
        );
      } else {
        setState(() => _response = null);
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadRecentSearches() async {
    final recents = await RecentSearchesStore.load();
    if (!mounted) return;
    setState(() => _recentSearches = recents);
  }

  void _resetScrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _searchGeneration++;
        _isSearching = false;
        _response = null;
      });
      _syncSearchBrowserUrl('');
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 180), () {
      _executeSearch(trimmed, recordRecent: false);
    });
  }

  void _runImmediateQuery(String query, {bool recordRecent = true}) {
    _debounce?.cancel();
    final trimmed = query.trim();
    _searchController.value = TextEditingValue(
      text: trimmed,
      selection: TextSelection.collapsed(offset: trimmed.length),
    );
    if (trimmed.isEmpty) {
      setState(() {
        _searchGeneration++;
        _isSearching = false;
        _response = null;
      });
      _syncSearchBrowserUrl('');
      return;
    }
    _executeSearch(trimmed, recordRecent: recordRecent);
  }

  void _syncSearchBrowserUrl(String query) {
    if (!mounted) return;
    final trimmed = query.trim();
    _hasSyncedUrl = true;
    _lastSyncedQuery = trimmed;
    _lastSyncedCorpus = _selectedCorpus;
    _lastSyncedBookId = _activeBookIdFilter;
    WebUrlSync.syncRouteLocation(
      context,
      AppRoutes.searchPath(
        query: trimmed,
        corpus: _selectedCorpus,
        bookId: _activeBookIdFilter,
        bookTitle: _activeBookTitleFilter,
      ),
      extra: SearchRouteExtra(
        initialQuery: trimmed.isNotEmpty ? trimmed : null,
        initialCorpus: _selectedCorpus,
        bookIdFilter: _activeBookIdFilter,
        bookTitleFilter: _activeBookTitleFilter,
        onSelectBibleResult: widget.onSelectBibleResult,
        onSelectLibraryResult: widget.onSelectLibraryResult,
        onSelectPrayerResult: widget.onSelectPrayerResult,
      ),
    );
  }

  Future<void> _executeSearch(
    String rawQuery, {
    required bool recordRecent,
    bool syncUrl = true,
  }) async {
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return;

    if (syncUrl) {
      _syncSearchBrowserUrl(trimmed);
    }
    final gen = ++_searchGeneration;
    setState(() => _isSearching = true);

    final settings = UserSettingsController.instance.value;
    final runner = widget.searchRunnerOverride;

    try {
      final response = runner != null
          ? await runner(
              query: trimmed,
              corpusFilter: _selectedCorpus,
              eraFilter: _selectedEra,
              bookIdFilter: _activeBookIdFilter,
              sortMode: _sortMode,
              activeBibleTranslation: settings.primaryBibleTranslation,
              activePrayerLanguage: settings.primaryLanguageCode,
              verseSystem: settings.bibleNumberingSystemCode,
              includePersonalNotes: true,
            )
          : await SearchEngine.search(
              query: trimmed,
              corpusFilter: _selectedCorpus,
              eraFilter: _selectedEra,
              bookIdFilter: _activeBookIdFilter,
              sortMode: _sortMode,
              activeBibleTranslation: settings.primaryBibleTranslation,
              activePrayerLanguage: settings.primaryLanguageCode,
              verseSystem: settings.bibleNumberingSystemCode,
              includePersonalNotes: true,
            );

      if (!mounted || gen != _searchGeneration) return;
      final isBookScoped =
          _activeBookIdFilter != null && _activeBookIdFilter!.isNotEmpty;
      final easterEggMatch = isBookScoped
          ? null
          : EasterEggCatalog.matchSearchQuery(trimmed);
      var isNewEgg = false;
      if (easterEggMatch != null) {
        isNewEgg = await EasterEggController.instance.discover(
          easterEggMatch.definition.id,
        );
      }
      if (!mounted || gen != _searchGeneration) return;
      setState(() {
        if (easterEggMatch != null && isNewEgg) {
          _newlyDiscoveredEggIds.add(easterEggMatch.definition.id);
        }
        _response = response;
        _isSearching = false;
      });

      if (recordRecent) {
        final updated = await RecentSearchesStore.record(trimmed);
        if (mounted) {
          setState(() => _recentSearches = updated);
        }
      }
    } catch (_) {
      if (!mounted || gen != _searchGeneration) return;
      setState(() => _isSearching = false);
    }
  }

  Future<void> _maybeRecordCurrentQuery() async {
    final q = _searchController.text.trim();
    if (q.isEmpty) return;
    final updated = await RecentSearchesStore.record(q);
    if (mounted) {
      setState(() => _recentSearches = updated);
    }
  }

  Future<void> _openBibleTarget({
    required BibleBook book,
    required int chapter,
    int? verse,
    int? endVerse,
    String? matchedTranslation,
  }) async {
    await _maybeRecordCurrentQuery();

    // Auto-load matched translation as secondary/compare translation if it
    // differs from the user's active primary Bible translation.
    final normalizedTrans = matchedTranslation?.toLowerCase();
    if (normalizedTrans != null &&
        SearchScreen._validBibleTranslations.contains(normalizedTrans)) {
      final current = UserSettingsController.instance.value;
      if (current.primaryBibleTranslation.toLowerCase() != normalizedTrans &&
          current.compareBibleTranslation.toLowerCase() != normalizedTrans) {
        final updated = current.copyWith(
          compareBibleTranslation: normalizedTrans,
        );
        await UserSettingsController.instance.update(updated);
      }
    }

    if (!mounted) return;
    if (widget.onSelectBibleResult != null) {
      widget.onSelectBibleResult!(
        book,
        chapter,
        verse: verse,
        endVerse: endVerse,
        matchedTranslation: matchedTranslation,
      );
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      return;
    }

    final router = GoRouter.maybeOf(context);
    final path = AppRoutes.bibleReadPath(
      bookSlug: AppRoutes.bookSlug(book),
      chapter: chapter,
      verse: verse,
      endVerse: endVerse,
    );
    if (router != null) {
      router.push(path);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => BiblePassageScreen(
            target: BibleDeepLinkTarget(
              book: book,
              chapter: chapter,
              verse: verse,
              endVerse: endVerse,
            ),
          ),
        ),
      );
    }
  }

  Future<void> _openLibraryTarget(SearchResultItem item) async {
    await _maybeRecordCurrentQuery();
    if (!mounted) return;

    final resolved = LibraryCatalog.resolveTarget(
      bookId: item.bookId,
      volumeKey: item.volumeKey,
      assetPath: item.assetPath,
      fallbackToFirstVolume: true,
    );
    final book = resolved?.book;
    if (book == null) return;

    final String? highlightText;
    if (item.corpus == SearchCorpus.notes && !item.isPersonalFavorite) {
      final summaryText = item.summary.trim();
      highlightText = summaryText.isNotEmpty ? summaryText : null;
    } else {
      final snippetText = item.snippetSpans.map((s) => s.text).join().trim();
      highlightText = snippetText.isNotEmpty
          ? snippetText
          : (item.keyExcerpt.trim().isNotEmpty ? item.keyExcerpt.trim() : null);
    }

    if (widget.onSelectLibraryResult != null &&
        widget.bookIdFilter != null &&
        book.id == widget.bookIdFilter) {
      widget.onSelectLibraryResult!(
        book,
        volumeKey: resolved?.volumeKey ?? item.volumeKey,
        assetPath: resolved?.assetPath ?? item.assetPath,
        sectionId: item.sectionId,
        sectionIndex: item.chapter,
        itemIndex: item.verse,
        questionNumber: item.questionNumber,
        highlightText: highlightText,
      );
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      return;
    }

    final webTarget = book.resolveWebTarget(
      volumeKey: resolved?.volumeKey ?? item.volumeKey,
      assetPath: resolved?.assetPath ?? item.assetPath,
    );
    final router = GoRouter.maybeOf(context);
    if (webTarget != null) {
      if (router != null) {
        router.push(
          AppRoutes.libraryWebPath(webTarget.url, title: webTarget.title),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                WebsiteViewerScreen(title: webTarget.title, url: webTarget.url),
          ),
        );
      }
      return;
    }

    if (router != null) {
      router.push(
        AppRoutes.libraryBookPath(
          book.id,
          volumeKey: resolved?.volumeKey ?? item.volumeKey,
          sectionId: item.sectionId,
          questionNumber: item.questionNumber,
          itemIndex: item.verse,
        ),
        extra: LibraryReaderRouteExtra(
          bookItem: book,
          initialVolumeKey: resolved?.volumeKey ?? item.volumeKey,
          initialAssetPath: resolved?.assetPath ?? item.assetPath,
          initialSectionId: item.sectionId,
          initialSectionIndex: item.chapter,
          initialQuestionNumber: item.questionNumber,
          initialItemIndex: item.verse,
          initialHighlightText: highlightText,
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LibraryReaderScreen(
            bookItem: book,
            initialVolumeKey: resolved?.volumeKey ?? item.volumeKey,
            initialAssetPath: resolved?.assetPath ?? item.assetPath,
            initialSectionId: item.sectionId,
            initialSectionIndex: item.chapter,
            initialQuestionNumber: item.questionNumber,
            initialItemIndex: item.verse,
            initialHighlightText: highlightText,
          ),
        ),
      );
    }
  }

  Future<void> _openPrayerTarget(
    String prayerId, {
    String? matchedLanguage,
  }) async {
    await _maybeRecordCurrentQuery();
    if (!mounted) return;

    // If matched prayer language differs from active primary language, load it
    // as compare language so the user sees the matched wording side-by-side.
    if (matchedLanguage != null && matchedLanguage.isNotEmpty) {
      final parsedLang = PrayerLanguage.values
          .where((l) => l.name.toLowerCase() == matchedLanguage.toLowerCase())
          .firstOrNull;
      if (parsedLang != null) {
        final current = UserSettingsController.instance.value;
        if (current.primaryLanguage != parsedLang &&
            current.compareLanguage != parsedLang) {
          final updated = current.copyWith(
            compareLanguageCode: parsedLang.name,
          );
          await UserSettingsController.instance.update(updated);
        }
      }
    }

    if (!mounted) return;
    if (widget.onSelectPrayerResult != null) {
      widget.onSelectPrayerResult!(prayerId, matchedLanguage: matchedLanguage);
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(AppRoutes.prayerViewPath(prayerId));
    } else {
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => FocusedPrayerScreen(prayerId: prayerId),
        ),
      );
    }
  }

  Future<void> _openSaintSheet(String saintId) async {
    await _maybeRecordCurrentQuery();
    final saints = await SaintDatabase.loadSaints();
    final saint = saints.where((s) => s.id == saintId).firstOrNull;
    if (saint == null || !mounted) return;
    await SaintDetailsSheet.show(context, saint);
  }

  Future<void> _openBookDetailSheet(String bookId) async {
    await _maybeRecordCurrentQuery();
    final book = LibraryCatalog.findBookById(bookId);
    if (book == null || !mounted) return;

    bool isOnDesk = false;
    BookReadingPosition? position;
    List<LibraryRibbon> ribbons = const [];
    try {
      final db = BibleDatabaseHelper.db;
      final deskBooks = await db.getLibraryDeskBooks();
      isOnDesk = deskBooks.any((d) => d.bookId == book.id);
      position = await db.getBookReadingPosition(book.id);
      ribbons = await db.getLibraryRibbons(book.id);
    } catch (_) {}

    if (!mounted) return;
    await LibraryBookDetailSheet.show(
      context,
      bookItem: book,
      isOnDesk: isOnDesk,
      readingPosition: position,
      ribbons: ribbons,
      onToggleDesk: (add) async {
        final db = BibleDatabaseHelper.db;
        if (add) {
          await db.addBookToDesk(book.id);
        } else {
          await db.removeBookFromDesk(book.id);
        }
      },
      onOpenReader:
          (
            selectedBook, {
            String? volumeKey,
            String? assetPath,
            String? sectionId,
            int? sectionIndex,
          }) {
            final webTarget = selectedBook.resolveWebTarget(
              volumeKey: volumeKey,
              assetPath: assetPath,
            );
            final router = GoRouter.maybeOf(context);
            if (webTarget != null) {
              if (router != null) {
                router.push(
                  AppRoutes.libraryWebPath(
                    webTarget.url,
                    title: webTarget.title,
                  ),
                );
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WebsiteViewerScreen(
                      title: webTarget.title,
                      url: webTarget.url,
                    ),
                  ),
                );
              }
              return;
            }
            if (router != null) {
              router.push(
                AppRoutes.libraryBookPath(
                  selectedBook.id,
                  volumeKey: volumeKey,
                  sectionId: sectionId,
                ),
                extra: LibraryReaderRouteExtra(
                  bookItem: selectedBook,
                  initialVolumeKey: volumeKey,
                  initialAssetPath: assetPath,
                  initialSectionId: sectionId,
                  initialSectionIndex: sectionIndex,
                ),
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => LibraryReaderScreen(
                    bookItem: selectedBook,
                    initialVolumeKey: volumeKey,
                    initialAssetPath: assetPath,
                    initialSectionId: sectionId,
                    initialSectionIndex: sectionIndex,
                  ),
                ),
              );
            }
          },
    );
  }

  Future<void> _openThemeBrowser(String themeId) async {
    await _maybeRecordCurrentQuery();
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(AppRoutes.libraryThemePath(themeId));
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ThematicQuoteBrowserScreen(initialThemeId: themeId),
        ),
      );
    }
  }

  Future<void> _onTapEntityJump(SearchEntityJump jump) async {
    switch (jump.entityType) {
      case 'book':
        await _openBookDetailSheet(jump.id);
      case 'saint':
        await _openSaintSheet(jump.id);
      case 'theme':
        await _openThemeBrowser(jump.id);
      case 'prayer':
        await _openPrayerTarget(jump.id, matchedLanguage: jump.matchedLang);
    }
  }

  Future<void> _onTapResult(SearchResultItem item) async {
    switch (item.corpus) {
      case SearchCorpus.bible:
        final book =
            catholicBooksByAbbrev[item.bookId.toUpperCase()] ??
            AppRoutes.findBibleBook(item.bookId);
        if (book != null && item.chapter != null) {
          await _openBibleTarget(
            book: book,
            chapter: item.chapter!,
            verse: item.verse,
            matchedTranslation: item.translation,
          );
        }
      case SearchCorpus.library:
        await _openLibraryTarget(item);
      case SearchCorpus.prayer:
        await _openPrayerTarget(item.bookId, matchedLanguage: item.translation);
      case SearchCorpus.saint:
        await _openSaintSheet(item.bookId);
      case SearchCorpus.notes:
        final maybeBible =
            catholicBooksByAbbrev[item.bookId.toUpperCase()] ??
            AppRoutes.findBibleBook(item.bookId);
        if (maybeBible != null) {
          final chapter = item.chapter ?? 1;
          final verse =
              item.verse ??
              (item.sectionId != null
                  ? ReaderNodeId.parseBibleVerseNumber(item.sectionId!)
                  : null);
          await _openBibleTarget(
            book: maybeBible,
            chapter: chapter,
            verse: verse,
          );
        } else {
          await _openLibraryTarget(item);
        }
    }
  }

  void _toggleCorpusFilter(SearchCorpus corpus) {
    _resetScrollToTop();
    setState(() {
      _selectedCorpus = _selectedCorpus == corpus ? null : corpus;
      _selectedEra = null;
    });
    if (_searchController.text.trim().isNotEmpty) {
      _executeSearch(_searchController.text, recordRecent: false);
    } else {
      _syncSearchBrowserUrl('');
    }
  }

  void _toggleSortMode() {
    _resetScrollToTop();
    setState(() {
      _sortMode = _sortMode == SearchSortMode.relevance
          ? SearchSortMode.chronological
          : SearchSortMode.relevance;
    });
    if (_searchController.text.trim().isNotEmpty) {
      _executeSearch(_searchController.text, recordRecent: false);
    }
  }

  void _toggleEraFilter(SearchEra era) {
    _resetScrollToTop();
    setState(() {
      _selectedEra = _selectedEra == era ? null : era;
    });
    if (_searchController.text.trim().isNotEmpty) {
      _executeSearch(_searchController.text, recordRecent: false);
    }
  }

  void _clearBookScope() {
    _resetScrollToTop();
    setState(() {
      _activeBookIdFilter = null;
      _activeBookTitleFilter = null;
    });
    if (_searchController.text.trim().isNotEmpty) {
      _executeSearch(_searchController.text, recordRecent: false);
    } else {
      _syncSearchBrowserUrl('');
    }
  }

  Widget _buildFilterHeader(ThemeData theme) {
    final scheme = theme.colorScheme;
    final counts = _response?.countsByCorpus ?? const <SearchCorpus, int>{};
    final eraCounts = _response?.countsByEra ?? const <SearchEra, int>{};
    final isBookScoped =
        _activeBookIdFilter != null && _activeBookIdFilter!.isNotEmpty;
    final hasQuery = _searchController.text.trim().isNotEmpty;

    final chipDensity = const VisualDensity(horizontal: -2, vertical: -2);

    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isBookScoped)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InputChip(
                  key: const Key('search_book_scope_chip'),
                  visualDensity: chipDensity,
                  avatar: Icon(
                    Icons.auto_stories_rounded,
                    size: 16,
                    color: scheme.primary,
                  ),
                  label: Text(
                    'In: ${_activeBookTitleFilter ?? _activeBookIdFilter}',
                    overflow: TextOverflow.ellipsis,
                  ),
                  onDeleted: _clearBookScope,
                  deleteButtonTooltipMessage: 'Search all books',
                ),
              ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (!isBookScoped)
                  ...SearchCorpus.values.map((corpus) {
                    final count = counts[corpus];
                    final label = (hasQuery && count != null)
                        ? '${corpus.label} ($count)'
                        : corpus.label;
                    final selected = _selectedCorpus == corpus;
                    return FilterChip(
                      key: Key('search_corpus_${corpus.dbValue}_chip'),
                      visualDensity: chipDensity,
                      labelPadding: const EdgeInsets.only(right: 4),
                      showCheckmark: false,
                      avatar: Icon(
                        iconForSearchCorpus(corpus),
                        size: 15,
                        color: selected
                            ? scheme.onSecondaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                      label: Text(label),
                      selected: selected,
                      onSelected: (_) => _toggleCorpusFilter(corpus),
                    );
                  }),
                if (hasQuery && !(_response?.isPureBibleRefQuery ?? false))
                  FilterChip(
                    key: const Key('search_timeline_sort_chip'),
                    visualDensity: chipDensity,
                    labelPadding: const EdgeInsets.only(right: 4),
                    showCheckmark: false,
                    avatar: Icon(
                      Icons.timeline_rounded,
                      size: 15,
                      color: _sortMode == SearchSortMode.chronological
                          ? scheme.onSecondaryContainer
                          : scheme.onSurfaceVariant,
                    ),
                    label: const Text('Timeline'),
                    selected: _sortMode == SearchSortMode.chronological,
                    onSelected: (_) => _toggleSortMode(),
                  ),
              ],
            ),
            if (hasQuery &&
                !isBookScoped &&
                (_sortMode == SearchSortMode.chronological ||
                    _selectedEra != null) &&
                eraCounts.length > 1) ...[
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: SearchEra.values
                      .where(
                        (e) => (eraCounts[e] ?? 0) > 0 || _selectedEra == e,
                      )
                      .map((era) {
                        final c = eraCounts[era] ?? 0;
                        final selected = _selectedEra == era;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            key: Key('search_era_${era.dbValue}_chip'),
                            visualDensity: chipDensity,
                            showCheckmark: false,
                            label: Text('${era.label} ($c)'),
                            selected: selected,
                            onSelected: (_) => _toggleEraFilter(era),
                          ),
                        );
                      })
                      .toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildZeroQueryBody(ThemeData theme) {
    final scheme = theme.colorScheme;
    final isBookScoped =
        _activeBookIdFilter != null && _activeBookIdFilter!.isNotEmpty;

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      children: [
        if (_recentSearches.isNotEmpty) ...[
          Row(
            children: [
              Text(
                'Recent Searches',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton(
                key: const Key('clear_recent_searches_button'),
                onPressed: () async {
                  await RecentSearchesStore.clear();
                  if (mounted) {
                    setState(() => _recentSearches = const []);
                  }
                },
                child: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _recentSearches.map((recent) {
              return InputChip(
                avatar: const Icon(Icons.history_rounded, size: 16),
                label: Text(recent),
                onPressed: () => _runImmediateQuery(recent),
                onDeleted: () async {
                  final updated = await RecentSearchesStore.remove(recent);
                  if (mounted) {
                    setState(() => _recentSearches = updated);
                  }
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
        ],
        if (!isBookScoped) ...[
          Text(
            'Explore Topics & Passages',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: SearchScreen.quickStartChips.map((chip) {
              return ActionChip(
                key: Key('quick_start_${chip.query}'),
                avatar: Icon(
                  Icons.auto_awesome_outlined,
                  size: 16,
                  color: scheme.primary,
                ),
                label: Text(chip.label),
                onPressed: () => _runImmediateQuery(chip.query),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
        ],
        Card(
          elevation: 0,
          color: scheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.tips_and_updates_outlined,
                      size: 18,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Search Tips',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const _TipRow(
                  syntax: 'Jn 3:16; Rom 8:28',
                  desc: 'Look up multiple Bible verses & citing Fathers',
                ),
                const _TipRow(
                  syntax: 'ST I, q. 2, a. 3',
                  desc: 'Jump straight to a Summa Theologiae article',
                ),
                const _TipRow(
                  syntax: '"body and blood"',
                  desc: 'Match an exact phrase',
                ),
                const _TipRow(
                  syntax: 'mary -magdalene',
                  desc: 'Exclude a word from results',
                ),
                const _TipRow(
                  syntax: 'eucharist OR communion',
                  desc: 'Match either term',
                ),
                const _TipRow(
                  syntax: 'in principio / Ave Maria',
                  desc: 'Search across all bundled languages',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultsBody(ThemeData theme) {
    final response = _response;
    if (response == null) return _buildZeroQueryBody(theme);

    final scheme = theme.colorScheme;
    final settings = UserSettingsController.instance.value;
    final isWide = isWideScreen(context);
    final showEraBadge = _sortMode == SearchSortMode.chronological;

    final resultCards = response.results.map((item) {
      return SearchResultCard(
        item: item,
        activeBibleTranslation: settings.primaryBibleTranslation,
        activePrayerLanguage: settings.primaryLanguageCode,
        showEraBadge: showEraBadge,
        onTap: () => _onTapResult(item),
      );
    }).toList();

    final isBookScoped =
        _activeBookIdFilter != null && _activeBookIdFilter!.isNotEmpty;
    final hasActiveFilters =
        isBookScoped || _selectedCorpus != null || _selectedEra != null;
    final easterEggMatch = isBookScoped
        ? null
        : EasterEggCatalog.matchSearchQuery(response.query);

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      children: [
        if (easterEggMatch != null)
          EasterEggSearchBanner(
            match: easterEggMatch,
            isNewDiscovery: _newlyDiscoveredEggIds.contains(
              easterEggMatch.definition.id,
            ),
            onOpenDetails: () {
              final eggId = easterEggMatch.definition.id;
              final wasNew = _newlyDiscoveredEggIds.remove(eggId);
              if (wasNew && mounted) {
                setState(() {});
              }
              EasterEggDialog.trigger(
                context,
                easterEggMatch.definition,
                latinMotto: easterEggMatch.latinMotto,
                isNewDiscoveryOverride: wasNew,
                actionLabel: eggId == EasterEggId.stAnthonyLostFound
                    ? 'Meet St. Anthony'
                    : null,
                onAction: eggId == EasterEggId.stAnthonyLostFound
                    ? () => _openSaintSheet(easterEggMatch.definition.saintId!)
                    : null,
              );
            },
            onOpenSaint:
                easterEggMatch.definition.id == EasterEggId.stAnthonyLostFound
                ? () => _openSaintSheet(easterEggMatch.definition.saintId!)
                : null,
          ),
        if (response.didYouMean != null) ...[
          Card(
            key: const Key('search_did_you_mean_banner'),
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 0,
            color: scheme.secondaryContainer.withValues(alpha: 0.5),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _runImmediateQuery(response.didYouMean!),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.spellcheck_rounded,
                      size: 18,
                      color: scheme.secondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurface,
                          ),
                          children: [
                            const TextSpan(text: 'Did you mean '),
                            TextSpan(
                              text: response.didYouMean!,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            const TextSpan(text: '?'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        if (response.synonymChips.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Related:',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                ...response.synonymChips
                    .expand((s) => s.terms)
                    .take(5)
                    .map(
                      (term) => ActionChip(
                        key: Key('synonym_chip_$term'),
                        visualDensity: const VisualDensity(
                          horizontal: -2,
                          vertical: -2,
                        ),
                        label: Text(term),
                        onPressed: () => _runImmediateQuery(term),
                      ),
                    ),
              ],
            ),
          ),
        ],
        if (response.summaOneBox.isNotEmpty)
          ...response.summaOneBox.map((box) {
            return SummaOneBoxCard(
              result: box,
              onOpenInSumma: () => _openLibraryTarget(
                SearchResultItem(
                  docId: 0,
                  corpus: SearchCorpus.library,
                  groupKey:
                      'summa:${box.reference.volumeKey}:${box.reference.sectionId}:${box.itemIndex}',
                  lang: 'en',
                  translation: 'en',
                  era: SearchEra.medieval,
                  eraYear: 1270,
                  bookId: 'summa_theologiae',
                  volumeKey: box.reference.volumeKey,
                  assetPath: box.reference.assetPath,
                  sectionId: box.reference.sectionId,
                  verse: box.itemIndex,
                  title: box.articleTitle ?? box.questionTitle,
                  subtitle: 'St. Thomas Aquinas',
                  body: box.previewText,
                ),
              ),
            );
          }),
        if (response.bibleOneBox.isNotEmpty)
          ...response.bibleOneBox.map((box) {
            final book =
                catholicBooksByNumber[box.citation.bookNumber] ??
                catholicBooksByAbbrev[box.citation.abbrev];
            return BibleOneBoxCard(
              result: box,
              showInlineCitations: !response.isPureBibleRefQuery,
              onOpenInBible: () {
                if (book != null) {
                  _openBibleTarget(
                    book: book,
                    chapter: box.citation.chapter,
                    verse: box.citation.verse,
                    endVerse: box.citation.endVerse,
                    matchedTranslation: box.translationCode,
                  );
                }
              },
              onOpenCitedLibrary: _openLibraryTarget,
            );
          }),
        if (response.entityJumps.isNotEmpty)
          EntityJumpSection(
            jumps: response.entityJumps,
            onTap: _onTapEntityJump,
          ),
        if (resultCards.isEmpty &&
            response.bibleOneBox.isEmpty &&
            response.summaOneBox.isEmpty &&
            response.entityJumps.isEmpty &&
            (easterEggMatch == null || hasActiveFilters))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
            child: Column(
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 52,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 12),
                Text(
                  'No matches found for "${response.query}"',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  _selectedCorpus != null || _activeBookIdFilter != null
                      ? 'Try clearing a filter chip above to search across all sources.'
                      : 'Try fewer words, check spelling, or use OR between terms.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.outline,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else if (resultCards.isNotEmpty) ...[
          if (response.isPureBibleRefQuery)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.auto_stories_rounded,
                    size: 16,
                    color: scheme.secondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Cited in Library (${resultCards.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.secondary,
                    ),
                  ),
                ],
              ),
            ),
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      for (int i = 0; i < resultCards.length; i += 2)
                        resultCards[i],
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    children: [
                      for (int i = 1; i < resultCards.length; i += 2)
                        resultCards[i],
                    ],
                  ),
                ),
              ],
            )
          else
            ...resultCards,
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBookScoped =
        _activeBookIdFilter != null && _activeBookIdFilter!.isNotEmpty;
    final hintText = isBookScoped
        ? 'Search in ${_activeBookTitleFilter ?? 'book'}...'
        : _selectedCorpus != null
        ? 'Search ${_selectedCorpus!.label}...'
        : 'Search Bible, Library, Prayers, Saints...';

    return KeyboardDismissScope(
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: Navigator.canPop(context) ? 0 : 16,
          title: TextField(
            key: const Key('unified_search_field'),
            controller: _searchController,
            focusNode: _focusNode,
            autofocus: widget.autofocus,
            textInputAction: TextInputAction.search,
            style: TextStyle(color: theme.colorScheme.onSurface),
            decoration: InputDecoration(
              hintText: hintText,
              border: InputBorder.none,
            ),
            onChanged: _onQueryChanged,
            onSubmitted: (val) => _runImmediateQuery(val, recordRecent: true),
          ),
          actions: [
            if (_searchController.text.isNotEmpty)
              IconButton(
                key: const Key('unified_search_clear_button'),
                icon: const Icon(Icons.clear_rounded),
                tooltip: 'Clear search',
                onPressed: () {
                  _runImmediateQuery('', recordRecent: false);
                  _focusNode.requestFocus();
                },
              ),
          ],
        ),
        body: Column(
          children: [
            _buildFilterHeader(theme),
            if (_isSearching)
              const LinearProgressIndicator(minHeight: 2)
            else
              const Divider(height: 1),
            Expanded(
              child: _searchController.text.trim().isEmpty
                  ? _buildZeroQueryBody(theme)
                  : _buildResultsBody(theme),
            ),
          ],
        ),
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  final String syntax;
  final String desc;

  const _TipRow({required this.syntax, required this.desc});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Wrap(
        spacing: 8,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              syntax,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.primary,
              ),
            ),
          ),
          Text(
            desc,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
