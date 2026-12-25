import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/catalog/library_annotation_resolver.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/widgets/library/library_comments_view.dart';
import 'package:twelve_stars/widgets/library/library_favorites_view.dart';

class LibrarySavedSheet extends StatefulWidget {
  final ScrollController? scrollController;
  final List<LibraryBookItem>? catalog;
  final String? filterBookId;
  final String? title;
  final List<LibraryBookmark> favorites;
  final bool loadingFavorites;
  final List<UserComment> comments;
  final bool loadingComments;
  final VoidCallback? onFavoritesChanged;
  final VoidCallback? onCommentsChanged;
  final void Function(
    LibraryBookItem book, {
    String? volumeKey,
    String? assetPath,
    int? sectionIndex,
    String? sectionId,
    int? itemIndex,
    int? subIndex,
    int? questionNumber,
  })
  onOpenReader;

  const LibrarySavedSheet({
    super.key,
    this.scrollController,
    this.catalog,
    this.filterBookId,
    this.title,
    required this.favorites,
    required this.loadingFavorites,
    required this.comments,
    required this.loadingComments,
    this.onFavoritesChanged,
    this.onCommentsChanged,
    required this.onOpenReader,
  });

  @override
  State<LibrarySavedSheet> createState() => _LibrarySavedSheetState();
}

class _LibrarySavedSheetState extends State<LibrarySavedSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _activeTabIndex = 0;
  late List<LibraryBookmark> _favorites;
  late List<UserComment> _comments;
  late bool _loadingFavorites;
  late bool _loadingComments;

  List<LibraryBookItem> get _effectiveCatalog =>
      widget.catalog ?? LibraryHelper.getCatalog();

  String? get _canonicalFilterBookId {
    final raw = widget.filterBookId;
    if (raw == null || raw.isEmpty) return null;
    return canonicalLibraryBookId(raw, _effectiveCatalog);
  }

  List<LibraryBookmark> _applyBookFilterToFavorites(
    List<LibraryBookmark> items,
  ) {
    final filterId = _canonicalFilterBookId;
    if (filterId == null) return List.from(items);
    final catalog = _effectiveCatalog;
    return items
        .where((f) => canonicalLibraryBookId(f.documentId, catalog) == filterId)
        .toList();
  }

  List<UserComment> _applyBookFilterToComments(List<UserComment> items) {
    final filterId = _canonicalFilterBookId;
    if (filterId == null) return List.from(items);
    final catalog = _effectiveCatalog;
    return items
        .where((c) => canonicalLibraryBookId(c.documentId, catalog) == filterId)
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(_handleTabChanged);
    _favorites = _applyBookFilterToFavorites(widget.favorites);
    _comments = _applyBookFilterToComments(widget.comments);
    _loadingFavorites = widget.loadingFavorites;
    _loadingComments = widget.loadingComments;
  }

  void _handleTabChanged() {
    if (_tabController.index != _activeTabIndex && mounted) {
      setState(() {
        _activeTabIndex = _tabController.index;
      });
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(LibrarySavedSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    final catalogChanged = !listEquals(oldWidget.catalog, widget.catalog);
    if (!listEquals(oldWidget.favorites, widget.favorites) ||
        oldWidget.filterBookId != widget.filterBookId ||
        catalogChanged) {
      _favorites = _applyBookFilterToFavorites(widget.favorites);
    }
    if (!listEquals(oldWidget.comments, widget.comments) ||
        oldWidget.filterBookId != widget.filterBookId ||
        catalogChanged) {
      _comments = _applyBookFilterToComments(widget.comments);
    }
    if (oldWidget.loadingFavorites != widget.loadingFavorites) {
      _loadingFavorites = widget.loadingFavorites;
    }
    if (oldWidget.loadingComments != widget.loadingComments) {
      _loadingComments = widget.loadingComments;
    }
  }

  Future<void> _refreshFavorites() async {
    setState(() => _loadingFavorites = true);
    try {
      final favs = await BibleDatabaseHelper.db.getLibraryBookmarks();
      if (mounted) {
        setState(() {
          _favorites = _applyBookFilterToFavorites(favs);
          _loadingFavorites = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingFavorites = false);
    }
    widget.onFavoritesChanged?.call();
  }

  Future<void> _refreshComments() async {
    setState(() => _loadingComments = true);
    try {
      final nonBibleComments = await BibleDatabaseHelper.db
          .getLibraryComments();
      if (mounted) {
        setState(() {
          _comments = _applyBookFilterToComments(nonBibleComments);
          _loadingComments = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingComments = false);
    }
    widget.onCommentsChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Center(
          child: Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
          child: Row(
            children: [
              Icon(
                Icons.bookmarks_rounded,
                color: theme.colorScheme.primary,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.title ?? 'Saved in Library',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Favorites'),
            Tab(text: 'Comments'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              LibraryFavoritesView(
                catalog: widget.catalog,
                favorites: _favorites,
                isLoading: _loadingFavorites,
                onRefresh: _refreshFavorites,
                scrollController: _activeTabIndex == 0
                    ? widget.scrollController
                    : null,
                onOpenReader: widget.onOpenReader,
                emptyTitle: widget.filterBookId != null
                    ? 'No favorite passages saved in this book yet.'
                    : null,
              ),
              LibraryCommentsView(
                catalog: widget.catalog,
                comments: _comments,
                isLoading: _loadingComments,
                onRefresh: _refreshComments,
                scrollController: _activeTabIndex == 1
                    ? widget.scrollController
                    : null,
                onOpenReader: widget.onOpenReader,
                emptyTitle: widget.filterBookId != null
                    ? 'No comments in this book yet.'
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
