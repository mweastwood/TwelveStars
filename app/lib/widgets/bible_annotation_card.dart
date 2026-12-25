import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_citation_parser.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/catalog/library_annotation_resolver.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/reader/bible_reader_adapter.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/widgets/reader/reader_annotation_chip.dart';

enum BibleAnnotationType { favorite, comment }

class BibleAnnotationItem {
  final int bookNumber;
  final String bookName;
  final int chapter;
  final int startVerse;
  final int endVerse;
  final String textPreview;
  final BibleAnnotationType type;
  final FavoritePassage? favorite;
  final UserComment? comment;
  final DateTime createdAt;

  BibleAnnotationItem({
    required this.bookNumber,
    required this.bookName,
    required this.chapter,
    required this.startVerse,
    required this.endVerse,
    required this.textPreview,
    required this.type,
    this.favorite,
    this.comment,
    required this.createdAt,
  });

  String formatCitation([BibleNumberingSystem? numberingSystem]) {
    final effectiveSystem =
        numberingSystem ??
        UserSettingsController.instance.value.bibleNumberingSystem;
    final effectiveEndVerse = type == BibleAnnotationType.favorite
        ? endVerse
        : startVerse;
    return BibleReaderAdapter.formatPassageCitation(
      bookNumber: bookNumber,
      bookName: bookName,
      startChapter: chapter,
      startVerse: startVerse,
      endChapter: chapter,
      endVerse: effectiveEndVerse,
      numberingSystem: effectiveSystem,
    );
  }

  String get citation => formatCitation();
}

/// Unified model for a Library favorite ([LibraryBookmark]) or Library note
/// ([UserComment]) displayed in the shared Notes & Favorites screen.
class LibraryAnnotationItem {
  final String canonicalBookId;
  final String bookTitle;
  final String citation;
  final String textPreview;
  final BibleAnnotationType type;
  final LibraryBookmark? bookmark;
  final UserComment? comment;
  final ResolvedLibraryAnnotation resolved;
  final int sectionIndex;
  final DateTime createdAt;

  const LibraryAnnotationItem({
    required this.canonicalBookId,
    required this.bookTitle,
    required this.citation,
    required this.textPreview,
    required this.type,
    this.bookmark,
    this.comment,
    required this.resolved,
    required this.sectionIndex,
    required this.createdAt,
  });

  factory LibraryAnnotationItem.fromBookmark(
    LibraryBookmark bookmark,
    List<LibraryBookItem> catalog,
  ) {
    final resolved = resolveLibraryAnnotation(
      documentId: bookmark.documentId,
      nodeId: bookmark.nodeId,
      catalog: catalog,
    );
    final canonicalId =
        resolved.book?.id ??
        canonicalLibraryBookId(bookmark.documentId, catalog);
    final bookTitle = resolved.book?.title ?? bookmark.documentId;
    final parts = bookmark.textPreview.split('\n');
    final firstLine = parts.first.trim();
    final citation = firstLine.isNotEmpty ? firstLine : bookTitle;
    final preview = parts.length > 1 ? parts.sublist(1).join(' ').trim() : '';

    return LibraryAnnotationItem(
      canonicalBookId: canonicalId,
      bookTitle: bookTitle,
      citation: citation,
      textPreview: preview,
      type: BibleAnnotationType.favorite,
      bookmark: bookmark,
      resolved: resolved,
      sectionIndex: bookmark.sectionIndex,
      createdAt: bookmark.createdAt,
    );
  }

  factory LibraryAnnotationItem.fromComment(
    UserComment comment,
    List<LibraryBookItem> catalog,
  ) {
    final resolved = resolveLibraryAnnotation(
      documentId: comment.documentId,
      nodeId: comment.nodeId,
      catalog: catalog,
    );
    final canonicalId =
        resolved.book?.id ??
        canonicalLibraryBookId(comment.documentId, catalog);
    final book = resolved.book;
    final bookTitle = book?.title ?? comment.documentId;
    String citation = bookTitle;
    final headerVol = book?.resolveVolume(
      volumeKey: resolved.volumeKey,
      fallbackToFirst: false,
    );
    if (book != null && headerVol != null) {
      citation = '${book.title} (${headerVol.shortName})';
    }

    return LibraryAnnotationItem(
      canonicalBookId: canonicalId,
      bookTitle: bookTitle,
      citation: citation,
      textPreview: (comment.textPreview ?? '').trim(),
      type: BibleAnnotationType.comment,
      comment: comment,
      resolved: resolved,
      sectionIndex: comment.sectionIndex,
      createdAt: comment.createdAt,
    );
  }

  int get recordId => bookmark?.id ?? comment?.id ?? 0;
}

/// Shared card layout for both Bible and Library favorites and notes.
class ReaderAnnotationCard extends StatelessWidget {
  final Key? cardKey;
  final String citation;
  final IconData? leadingIcon;
  final BibleAnnotationType type;
  final String textPreview;
  final String? commentText;
  final VoidCallback? onOpen;
  final VoidCallback? onCopy;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const ReaderAnnotationCard({
    super.key,
    this.cardKey,
    required this.citation,
    this.leadingIcon,
    required this.type,
    required this.textPreview,
    this.commentText,
    this.onOpen,
    this.onCopy,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isFav = type == BibleAnnotationType.favorite;

    return Card(
      key: cardKey,
      margin: const EdgeInsets.only(bottom: 12.0),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(12.0),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row: Optional Source Icon + Citation + Badge
              Row(
                children: [
                  if (leadingIcon != null) ...[
                    Icon(
                      leadingIcon,
                      size: 16,
                      color: theme.colorScheme.primary.withValues(alpha: 0.8),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      citation,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  isFav
                      ? const ReaderAnnotationChip.favorite(label: 'Favorite')
                      : ReaderAnnotationChip.comments(label: 'Note'),
                ],
              ),
              const SizedBox(height: 10.0),

              // Quoted Passage Preview
              if (textPreview.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 8.0,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.35,
                    ),
                    borderRadius: BorderRadius.circular(8.0),
                    border: Border(
                      left: BorderSide(
                        color: theme.colorScheme.primary.withValues(alpha: 0.6),
                        width: 3.0,
                      ),
                    ),
                  ),
                  child: Text(
                    '"$textPreview"',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontStyle: FontStyle.italic,
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ),

              // Personal Note Block (if comment)
              if (commentText != null) ...[
                const SizedBox(height: 10.0),
                Row(
                  children: [
                    Icon(
                      Icons.edit_note_rounded,
                      size: 16,
                      color: theme.colorScheme.secondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Personal Reflection',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4.0),
                Text(
                  commentText!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ],

              const SizedBox(height: 8.0),
              const Divider(height: 16),

              // Action buttons footer
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: onOpen,
                    icon: const Icon(Icons.menu_book_rounded, size: 16),
                    label: const Text('Open'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy',
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    visualDensity: VisualDensity.compact,
                    onPressed: onCopy,
                  ),
                  if (type == BibleAnnotationType.comment)
                    IconButton(
                      tooltip: 'Edit note',
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      visualDensity: VisualDensity.compact,
                      onPressed: onEdit,
                    ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: theme.colorScheme.error,
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BibleAnnotationCard extends StatelessWidget {
  final BibleAnnotationItem item;
  final bool showSourceIcon;
  final VoidCallback? onOpen;
  final VoidCallback? onCopy;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const BibleAnnotationCard({
    super.key,
    required this.item,
    this.showSourceIcon = false,
    this.onOpen,
    this.onCopy,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ReaderAnnotationCard(
      cardKey: Key(
        'bible_annotation_${item.type.name}_${item.bookNumber}_${item.chapter}_${item.startVerse}',
      ),
      citation: item.citation,
      leadingIcon: showSourceIcon ? Icons.menu_book_rounded : null,
      type: item.type,
      textPreview: item.textPreview,
      commentText: item.comment?.commentText,
      onOpen: onOpen,
      onCopy: onCopy,
      onEdit: onEdit,
      onDelete: onDelete,
    );
  }
}

class LibraryAnnotationCard extends StatelessWidget {
  final LibraryAnnotationItem item;
  final bool showSourceIcon;
  final VoidCallback? onOpen;
  final VoidCallback? onCopy;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const LibraryAnnotationCard({
    super.key,
    required this.item,
    this.showSourceIcon = false,
    this.onOpen,
    this.onCopy,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ReaderAnnotationCard(
      cardKey: Key(
        'library_annotation_${item.type.name}_${item.canonicalBookId}_${item.recordId}',
      ),
      citation: item.citation,
      leadingIcon: showSourceIcon ? Icons.library_books_rounded : null,
      type: item.type,
      textPreview: item.textPreview,
      commentText: item.comment?.commentText,
      onOpen: onOpen,
      onCopy: onCopy,
      onEdit: onEdit,
      onDelete: onDelete,
    );
  }
}
