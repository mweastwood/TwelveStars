import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/reader/library_reader_adapter.dart';
import 'package:twelve_stars/widgets/reader/bible_ribbons_widget.dart';

/// Four liturgical bookmark ribbon tabs (Red, Gold, Green, Purple) hanging from
/// the top edge of the Library reader, matching [BibleRibbonsWidget].
class LibraryRibbonsWidget extends StatelessWidget {
  final List<LibraryRibbon>? ribbons;
  final List<BaltimoreVolume>? volumes;
  final void Function(int ribbonIndex, LibraryRibbon? ribbon) onRibbonTap;
  final void Function(int ribbonIndex) onRibbonLongPress;

  static const List<Color> ribbonColors = BibleRibbonsWidget.ribbonColors;
  static const List<String> ribbonNames = BibleRibbonsWidget.ribbonNames;

  const LibraryRibbonsWidget({
    super.key,
    this.ribbons,
    this.volumes,
    required this.onRibbonTap,
    required this.onRibbonLongPress,
  });

  String _formatTooltip(int index, LibraryRibbon? ribbon) {
    final ribbonName = ribbonNames[index];
    if (ribbon == null) {
      return 'Ribbon ${index + 1}: Unassigned (Long press to set)';
    }

    String? volumeLabel;
    if (volumes != null &&
        ribbon.volumeKey != null &&
        ribbon.volumeKey!.isNotEmpty) {
      for (final vol in volumes!) {
        if (vol.volumeKey == ribbon.volumeKey) {
          volumeLabel = vol.shortName.isNotEmpty ? vol.shortName : vol.name;
          break;
        }
      }
    }

    final sectionLabel =
        (ribbon.sectionTitle != null && ribbon.sectionTitle!.trim().isNotEmpty)
        ? ribbon.sectionTitle!.trim()
        : 'Section ${ribbon.sectionIndex + 1}';

    final location = (volumeLabel != null && volumeLabel.isNotEmpty)
        ? '$volumeLabel · $sectionLabel'
        : sectionLabel;
    return '$ribbonName: $location';
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: 13.0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(ribbonColors.length, (index) {
            LibraryRibbon? ribbon;
            if (ribbons != null) {
              for (final r in ribbons!) {
                if (r.ribbonIndex == index) {
                  ribbon = r;
                  break;
                }
              }
            }

            final isAssigned = ribbon != null;
            final color = ribbonColors[index];
            final tooltipMessage = _formatTooltip(index, ribbon);

            return Semantics(
              button: true,
              label: tooltipMessage,
              child: Tooltip(
                message: tooltipMessage,
                triggerMode: TooltipTriggerMode.manual,
                excludeFromSemantics: true,
                child: GestureDetector(
                  key: Key('library_ribbon_$index'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onRibbonTap(index, ribbon),
                  onLongPress: () => onRibbonLongPress(index),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 3.0,
                    ),
                    child: PhysicalShape(
                      clipper: const RibbonClipper(),
                      clipBehavior: Clip.antiAlias,
                      elevation: isAssigned ? 2.0 : 0.0,
                      shadowColor: Colors.black45,
                      color: isAssigned ? color : color.withValues(alpha: 0.35),
                      child: const SizedBox(width: 16.0, height: 38.0),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Full-height woven liturgical ribbon draped along the leading page margin
/// of a Library section, matching [BiblePageRibbon].
class LibraryPageRibbon extends StatelessWidget {
  final int ribbonIndex;

  const LibraryPageRibbon({super.key, required this.ribbonIndex});

  @override
  Widget build(BuildContext context) {
    final color =
        (ribbonIndex >= 0 &&
            ribbonIndex < LibraryRibbonsWidget.ribbonColors.length)
        ? LibraryRibbonsWidget.ribbonColors[ribbonIndex]
        : LibraryRibbonsWidget.ribbonColors[0];

    return RepaintBoundary(
      child: PhysicalShape(
        key: Key('library_page_ribbon_$ribbonIndex'),
        clipper: const PageRibbonClipper(),
        clipBehavior: Clip.antiAlias,
        elevation: 2.0,
        shadowColor: Colors.black38,
        color: color,
        child: SizedBox(
          width: 16.0,
          height: double.infinity,
          child: CustomPaint(
            isComplex: true,
            willChange: false,
            painter: PageRibbonPatternPainter(
              ribbonIndex: ribbonIndex,
              stripeColor: Colors.white.withValues(alpha: 0.14),
              edgeColor: Colors.black.withValues(alpha: 0.10),
            ),
          ),
        ),
      ),
    );
  }
}

/// Animated leading-edge page ribbon overlay for a Library reader section.
class LibraryPageRibbonsWidget extends StatelessWidget {
  final List<LibraryRibbon>? ribbons;
  final int sectionIndex;
  final String? sectionId;
  final String? volumeKey;
  final String? defaultVolumeKey;
  final bool isSeries;
  final double top;
  final double bottom;
  final double start;
  final double width;

  static final Tween<Offset> _slideOffsetTween = Tween<Offset>(
    begin: const Offset(0.0, -1.0),
    end: Offset.zero,
  );

  const LibraryPageRibbonsWidget({
    super.key,
    this.ribbons,
    required this.sectionIndex,
    this.sectionId,
    this.volumeKey,
    this.defaultVolumeKey,
    this.isSeries = false,
    this.top = 0.0,
    this.bottom = 0.0,
    this.start = 4.0,
    this.width = 16.0,
  });

  @override
  Widget build(BuildContext context) {
    LibraryRibbon? matchingRibbon;
    if (ribbons != null && ribbons!.isNotEmpty) {
      for (final ribbon in ribbons!) {
        if (LibraryReaderAdapter.ribbonMatchesSection(
          ribbon,
          sectionIndex: sectionIndex,
          sectionId: sectionId,
          volumeKey: volumeKey,
          defaultVolumeKey: defaultVolumeKey,
          isSeries: isSeries,
        )) {
          matchingRibbon = ribbon;
          break;
        }
      }
    }

    return PositionedDirectional(
      top: top,
      bottom: bottom,
      start: start,
      width: width,
      child: IgnorePointer(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (Widget child, Animation<double> animation) {
            return SlideTransition(
              position: _slideOffsetTween.animate(animation),
              child: FadeTransition(opacity: animation, child: child),
            );
          },
          layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[...previousChildren, ?currentChild],
            );
          },
          child: matchingRibbon != null
              ? LibraryPageRibbon(
                  key: ValueKey<int>(matchingRibbon.ribbonIndex),
                  ribbonIndex: matchingRibbon.ribbonIndex,
                )
              : const SizedBox.shrink(key: ValueKey<String>('empty')),
        ),
      ),
    );
  }
}

/// Compact liturgical ribbon badge for Table of Contents entries.
class LibraryTocRibbonBadge extends StatelessWidget {
  final int ribbonIndex;

  const LibraryTocRibbonBadge({super.key, required this.ribbonIndex});

  @override
  Widget build(BuildContext context) {
    final safeIndex =
        (ribbonIndex >= 0 &&
            ribbonIndex < LibraryRibbonsWidget.ribbonColors.length)
        ? ribbonIndex
        : 0;
    return Tooltip(
      message: LibraryRibbonsWidget.ribbonNames[safeIndex],
      child: PhysicalShape(
        key: Key('library_toc_ribbon_$safeIndex'),
        clipper: const RibbonClipper(),
        clipBehavior: Clip.antiAlias,
        elevation: 1.0,
        shadowColor: Colors.black38,
        color: LibraryRibbonsWidget.ribbonColors[safeIndex],
        child: const SizedBox(width: 11.0, height: 18.0),
      ),
    );
  }
}
