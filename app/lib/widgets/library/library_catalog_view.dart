import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/widgets/library/library_book_cover.dart';
import 'package:twelve_stars/widgets/library/library_book_detail_sheet.dart';
import 'package:twelve_stars/widgets/library/library_book_spine.dart';
import 'package:twelve_stars/widgets/library/library_bookshelf_row.dart';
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
  final Widget? trailingAction;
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
    this.trailingAction,
    this.header,
    this.topicsContent,
    required this.onOpenReader,
  });

  @override
  State<LibraryCatalogView> createState() => _LibraryCatalogViewState();
}

class _LibraryCatalogViewState extends State<LibraryCatalogView> {
  LibraryBrowseMode _browseMode = LibraryBrowseMode.shelves;
  bool _isOpeningBookSheet = false;

  List<LibraryBookItem> get _catalog =>
      widget.catalog ?? LibraryHelper.getCatalog();

  Widget? get _effectiveTopicsContent => widget.topicsContent ?? widget.header;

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
    final catalog = _catalog;
    final topicsWidget = _effectiveTopicsContent;
    final deskItems = _resolveDeskBookItems(catalog);
    final groupedShelves = LibraryShelf.groupCatalog(catalog);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Bookshelves | Topics segmented toggle + Saved action
          if (topicsWidget != null) ...[
            Row(
              children: [
                Expanded(
                  child: SegmentedButton<LibraryBrowseMode>(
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
                ),
                if (widget.trailingAction != null) ...[
                  const SizedBox(width: 8),
                  widget.trailingAction!,
                ],
              ],
            ),
            const SizedBox(height: 16),
          ] else if (widget.trailingAction != null) ...[
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: widget.trailingAction!,
            ),
            const SizedBox(height: 12),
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
      ),
    );
  }
}
