import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/thematic_bookmark_helper.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/widgets/library/library_book_cover.dart';
import 'package:twelve_stars/widgets/library/library_shelf_model.dart';

/// Compact gilded "Today's Passage" folio banner shown at the top of the
/// unified Library canvas, directly above "On Your Desk" and the wooden
/// bookshelves.
///
/// Styled in the featured work's exact [LibraryBookStyles] binding palette with
/// its miniature [LibraryBookCover]. Tapping anywhere launches the vertical
/// Illuminated Folio passage reader starting on [passage].
class LibraryDailyFolioBanner extends StatelessWidget {
  final ThematicPassage passage;
  final List<LibraryBookItem>? catalog;
  final VoidCallback onOpenPassages;

  const LibraryDailyFolioBanner({
    super.key,
    required this.passage,
    this.catalog,
    required this.onOpenPassages,
  });

  LibraryBookItem _resolveBook() {
    final target = ThematicBookmarkHelper.resolveReaderLaunchTarget(
      passage,
      catalog: catalog,
      fallbackIfMissing: true,
    );
    if (target != null) return target.bookItem;
    return LibraryBookItem(
      id: passage.bookId,
      title: passage.bookTitle,
      subtitle: '',
      category: 'Spiritual Classics',
      author: passage.author,
      authorSaintId: passage.authorSaintId,
      description: '',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bookItem = _resolveBook();
    final style = LibraryBookStyles.forBook(bookItem);

    final Color cardBg = isDark
        ? theme.colorScheme.surfaceContainerLow
        : const Color(0xFFFDF8EE);
    final Color accentColor = isDark
        ? const Color(0xFFE8C87A)
        : (style.isLightBinding ? style.accentGold : style.bindingColor);
    final Color borderColor = isDark
        ? const Color(0xFFE8C87A).withValues(alpha: 0.24)
        : accentColor.withValues(alpha: 0.24);

    final rawQuote =
        (passage.keyExcerpt.isNotEmpty ? passage.keyExcerpt : passage.fullText)
            .trim();
    final startsWithQuote =
        rawQuote.isNotEmpty &&
        const {'"', '“', "'", '‘', '«'}.contains(rawQuote[0]);
    final displayQuote = startsWithQuote ? rawQuote : '“$rawQuote”';
    final author = ThematicBookmarkHelper.formatDisplayAuthor(passage.author);

    return Semantics(
      button: true,
      excludeSemantics: true,
      label:
          "Today's Passage from ${passage.bookTitle} by $author. Tap to swipe passages.",
      child: Material(
        color: cardBg,
        elevation: isDark ? 0 : 1,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('library_daily_folio_banner'),
          onTap: onOpenPassages,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Thin gilded binding accent strip along top edge
              Container(
                height: 3.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      style.bindingColor,
                      const Color(0xFFE8C87A),
                      style.bindingColor,
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header: Today's Passage + Swipe Passages pill
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 14,
                                color: accentColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                "TODAY'S PASSAGE",
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.15,
                                  color: accentColor,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: style.bindingColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: style.accentGold.withValues(alpha: 0.55),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Swipe Passages',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: style.inkColor,
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Icon(
                                  Icons.north_east_rounded,
                                  size: 12,
                                  color: style.inkColor,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Mini Cover + 2-line quote preview + attribution
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        LibraryBookCover(
                          bookItem: bookItem,
                          width: 40,
                          height: 54,
                          showFooterLabel: false,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayQuote,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  height: 1.38,
                                  fontWeight: FontWeight.w500,
                                  color: theme.colorScheme.onSurface,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 5),
                              Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: author,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: accentColor,
                                          ),
                                    ),
                                    TextSpan(
                                      text: ' · ${passage.bookTitle}',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontStyle: FontStyle.italic,
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
