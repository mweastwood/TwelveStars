import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/widgets/library/library_shelf_model.dart';
import 'package:twelve_stars/widgets/reader/reader_ribbons_widget.dart';

/// Tactile leather/cloth book spine standing upright on a wooden bookshelf.
///
/// Displays upright horizontal serif typography, embossed double gold bands,
/// an optional Roman numeral badge for multi-volume works (or external-link
/// icon for web resources), and active PR #792 liturgical bookmark ribbons
/// peeking above the crown.
class LibraryBookSpine extends StatelessWidget {
  final LibraryBookItem bookItem;
  final List<LibraryRibbon> ribbons;
  final VoidCallback onTap;

  const LibraryBookSpine({
    super.key,
    required this.bookItem,
    this.ribbons = const [],
    required this.onTap,
  });

  static const double ribbonPeekOverflow = 10.0;

  @override
  Widget build(BuildContext context) {
    final style = LibraryBookStyles.forBook(bookItem);
    final volumeCount = bookItem.volumes?.length ?? 0;
    final romanBadge = volumeCount > 1
        ? LibraryBookStyles.toRomanNumeral(volumeCount)
        : null;

    final sortedRibbons = List<LibraryRibbon>.from(ribbons)
      ..sort((a, b) => a.ribbonIndex.compareTo(b.ribbonIndex));

    final semanticsParts = <String>[
      bookItem.title,
      if (bookItem.author.isNotEmpty) 'by ${bookItem.author}',
      if (volumeCount > 1) '$volumeCount volumes',
      if (bookItem.isWeb) 'external web resource',
      if (sortedRibbons.isNotEmpty)
        '${sortedRibbons.length} ${sortedRibbons.length == 1 ? 'ribbon' : 'ribbons'} placed',
    ];

    final Color leftHighlight = Color.lerp(
      style.bindingColor,
      Colors.white,
      style.isLightBinding ? 0.25 : 0.14,
    )!;
    final Color rightShadow = Color.lerp(
      style.bindingColor,
      Colors.black,
      style.isLightBinding ? 0.14 : 0.34,
    )!;

    return Semantics(
      container: true,
      button: true,
      label: semanticsParts.join(', '),
      child: Padding(
        padding: const EdgeInsets.only(top: ribbonPeekOverflow),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (sortedRibbons.isNotEmpty)
              PositionedDirectional(
                top: -ribbonPeekOverflow + 1,
                end: 7,
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: sortedRibbons.map((ribbon) {
                      final color =
                          (ribbon.ribbonIndex >= 0 &&
                              ribbon.ribbonIndex <
                                  ReaderRibbonsBar.ribbonColors.length)
                          ? ReaderRibbonsBar.ribbonColors[ribbon.ribbonIndex]
                          : ReaderRibbonsBar.ribbonColors.first;
                      return Container(
                        width: 6,
                        height: ribbonPeekOverflow,
                        margin: const EdgeInsetsDirectional.only(start: 2),
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(2),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.28),
                              blurRadius: 2,
                              offset: const Offset(0, -1),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4),
                  bottom: Radius.circular(2),
                ),
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    leftHighlight,
                    style.bindingColor,
                    style.bindingColor,
                    rightShadow,
                  ],
                  stops: const [0.0, 0.16, 0.78, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 4,
                    offset: const Offset(2, 2),
                  ),
                ],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: ValueKey('book_spine_${bookItem.id}'),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                    bottom: Radius.circular(2),
                  ),
                  onTap: onTap,
                  child: SizedBox(
                    width: style.spineWidth,
                    height: style.spineHeight,
                    child: ExcludeSemantics(
                      child: Stack(
                        children: [
                          // Subtle top & bottom double gilded bands
                          Positioned(
                            top: 9,
                            left: 3,
                            right: 3,
                            child: _GiltBand(color: style.accentGold),
                          ),
                          Positioned(
                            top: 14,
                            left: 3,
                            right: 3,
                            child: _GiltBand(
                              color: style.accentGold.withValues(alpha: 0.65),
                              height: 1.2,
                            ),
                          ),
                          Positioned(
                            bottom: 14,
                            left: 3,
                            right: 3,
                            child: _GiltBand(
                              color: style.accentGold.withValues(alpha: 0.65),
                              height: 1.2,
                            ),
                          ),
                          Positioned(
                            bottom: 9,
                            left: 3,
                            right: 3,
                            child: _GiltBand(color: style.accentGold),
                          ),
                          // Upright serif spine lettering + footer badge
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 19, 4, 18),
                            child: MediaQuery.withClampedTextScaling(
                              minScaleFactor: 0.9,
                              maxScaleFactor: 1.15,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Center(
                                      child: Text(
                                        style.shortTitle,
                                        textAlign: TextAlign.center,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          height: 1.16,
                                          fontWeight: FontWeight.w700,
                                          color: style.inkColor,
                                          letterSpacing: 0.15,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (romanBadge != null)
                                    Text(
                                      romanBadge,
                                      maxLines: 1,
                                      style: TextStyle(
                                        fontFamily: 'CinzelDecorative',
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
                                        color: style.accentGold,
                                      ),
                                    )
                                  else if (bookItem.isWeb)
                                    Icon(
                                      Icons.open_in_new_rounded,
                                      size: 10,
                                      color: style.accentGold,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GiltBand extends StatelessWidget {
  final Color color;
  final double height;

  const _GiltBand({required this.color, this.height = 1.8});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.22),
            color.withValues(alpha: 0.92),
            color.withValues(alpha: 0.22),
          ],
        ),
      ),
    );
  }
}
