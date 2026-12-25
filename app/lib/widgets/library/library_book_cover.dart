import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/widgets/library/library_shelf_model.dart';
import 'package:twelve_stars/widgets/reader/reader_ribbons_widget.dart';

/// Face-out illuminated hardcover book widget used both on the "On Your Desk"
/// shelf and (in compact form) inside [LibraryBookDetailSheet].
class LibraryBookCover extends StatelessWidget {
  final LibraryBookItem bookItem;
  final BookReadingPosition? readingPosition;
  final List<LibraryRibbon> ribbons;
  final VoidCallback? onTap;
  final double width;
  final double height;
  final bool showFooterLabel;

  const LibraryBookCover({
    super.key,
    required this.bookItem,
    this.readingPosition,
    this.ribbons = const [],
    this.onTap,
    this.width = 104,
    this.height = 142,
    this.showFooterLabel = true,
  });

  static const double ribbonPeekOverflow = 10.0;

  String? _buildProgressFooter() {
    if (!showFooterLabel) return null;
    final pos = readingPosition;
    if (pos == null) {
      if (bookItem.isWeb) return 'Web Edition';
      final volCount = bookItem.volumes?.length ?? 0;
      if (volCount > 1) return '$volCount Volumes';
      return 'On Desk';
    }
    if (bookItem.isSeries && pos.volumeKey != null) {
      final vol = bookItem.resolveVolume(volumeKey: pos.volumeKey);
      if (vol != null) {
        return '${vol.shortName} · §${pos.sectionIndex + 1}';
      }
    }
    return 'Section ${pos.sectionIndex + 1}';
  }

  @override
  Widget build(BuildContext context) {
    final style = LibraryBookStyles.forBook(bookItem);
    final footerLabel = _buildProgressFooter();
    final isCompact = width < 85;
    final sortedRibbons = List<LibraryRibbon>.from(ribbons)
      ..sort((a, b) => a.ribbonIndex.compareTo(b.ribbonIndex));

    final Color hingeShadow = Color.lerp(
      style.bindingColor,
      Colors.black,
      style.isLightBinding ? 0.22 : 0.42,
    )!;
    final Color coverHighlight = Color.lerp(
      style.bindingColor,
      Colors.white,
      style.isLightBinding ? 0.16 : 0.08,
    )!;

    final coverBody = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(3),
          bottomLeft: Radius.circular(3),
          topRight: Radius.circular(8),
          bottomRight: Radius.circular(8),
        ),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            hingeShadow,
            coverHighlight,
            style.bindingColor,
            Color.lerp(style.bindingColor, Colors.black, 0.15)!,
          ],
          stops: const [0.0, 0.11, 0.24, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 8,
            offset: const Offset(2, 4),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: onTap != null
              ? ValueKey('desk_book_cover_${bookItem.id}')
              : null,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(3),
            bottomLeft: Radius.circular(3),
            topRight: Radius.circular(8),
            bottomRight: Radius.circular(8),
          ),
          onTap: onTap,
          child: SizedBox(
            width: width,
            height: height,
            child: ExcludeSemantics(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isCompact ? 9 : 12,
                  isCompact ? 7 : 9,
                  isCompact ? 7 : 9,
                  isCompact ? 7 : 9,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(
                      color: style.accentGold.withValues(alpha: 0.55),
                      width: 1,
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 4 : 6,
                      vertical: isCompact ? 5 : 7,
                    ),
                    child: MediaQuery.withClampedTextScaling(
                      minScaleFactor: 0.9,
                      maxScaleFactor: 1.15,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            size: isCompact ? 9 : 11,
                            color: style.accentGold,
                          ),
                          Expanded(
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  style.shortTitle,
                                  textAlign: TextAlign.center,
                                  maxLines: 3,
                                  style: TextStyle(
                                    fontFamily: 'CinzelDecorative',
                                    fontSize: isCompact ? 8.5 : 10.5,
                                    height: 1.24,
                                    fontWeight: FontWeight.w700,
                                    color: style.inkColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (footerLabel != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(
                                  alpha: style.isLightBinding ? 0.08 : 0.22,
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                footerLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w600,
                                  color: style.accentGold,
                                ),
                              ),
                            )
                          else
                            Icon(
                              Icons.auto_awesome,
                              size: isCompact ? 8 : 9,
                              color: style.accentGold.withValues(alpha: 0.7),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final widgetWithRibbons = Padding(
      padding: EdgeInsets.only(
        top: sortedRibbons.isNotEmpty ? ribbonPeekOverflow : 0,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (sortedRibbons.isNotEmpty)
            PositionedDirectional(
              top: -ribbonPeekOverflow + 1,
              end: 10,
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
                      width: 7,
                      height: ribbonPeekOverflow,
                      margin: const EdgeInsetsDirectional.only(start: 2),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(2),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          coverBody,
        ],
      ),
    );

    if (onTap == null) {
      return widgetWithRibbons;
    }

    final semanticsParts = <String>[
      bookItem.title,
      'on your reading desk',
      ?footerLabel,
      if (sortedRibbons.isNotEmpty)
        '${sortedRibbons.length} ${sortedRibbons.length == 1 ? 'ribbon' : 'ribbons'} placed',
    ];

    return Semantics(
      container: true,
      button: true,
      label: semanticsParts.join(', '),
      child: widgetWithRibbons,
    );
  }
}
