import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/widgets/library/library_book_cover.dart';
import 'package:twelve_stars/widgets/library/library_book_detail_sheet.dart';
import 'package:twelve_stars/widgets/library/library_book_spine.dart';
import 'package:twelve_stars/widgets/library/library_bookshelf_row.dart';
import 'package:twelve_stars/widgets/library/library_search_results_view.dart';
import 'package:twelve_stars/widgets/library/library_shelf_model.dart';

/// Top-level browsing mode within [LibraryCatalogView].
enum LibraryBrowseMode { shelves, topics }

class LibraryCatalogView extends StatefulWidget {
  final List<LibraryBookItem>? catalog;
  final BookReadingPosition? latestReadingPosition;
  final List<LibraryDeskBook> deskBooks;
  final Map<String, BookReadingPosition> readingPositionsByBook;
  final Map<String, List<LibraryRibbon>> ribbonsByBook;
  final FutureOr<void> Function(LibraryBookItem book, bool addToDesk)?
  onToggleDesk;
  final String? searchHintText;
  final Widget? searchTrailing;
  final Widget? header;
  final Widget? topicsContent;
  final void Function(
    LibraryBookItem book, {
    String? volumeKey,
    String? assetPath,
    String? sectionId,
    int? sectionIndex,
    int? questionNumber,
    int? itemIndex,
    int? subIndex,
  })
  onOpenReader;

  const LibraryCatalogView({
    super.key,
    this.catalog,
    this.latestReadingPosition,
    this.deskBooks = const [],
    this.readingPositionsByBook = const {},
    this.ribbonsByBook = const {},
    this.onToggleDesk,
    this.searchHintText,
    this.searchTrailing,
    this.header,
    this.topicsContent,
    required this.onOpenReader,
  });

  @override
  State<LibraryCatalogView> createState() => _LibraryCatalogViewState();
}

class _LibraryCatalogViewState extends State<LibraryCatalogView> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSearchingGlobal = false;
  List<BookSearchResult> _globalSearchResults = [];
  int _searchSessionId = 0;
  LibraryBrowseMode _browseMode = LibraryBrowseMode.shelves;
  bool _isOpeningBookSheet = false;

  List<LibraryBookItem> get _catalog =>
      widget.catalog ?? LibraryHelper.getCatalog();

  Widget? get _effectiveTopicsContent => widget.topicsContent ?? widget.header;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performGlobalSearch(String query) async {
    final sessionId = ++_searchSessionId;
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) {
      setState(() {
        _globalSearchResults = [];
        _isSearchingGlobal = false;
      });
      return;
    }

    setState(() {
      _isSearchingGlobal = true;
    });

    final allResults = await LibraryHelper.searchCatalog(
      cleanQuery,
      catalog: _catalog,
    );

    if (mounted && sessionId == _searchSessionId) {
      setState(() {
        _globalSearchResults = allResults;
        _isSearchingGlobal = false;
      });
    }
  }

  BookReadingPosition? _readingPositionFor(String bookId) {
    final fromMap = widget.readingPositionsByBook[bookId];
    if (fromMap != null) return fromMap;
    if (widget.latestReadingPosition?.bookId == bookId) {
      return widget.latestReadingPosition;
    }
    return null;
  }

  Future<void> _openBookSheet(
    BuildContext context,
    LibraryBookItem bookItem,
  ) async {
    if (_isOpeningBookSheet) return;
    _isOpeningBookSheet = true;
    final isOnDesk = widget.deskBooks.any((d) => d.bookId == bookItem.id);
    try {
      await LibraryBookDetailSheet.show(
        context,
        bookItem: bookItem,
        isOnDesk: isOnDesk,
        readingPosition: _readingPositionFor(bookItem.id),
        ribbons: widget.ribbonsByBook[bookItem.id] ?? const [],
        onToggleDesk: widget.onToggleDesk != null
            ? (addToDesk) => widget.onToggleDesk!(bookItem, addToDesk)
            : null,
        onOpenReader: (book, {volumeKey, assetPath, sectionId, sectionIndex}) =>
            widget.onOpenReader(
              book,
              volumeKey: volumeKey,
              assetPath: assetPath,
              sectionId: sectionId,
              sectionIndex: sectionIndex,
            ),
      );
    } finally {
      _isOpeningBookSheet = false;
    }
  }

  List<LibraryBookItem> _resolveDeskBookItems(List<LibraryBookItem> catalog) {
    if (widget.deskBooks.isEmpty) return const [];
    final byId = {for (final b in catalog) b.id: b};
    final items = <LibraryBookItem>[];
    final seen = <String>{};
    for (final deskEntry in widget.deskBooks) {
      final book = byId[deskEntry.bookId];
      if (book != null && seen.add(book.id)) {
        items.add(book);
      }
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catalog = _catalog;
    final topicsWidget = _effectiveTopicsContent;
    final deskItems = _resolveDeskBookItems(catalog);
    final groupedShelves = LibraryShelf.groupCatalog(catalog);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Global Library Search Bar + Saved Button
          Row(
            children: [
              Expanded(
                child: Card(
                  elevation: 0,
                  color: theme.colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: 0.5,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 4.0,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search, color: theme.colorScheme.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            style: TextStyle(
                              color: theme.colorScheme.onSurface,
                            ),
                            decoration: InputDecoration(
                              hintText:
                                  widget.searchHintText ??
                                  'Search books, saints & topics...',
                              hintStyle: TextStyle(
                                color: theme.colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.7),
                              ),
                              border: InputBorder.none,
                            ),
                            onChanged: (val) {
                              setState(() {
                                _searchQuery = val;
                              });
                              _performGlobalSearch(val);
                            },
                          ),
                        ),
                        if (_searchQuery.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.clear, size: 20),
                            tooltip: 'Clear search',
                            onPressed: () {
                              ++_searchSessionId;
                              setState(() {
                                _searchController.clear();
                                _searchQuery = '';
                                _isSearchingGlobal = false;
                                _globalSearchResults = [];
                              });
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (widget.searchTrailing != null) ...[
                const SizedBox(width: 8),
                widget.searchTrailing!,
              ],
            ],
          ),
          const SizedBox(height: 12),

          // Search Results View if Searching
          if (_searchQuery.trim().isNotEmpty) ...[
            LibrarySearchResultsView(
              searchQuery: _searchQuery,
              isLoading: _isSearchingGlobal,
              results: _globalSearchResults,
              catalog: catalog,
              onOpenReader: widget.onOpenReader,
            ),
            const SizedBox(height: 80),
          ] else ...[
            // Bookshelves | Topics segmented toggle
            if (topicsWidget != null) ...[
              SegmentedButton<LibraryBrowseMode>(
                key: const Key('library_mode_toggle'),
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment<LibraryBrowseMode>(
                    value: LibraryBrowseMode.shelves,
                    icon: Icon(Icons.shelves, size: 18),
                    label: Text(
                      'Bookshelves',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment<LibraryBrowseMode>(
                    value: LibraryBrowseMode.topics,
                    icon: Icon(Icons.explore_outlined, size: 18),
                    label: Text(
                      'Topics',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                selected: {_browseMode},
                onSelectionChanged: (selection) {
                  if (selection.isEmpty) return;
                  setState(() {
                    _browseMode = selection.first;
                  });
                },
              ),
              const SizedBox(height: 16),
            ],

            if (_browseMode == LibraryBrowseMode.topics &&
                topicsWidget != null) ...[
              topicsWidget,
              const SizedBox(height: 80),
            ] else ...[
              // "On Your Desk" face-out cover shelf (explicitly controlled, hidden when empty)
              if (deskItems.isNotEmpty) ...[
                LibraryBookshelfRow(
                  key: const Key('library_reading_desk_shelf'),
                  title: 'On Your Desk',
                  icon: Icons.auto_stories_rounded,
                  emphasizeHeader: true,
                  countLabel:
                      '${deskItems.length} ${deskItems.length == 1 ? 'BOOK' : 'BOOKS'}',
                  itemSpacing: 12.0,
                  children: deskItems.map((book) {
                    return LibraryBookCover(
                      bookItem: book,
                      readingPosition: _readingPositionFor(book.id),
                      ribbons: widget.ribbonsByBook[book.id] ?? const [],
                      onTap: () => _openBookSheet(context, book),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 22),
              ],

              // 4 Consolidated Horizontal Wooden Bookshelves
              for (final entry in groupedShelves.entries) ...[
                LibraryBookshelfRow(
                  key: ValueKey('library_shelf_${entry.key.name}'),
                  title: entry.key.title,
                  icon: entry.key.icon,
                  countLabel:
                      '${entry.value.length} ${entry.value.length == 1 ? 'WORK' : 'WORKS'}',
                  itemSpacing: 4.0,
                  children: entry.value.map((book) {
                    return LibraryBookSpine(
                      bookItem: book,
                      ribbons: widget.ribbonsByBook[book.id] ?? const [],
                      onTap: () => _openBookSheet(context, book),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 22),
              ],
              const SizedBox(height: 58),
            ],
          ],
        ],
      ),
    );
  }
}
