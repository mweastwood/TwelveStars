import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/reader/library_reader_adapter.dart';
import 'package:twelve_stars/widgets/reader/reader_ribbons_widget.dart';

export 'reader_ribbons_widget.dart';

/// Four liturgical bookmark ribbon tabs (Red, Gold, Green, Purple) hanging from
/// the top edge of the Library reader, backed by [ReaderRibbonsBar].
class LibraryRibbonsWidget extends StatelessWidget {
  final List<LibraryRibbon>? ribbons;
  final List<BaltimoreVolume>? volumes;
  final void Function(int ribbonIndex, LibraryRibbon? ribbon) onRibbonTap;
  final void Function(int ribbonIndex) onRibbonLongPress;

  static const List<Color> ribbonColors = ReaderRibbonsBar.ribbonColors;
  static const List<String> ribbonNames = ReaderRibbonsBar.ribbonNames;

  const LibraryRibbonsWidget({
    super.key,
    this.ribbons,
    this.volumes,
    required this.onRibbonTap,
    required this.onRibbonLongPress,
  });

  LibraryRibbon? _ribbonFor(int index) {
    if (ribbons == null) return null;
    for (final r in ribbons!) {
      if (r.ribbonIndex == index) return r;
    }
    return null;
  }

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
    final resolvedRibbons = List<LibraryRibbon?>.generate(
      ribbonColors.length,
      _ribbonFor,
    );
    final slots = List<ReaderRibbonSlot>.generate(ribbonColors.length, (index) {
      final ribbon = resolvedRibbons[index];
      return ReaderRibbonSlot(
        isAssigned: ribbon != null,
        tooltipMessage: _formatTooltip(index, ribbon),
      );
    });

    return ReaderRibbonsBar(
      slots: slots,
      keyPrefix: 'library_ribbon',
      onRibbonTap: (index) => onRibbonTap(index, resolvedRibbons[index]),
      onRibbonLongPress: onRibbonLongPress,
    );
  }
}

/// Full-height woven liturgical ribbon draped along the leading page margin
/// of a Library section, backed by [ReaderPageRibbon].
class LibraryPageRibbon extends StatelessWidget {
  final int ribbonIndex;

  const LibraryPageRibbon({super.key, required this.ribbonIndex});

  @override
  Widget build(BuildContext context) {
    return ReaderPageRibbon(
      ribbonIndex: ribbonIndex,
      shapeKey: Key('library_page_ribbon_$ribbonIndex'),
    );
  }
}

/// Animated leading-edge page ribbon overlay for a Library reader section,
/// backed by [ReaderPageRibbonOverlay].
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
    int? matchingRibbonIndex;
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
          matchingRibbonIndex = ribbon.ribbonIndex;
          break;
        }
      }
    }

    return ReaderPageRibbonOverlay(
      activeRibbonIndex: matchingRibbonIndex,
      ribbonBuilder: (index) => LibraryPageRibbon(ribbonIndex: index),
      top: top,
      bottom: bottom,
      start: start,
      width: width,
    );
  }
}

/// Compact liturgical ribbon badge for Library Table of Contents entries,
/// backed by [ReaderTocRibbonBadge].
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
    return ReaderTocRibbonBadge(
      ribbonIndex: safeIndex,
      shapeKey: Key('library_toc_ribbon_$safeIndex'),
    );
  }
}
