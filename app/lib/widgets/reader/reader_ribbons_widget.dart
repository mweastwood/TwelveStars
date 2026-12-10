import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/theme/app_theme_tokens.dart';
import 'package:twelve_stars/widgets/reader/ribbon_pattern_painter.dart';

export 'ribbon_pattern_painter.dart';

/// Display metadata for a single ribbon slot in [ReaderRibbonsBar].
class ReaderRibbonSlot {
  final bool isAssigned;
  final String tooltipMessage;

  const ReaderRibbonSlot({
    required this.isAssigned,
    required this.tooltipMessage,
  });
}

/// Shared row of four hanging liturgical bookmark ribbons (Red, Gold, Green,
/// Purple) used by both the Bible and Library readers.
class ReaderRibbonsBar extends StatelessWidget {
  final List<ReaderRibbonSlot> slots;
  final String keyPrefix;
  final ValueChanged<int> onRibbonTap;
  final ValueChanged<int> onRibbonLongPress;

  static const List<Color> ribbonColors = [
    AppThemeTokens.liturgicalRed,
    AppThemeTokens.liturgicalGold,
    AppThemeTokens.liturgicalGreen,
    AppThemeTokens.liturgicalPurple,
  ];

  static const List<String> ribbonNames = [
    'Red Ribbon',
    'Gold Ribbon',
    'Green Ribbon',
    'Purple Ribbon',
  ];

  const ReaderRibbonsBar({
    super.key,
    required this.slots,
    required this.keyPrefix,
    required this.onRibbonTap,
    required this.onRibbonLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final count = slots.length < ribbonColors.length
        ? slots.length
        : ribbonColors.length;
    return RepaintBoundary(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(count, (index) {
          final slot = slots[index];
          final color = ribbonColors[index];

          return Semantics(
            button: true,
            child: Tooltip(
              message: slot.tooltipMessage,
              triggerMode: TooltipTriggerMode.manual,
              child: GestureDetector(
                key: Key('${keyPrefix}_$index'),
                behavior: HitTestBehavior.opaque,
                onTap: () => onRibbonTap(index),
                onLongPress: () => onRibbonLongPress(index),
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: index == 0 ? 0.0 : 3.0,
                    end: index == count - 1 ? 16.0 : 3.0,
                  ),
                  child: PhysicalShape(
                    clipper: const RibbonClipper(),
                    clipBehavior: Clip.antiAlias,
                    elevation: slot.isAssigned ? 2.0 : 0.0,
                    shadowColor: Colors.black45,
                    color: slot.isAssigned
                        ? color
                        : color.withValues(alpha: 0.35),
                    child: const SizedBox(width: 16.0, height: 38.0),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Shared full-height woven liturgical ribbon draped along a reader page margin.
class ReaderPageRibbon extends StatelessWidget {
  final int ribbonIndex;
  final Key? shapeKey;

  const ReaderPageRibbon({super.key, required this.ribbonIndex, this.shapeKey});

  @override
  Widget build(BuildContext context) {
    final color =
        (ribbonIndex >= 0 && ribbonIndex < ReaderRibbonsBar.ribbonColors.length)
        ? ReaderRibbonsBar.ribbonColors[ribbonIndex]
        : ReaderRibbonsBar.ribbonColors[0];

    return RepaintBoundary(
      child: PhysicalShape(
        key: shapeKey ?? Key('reader_page_ribbon_$ribbonIndex'),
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

/// Shared animated leading-edge page ribbon overlay used by Bible and Library
/// reader pages.
class ReaderPageRibbonOverlay extends StatelessWidget {
  final int? activeRibbonIndex;
  final Widget Function(int ribbonIndex) ribbonBuilder;
  final double top;
  final double bottom;
  final double start;
  final double width;

  static final Tween<Offset> _slideOffsetTween = Tween<Offset>(
    begin: const Offset(0.0, -1.0),
    end: Offset.zero,
  );

  const ReaderPageRibbonOverlay({
    super.key,
    required this.activeRibbonIndex,
    required this.ribbonBuilder,
    this.top = 0.0,
    this.bottom = 0.0,
    this.start = 4.0,
    this.width = 16.0,
  });

  @override
  Widget build(BuildContext context) {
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
          child: activeRibbonIndex != null
              ? KeyedSubtree(
                  key: ValueKey<int>(activeRibbonIndex!),
                  child: ribbonBuilder(activeRibbonIndex!),
                )
              : const SizedBox.shrink(key: ValueKey<String>('empty')),
        ),
      ),
    );
  }
}

/// Compact liturgical ribbon badge for Table of Contents entries.
class ReaderTocRibbonBadge extends StatelessWidget {
  final int ribbonIndex;
  final Key? shapeKey;

  const ReaderTocRibbonBadge({
    super.key,
    required this.ribbonIndex,
    this.shapeKey,
  });

  @override
  Widget build(BuildContext context) {
    final safeIndex =
        (ribbonIndex >= 0 && ribbonIndex < ReaderRibbonsBar.ribbonColors.length)
        ? ribbonIndex
        : 0;
    return Tooltip(
      message: ReaderRibbonsBar.ribbonNames[safeIndex],
      child: PhysicalShape(
        key: shapeKey ?? Key('reader_toc_ribbon_$safeIndex'),
        clipper: const RibbonClipper(),
        clipBehavior: Clip.antiAlias,
        elevation: 1.0,
        shadowColor: Colors.black38,
        color: ReaderRibbonsBar.ribbonColors[safeIndex],
        child: const SizedBox(width: 11.0, height: 18.0),
      ),
    );
  }
}
