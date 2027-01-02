import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/bible_numbering_mapper.dart';
import 'package:twelve_stars/widgets/bible_annotation_card.dart';

enum BibleNotesScope { chapter, book, all }

enum NotesCorpus { bible, library }

enum LibraryNotesScope { book, all }

/// Book filter option displayed in the Library book dropdown of
/// [BibleNotesFilterHeader].
class LibraryNotesBookOption {
  final String bookId;
  final String title;

  const LibraryNotesBookOption({required this.bookId, required this.title});
}

/// Search bar, source & type FilterChips (`Bible`, `Library`, `Favorites`,
/// `Notes`), contextual book/chapter pickers, and breadcrumb scope path for
/// `BibleNotesScreen` (`NotesAndFavoritesScreen`).
class BibleNotesFilterHeader extends StatelessWidget {
  /// Active source filter (`null` = All merged Bible + Library).
  final NotesCorpus? corpus;
  final ValueChanged<NotesCorpus?>? onCorpusChanged;
  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchCleared;
  final BibleNotesScope scope;
  final BibleBook? activeBook;
  final int? activeChapter;
  final BibleNumberingSystem numberingSystem;
  final LibraryNotesScope libraryScope;
  final String? activeLibraryBookId;
  final String? activeLibraryBookTitle;
  final List<LibraryNotesBookOption> libraryBookOptions;
  final BibleAnnotationType? selectedTypeFilter;
  final int bibleCount;
  final int libraryCount;
  final int favCount;
  final int noteCount;
  final int allCount;
  final int bookCount;
  final int chapterCount;
  final ValueChanged<BibleBook?> onBookChanged;
  final ValueChanged<int?> onChapterChanged;
  final VoidCallback onSelectBibleScope;
  final VoidCallback onSelectBookScope;
  final ValueChanged<String?>? onLibraryBookChanged;
  final VoidCallback? onSelectAllLibraryScope;
  final ValueChanged<BibleAnnotationType> onToggleTypeFilter;

  const BibleNotesFilterHeader({
    super.key,
    this.corpus,
    this.onCorpusChanged,
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onSearchCleared,
    required this.scope,
    required this.activeBook,
    required this.activeChapter,
    this.numberingSystem = BibleNumberingSystem.vulgate,
    this.libraryScope = LibraryNotesScope.all,
    this.activeLibraryBookId,
    this.activeLibraryBookTitle,
    this.libraryBookOptions = const [],
    required this.selectedTypeFilter,
    this.bibleCount = 0,
    this.libraryCount = 0,
    required this.favCount,
    required this.noteCount,
    required this.allCount,
    required this.bookCount,
    required this.chapterCount,
    required this.onBookChanged,
    required this.onChapterChanged,
    required this.onSelectBibleScope,
    required this.onSelectBookScope,
    this.onLibraryBookChanged,
    this.onSelectAllLibraryScope,
    required this.onToggleTypeFilter,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBible = corpus == NotesCorpus.bible;
    final isLibrary = corpus == NotesCorpus.library;

    final searchHint = switch (corpus) {
      NotesCorpus.bible => 'Search notes, favorites, or verses...',
      NotesCorpus.library => 'Search notes, favorites, or books...',
      null => 'Search notes, favorites, verses, or books...',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Search Bar
          TextField(
            key: const Key('bible_notes_search_field'),
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: searchHint,
              prefixIcon: Icon(AppAdaptiveIcons.search(context)),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: onSearchCleared,
                    )
                  : null,
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.5,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 10.0,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.0),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10.0),

          // 2. Unified Filter Chips (Bible, Library, Favorites, Notes)
          Wrap(
            key: const Key('notes_filter_chips_bar'),
            spacing: 6.0,
            runSpacing: 6.0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (onCorpusChanged != null) ...[
                FilterChip(
                  key: const Key('filter_bible_chip'),
                  showCheckmark: false,
                  visualDensity: const VisualDensity(
                    horizontal: -2,
                    vertical: -2,
                  ),
                  labelPadding: const EdgeInsets.only(right: 4),
                  avatar: Icon(
                    isBible
                        ? Icons.menu_book_rounded
                        : Icons.menu_book_outlined,
                    size: 16,
                    color: isBible
                        ? theme.colorScheme.onPrimaryContainer
                        : theme.colorScheme.outline,
                  ),
                  label: Text('Bible ($bibleCount)'),
                  selected: isBible,
                  onSelected: (_) =>
                      onCorpusChanged!(isBible ? null : NotesCorpus.bible),
                ),
                FilterChip(
                  key: const Key('filter_library_chip'),
                  showCheckmark: false,
                  visualDensity: const VisualDensity(
                    horizontal: -2,
                    vertical: -2,
                  ),
                  labelPadding: const EdgeInsets.only(right: 4),
                  avatar: Icon(
                    isLibrary
                        ? Icons.library_books_rounded
                        : Icons.library_books_outlined,
                    size: 16,
                    color: isLibrary
                        ? theme.colorScheme.onPrimaryContainer
                        : theme.colorScheme.outline,
                  ),
                  label: Text('Library ($libraryCount)'),
                  selected: isLibrary,
                  onSelected: (_) =>
                      onCorpusChanged!(isLibrary ? null : NotesCorpus.library),
                ),
              ],
              ..._buildTypeFilterChips(theme),
            ],
          ),

          // 3. Contextual Scope Dropdown(s) & Breadcrumbs when filtered to Bible or Library
          if (isBible) ...[
            const SizedBox(height: 10.0),
            _buildBibleDropdownRow(theme),
            const SizedBox(height: 8.0),
            _buildBibleBreadcrumbPath(theme),
          ] else if (isLibrary) ...[
            const SizedBox(height: 10.0),
            _buildLibraryBookDropdown(theme),
            const SizedBox(height: 8.0),
            _buildLibraryBreadcrumbPath(theme),
          ],
        ],
      ),
    );
  }

  Widget _buildLibraryBookDropdown(ThemeData theme) {
    final selectedValue =
        libraryScope == LibraryNotesScope.book &&
            activeLibraryBookId != null &&
            libraryBookOptions.any((o) => o.bookId == activeLibraryBookId)
        ? activeLibraryBookId
        : null;

    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10.0),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          key: const Key('library_notes_book_dropdown'),
          value: selectedValue,
          isDense: true,
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, size: 20),
          hint: const Text('All Books', overflow: TextOverflow.ellipsis),
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('All Books', overflow: TextOverflow.ellipsis),
            ),
            ...libraryBookOptions.map(
              (opt) => DropdownMenuItem<String?>(
                value: opt.bookId,
                child: Text(opt.title, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: onLibraryBookChanged,
        ),
      ),
    );
  }

  Widget _buildBibleDropdownRow(ThemeData theme) {
    final isChapterDropdownDisabled =
        scope == BibleNotesScope.all || activeBook == null;

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.5,
              ),
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<BibleBook?>(
                key: const Key('bible_notes_book_dropdown'),
                value: scope == BibleNotesScope.all ? null : activeBook,
                isDense: true,
                isExpanded: true,
                icon: const Icon(Icons.arrow_drop_down, size: 20),
                hint: const Text('All Books', overflow: TextOverflow.ellipsis),
                items: [
                  const DropdownMenuItem<BibleBook?>(
                    value: null,
                    child: Text('All Books', overflow: TextOverflow.ellipsis),
                  ),
                  ...catholicBooks.map(
                    (book) => DropdownMenuItem<BibleBook?>(
                      value: book,
                      child: Text(
                        book.bookName,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: onBookChanged,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8.0),
        Expanded(
          flex: 2,
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: isChapterDropdownDisabled ? 0.2 : 0.5,
              ),
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int?>(
                key: const Key('bible_notes_chapter_dropdown'),
                value: scope == BibleNotesScope.chapter ? activeChapter : null,
                isDense: true,
                isExpanded: true,
                icon: const Icon(Icons.arrow_drop_down, size: 20),
                hint: const Text('Chapter', overflow: TextOverflow.ellipsis),
                disabledHint: Text(
                  'Chapter',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: theme.colorScheme.outline),
                ),
                items: isChapterDropdownDisabled
                    ? null
                    : [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text(
                            'All Chapters',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ...List.generate(activeBook!.chaptersCount, (index) {
                          final chapNum = index + 1;
                          final chapLabel =
                              BibleVerseResolver.formatChapterPickerLabel(
                                bookNumber: activeBook!.bookNumber,
                                chapter: chapNum,
                                numberingSystem: numberingSystem,
                              );
                          return DropdownMenuItem<int?>(
                            value: chapNum,
                            child: Text(
                              'Ch. $chapLabel',
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }),
                      ],
                onChanged: isChapterDropdownDisabled ? null : onChapterChanged,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLibraryBreadcrumbPath(ThemeData theme) {
    final isScopedToBook =
        libraryScope == LibraryNotesScope.book && activeLibraryBookId != null;

    return SingleChildScrollView(
      key: const Key('library_notes_scope_bar'),
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (onCorpusChanged != null) ...[
            InkWell(
              key: const Key('breadcrumb_all'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => onCorpusChanged!(null),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6.0,
                  vertical: 4.0,
                ),
                child: Text(
                  'All',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: theme.colorScheme.outline,
              ),
            ),
          ],
          Tooltip(
            message: 'All Library ($allCount)',
            child: InkWell(
              key: const Key('breadcrumb_library'),
              borderRadius: BorderRadius.circular(8),
              onTap: isScopedToBook ? onSelectAllLibraryScope : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6.0,
                  vertical: 4.0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.library_books_rounded,
                      size: 16,
                      color: !isScopedToBook
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Library',
                      style: TextStyle(
                        fontWeight: !isScopedToBook
                            ? FontWeight.bold
                            : FontWeight.w600,
                        color: !isScopedToBook
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.primary,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isScopedToBook) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: theme.colorScheme.outline,
              ),
            ),
            Tooltip(
              message:
                  '${activeLibraryBookTitle ?? activeLibraryBookId} ($bookCount)',
              child: Padding(
                key: const Key('breadcrumb_library_book'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 6.0,
                  vertical: 4.0,
                ),
                child: Text(
                  activeLibraryBookTitle ?? activeLibraryBookId!,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBibleBreadcrumbPath(ThemeData theme) {
    final canWalkToBible = scope != BibleNotesScope.all;
    final canWalkToBook = scope == BibleNotesScope.chapter;

    return SingleChildScrollView(
      key: const Key('bible_notes_scope_segmented_button'),
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (onCorpusChanged != null) ...[
            InkWell(
              key: const Key('breadcrumb_all'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => onCorpusChanged!(null),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6.0,
                  vertical: 4.0,
                ),
                child: Text(
                  'All',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: theme.colorScheme.outline,
              ),
            ),
          ],

          // 1. Bible Crumb
          Tooltip(
            message: 'All Bible ($allCount)',
            child: InkWell(
              key: const Key('breadcrumb_bible'),
              borderRadius: BorderRadius.circular(8),
              onTap: canWalkToBible ? onSelectBibleScope : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6.0,
                  vertical: 4.0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.menu_book_rounded,
                      size: 16,
                      color: scope == BibleNotesScope.all
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Bible',
                      style: TextStyle(
                        fontWeight: scope == BibleNotesScope.all
                            ? FontWeight.bold
                            : FontWeight.w600,
                        color: scope == BibleNotesScope.all
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.primary,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. Book Crumb
          if (activeBook != null && scope != BibleNotesScope.all) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: theme.colorScheme.outline,
              ),
            ),
            Tooltip(
              message: '${activeBook!.bookName} ($bookCount)',
              child: InkWell(
                key: const Key('breadcrumb_book'),
                borderRadius: BorderRadius.circular(8),
                onTap: canWalkToBook ? onSelectBookScope : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6.0,
                    vertical: 4.0,
                  ),
                  child: Text(
                    activeBook!.bookName,
                    style: TextStyle(
                      fontWeight: scope == BibleNotesScope.book
                          ? FontWeight.bold
                          : FontWeight.w600,
                      color: scope == BibleNotesScope.book
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.primary,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ),
            ),
          ],

          // 3. Chapter Crumb
          if (activeChapter != null && scope == BibleNotesScope.chapter) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: theme.colorScheme.outline,
              ),
            ),
            Builder(
              builder: (context) {
                final chapLabel = activeBook != null
                    ? BibleVerseResolver.formatChapterPickerLabel(
                        bookNumber: activeBook!.bookNumber,
                        chapter: activeChapter!,
                        numberingSystem: numberingSystem,
                      )
                    : '$activeChapter';
                return Tooltip(
                  message: 'Chapter $chapLabel ($chapterCount)',
                  child: InkWell(
                    key: const Key('breadcrumb_chapter'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6.0,
                        vertical: 4.0,
                      ),
                      child: Text(
                        'Chapter $chapLabel',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildTypeFilterChips(ThemeData theme) {
    final isFavoritesSelected =
        selectedTypeFilter == BibleAnnotationType.favorite;
    final isNotesSelected = selectedTypeFilter == BibleAnnotationType.comment;

    return [
      FilterChip(
        key: const Key('filter_favorites_chip'),
        showCheckmark: false,
        visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
        labelPadding: const EdgeInsets.only(right: 4),
        avatar: Icon(
          isFavoritesSelected ? Icons.star_rounded : Icons.star_border_rounded,
          size: 16,
          color: isFavoritesSelected
              ? theme.colorScheme.onPrimaryContainer
              : theme.colorScheme.outline,
        ),
        label: Text('Favorites ($favCount)'),
        selected: isFavoritesSelected,
        onSelected: (_) => onToggleTypeFilter(BibleAnnotationType.favorite),
      ),
      FilterChip(
        key: const Key('filter_notes_chip'),
        showCheckmark: false,
        visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
        labelPadding: const EdgeInsets.only(right: 4),
        avatar: Icon(
          isNotesSelected ? Icons.comment_rounded : Icons.comment_outlined,
          size: 16,
          color: isNotesSelected
              ? theme.colorScheme.onSecondaryContainer
              : theme.colorScheme.outline,
        ),
        label: Text('Notes ($noteCount)'),
        selected: isNotesSelected,
        onSelected: (_) => onToggleTypeFilter(BibleAnnotationType.comment),
      ),
    ];
  }
}
