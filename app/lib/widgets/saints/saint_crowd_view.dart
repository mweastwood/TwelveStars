import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/theme/app_theme_tokens.dart';
import 'package:twelve_stars/widgets/saint_details_sheet.dart';
import 'package:twelve_stars/widgets/saints/saint_sprite.dart';
import 'package:twelve_stars/widgets/saints/saint_ui_extensions.dart';

/// Deterministic FNV-1a 32-bit hash for reproducible crowd jitter across
/// platforms, isolates, and golden tests.
int stableCrowdHash(String input) {
  int hash = 0x811c9dc5;
  for (int i = 0; i < input.length; i++) {
    hash ^= input.codeUnitAt(i);
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}

/// Concise, recognizable display label for a [Saint] standing inside
/// [SaintCrowdView].
String crowdSaintDisplayName(Saint saint) {
  if (saint.id == 'mary-mother-of-god') return 'Our Lady';
  if (saint.id == 'padre-pio') return 'St. Padre Pio';
  if (saint.id == 'mother-teresa') return 'Mother Teresa';

  var label = saint.name.trim();
  // Remove trailing parenthetical aliases such as "(Karol Wojtyła)".
  final parenIdx = label.indexOf('(');
  if (parenIdx > 0) {
    label = label.substring(0, parenIdx).trim();
  }

  // Strip verbose Biblical / historical epithets so crowd name pills stay
  // crisp and never collide horizontally.
  for (final suffix in const [
    ' the Archangel',
    ' the Apostle',
    ' the Evangelist',
    ' the High Priest',
    ' the Patriarch',
    ' the Prophet',
    ' the Righteous',
    ' the Judge & Leader',
    ' the Judge',
    ' the King & Prophet',
    ' the King',
    ' the Priest & Scribe',
    ' the Scribe & Martyr',
    ' the First Hermit',
    ' King & Priest',
  ]) {
    if (label.endsWith(suffix) && label.length > suffix.length + 2) {
      label = label.substring(0, label.length - suffix.length).trim();
      break;
    }
  }

  // Shorten long "of <Place>" suffixes only when the full name is lengthy,
  // preserving short iconic names like "St. Joan of Arc".
  if (label.length > 17) {
    final ofIdx = label.indexOf(' of ');
    if (ofIdx >= 7) {
      label = label.substring(0, ofIdx).trim();
    }
  }
  return label;
}

/// Pure layout metrics for a brick-staggered, depth-overlapping crowd of saints.
class SaintCrowdMetrics {
  final double availableWidth;
  final int wideRowCount;
  final int narrowRowCount;
  final double sidePadding;
  final double pitch;
  final double tileWidth;
  final double pillMaxWidth;
  final double spriteBaseSize;
  final double pillHeight;
  final double tileHeight;
  final double verticalOverlap;
  final double rowStride;
  final double jitterScale;

  const SaintCrowdMetrics({
    required this.availableWidth,
    required this.wideRowCount,
    required this.narrowRowCount,
    required this.sidePadding,
    required this.pitch,
    required this.tileWidth,
    required this.pillMaxWidth,
    required this.spriteBaseSize,
    required this.pillHeight,
    required this.tileHeight,
    required this.verticalOverlap,
    required this.rowStride,
    required this.jitterScale,
  });

  factory SaintCrowdMetrics.compute({
    required double availableWidth,
    required double textScale,
  }) {
    final clampedScale = textScale.clamp(1.0, 2.0);
    final int wideCount;
    if (availableWidth < 340) {
      wideCount = 4;
    } else if (availableWidth < 540) {
      wideCount = 5;
    } else {
      wideCount = (availableWidth / 86.0).floor().clamp(6, 11);
    }
    final narrowCount = math.max(2, wideCount - 1);

    const sidePad = 8.0;
    final usableWidth = math.max(200.0, availableWidth - sidePad * 2);
    final pitch = usableWidth / wideCount;

    // Sprites overlap slightly shoulder-to-shoulder for a whimsical crowd feel,
    // while each name pill stays strictly narrower than pitch so labels never
    // cover a neighbor's text.
    final tileWidth = (pitch * 1.16).clamp(70.0, 108.0);
    final pillMaxWidth = math.max(58.0, pitch - 1.0);
    final spriteBaseSize = (pitch * 0.94).clamp(56.0, 74.0);
    final pillHeight = (26.0 * clampedScale).clamp(26.0, 56.0);
    final tileHeight = spriteBaseSize + pillHeight + 8.0;

    // Foreground staggered rows rise up into the diagonal gaps between the
    // row behind them; relax overlap at large accessibility text scales so
    // larger labels never collide.
    final overlapFactor = clampedScale >= 1.45 ? 0.06 : 0.20;
    final verticalOverlap = (spriteBaseSize * overlapFactor).clamp(5.0, 16.0);
    final rowStride = math.max(tileHeight - verticalOverlap, 56.0);
    final jitterScale = clampedScale >= 1.45 ? 0.35 : 1.0;

    return SaintCrowdMetrics(
      availableWidth: availableWidth,
      wideRowCount: wideCount,
      narrowRowCount: narrowCount,
      sidePadding: sidePad,
      pitch: pitch,
      tileWidth: tileWidth,
      pillMaxWidth: pillMaxWidth,
      spriteBaseSize: spriteBaseSize,
      pillHeight: pillHeight,
      tileHeight: tileHeight,
      verticalOverlap: verticalOverlap,
      rowStride: rowStride,
      jitterScale: jitterScale,
    );
  }

  /// Splits [saints] into alternating brick-staggered rows
  /// (`wideRowCount`, `narrowRowCount`, `wideRowCount`, ...).
  List<List<Saint>> buildRows(List<Saint> saints) {
    if (saints.isEmpty) return const [];
    final rows = <List<Saint>>[];
    int cursor = 0;
    int rowIdx = 0;
    while (cursor < saints.length) {
      final cap = rowIdx.isEven ? wideRowCount : narrowRowCount;
      final end = math.min(cursor + cap, saints.length);
      rows.add(saints.sublist(cursor, end));
      cursor = end;
      rowIdx++;
    }
    return rows;
  }
}

/// Whimsical, depth-overlapping "Court of Heaven" crowd of pixel-art saints.
///
/// Renders saints in lazy 8-row `Stack` bands inside a [CustomScrollView] so
/// both horizontal shoulder-to-shoulder overlap and vertical brick-staggered
/// depth overlap receive 100% accurate hit-testing while keeping memory usage
/// low across all 223+ saints.
class SaintCrowdView extends StatelessWidget {
  static const int rowsPerBand = 8;

  final List<Saint> saints;
  final DateTime? referenceDate;
  final ValueChanged<Saint>? onSaintTap;
  final Widget? footer;

  const SaintCrowdView({
    super.key,
    required this.saints,
    this.referenceDate,
    this.onSaintTap,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final today = referenceDate ?? DateTime.now();
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final glowColor = isDark
        ? AppThemeTokens.liturgicalGold.withValues(alpha: 0.14)
        : AppThemeTokens.liturgicalGold.withValues(alpha: 0.16);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0.0, -1.0),
          radius: 1.2,
          colors: [glowColor, glowColor.withValues(alpha: 0.0)],
          stops: const [0.0, 0.72],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final metrics = SaintCrowdMetrics.compute(
            availableWidth: constraints.maxWidth,
            textScale: textScale,
          );
          final rows = metrics.buildRows(saints);
          final bandCount = (rows.length + rowsPerBand - 1) ~/ rowsPerBand;

          return CustomScrollView(
            key: const Key('saints_crowd_scroll_view'),
            slivers: [
              const SliverToBoxAdapter(child: SizedBox(height: 10)),
              SliverList.builder(
                itemCount: bandCount,
                itemBuilder: (context, bandIdx) {
                  final startRow = bandIdx * rowsPerBand;
                  final endRow = math.min(startRow + rowsPerBand, rows.length);
                  final bandRows = rows.sublist(startRow, endRow);
                  return _SaintCrowdBand(
                    bandIndex: bandIdx,
                    isLastBand: bandIdx == bandCount - 1,
                    startGlobalRow: startRow,
                    rows: bandRows,
                    metrics: metrics,
                    today: today,
                    onSaintTap:
                        onSaintTap ??
                        (saint) => SaintDetailsSheet.show(context, saint),
                  );
                },
              ),
              if (footer != null) SliverToBoxAdapter(child: footer!),
            ],
          );
        },
      ),
    );
  }
}

class _SaintCrowdBand extends StatelessWidget {
  final int bandIndex;
  final bool isLastBand;
  final int startGlobalRow;
  final List<List<Saint>> rows;
  final SaintCrowdMetrics metrics;
  final DateTime today;
  final ValueChanged<Saint> onSaintTap;

  const _SaintCrowdBand({
    required this.bandIndex,
    required this.isLastBand,
    required this.startGlobalRow,
    required this.rows,
    required this.metrics,
    required this.today,
    required this.onSaintTap,
  });

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();

    final topJitterPad = bandIndex == 0 ? 6.0 : 0.0;
    final bottomJitterPad = isLastBand ? 8.0 : 0.0;
    final bandHeight =
        topJitterPad +
        (rows.length - 1) * metrics.rowStride +
        metrics.tileHeight +
        bottomJitterPad;

    final children = <Widget>[];
    for (int localRow = 0; localRow < rows.length; localRow++) {
      final rowSaints = rows[localRow];
      final count = rowSaints.length;
      final baseTop = topJitterPad + localRow * metrics.rowStride;

      // Center each row horizontally; odd rows naturally sit half a pitch
      // shifted into the diagonal gaps between the saints behind them.
      final rowSpanWidth = (count - 1) * metrics.pitch;
      final firstCenterX = (metrics.availableWidth - rowSpanWidth) / 2.0;

      for (int col = 0; col < count; col++) {
        final saint = rowSaints[col];
        final hash = stableCrowdHash(saint.id);
        final xJitter = (((hash >> 8) % 9) - 4) * 1.1 * metrics.jitterScale;
        final yJitter = ((hash % 11) - 5) * 1.1 * metrics.jitterScale;
        final spriteScale =
            0.94 + (((hash >> 16) % 13) / 100.0) * metrics.jitterScale;

        final rawLeft =
            firstCenterX +
            col * metrics.pitch -
            (metrics.tileWidth / 2.0) +
            xJitter;
        final maxLeft = math.max(
          0.0,
          metrics.availableWidth - metrics.tileWidth - 2.0,
        );
        final left = rawLeft.clamp(2.0, math.max(2.0, maxLeft)).toDouble();
        final top = (baseTop + yJitter)
            .clamp(0.0, math.max(0.0, bandHeight - metrics.tileHeight))
            .toDouble();

        final isFeastToday = saint.hasFeastOnDate(today.month, today.day);
        final isMary = saint.id == 'mary-mother-of-god';

        children.add(
          Positioned(
            left: left,
            top: top,
            width: metrics.tileWidth,
            height: metrics.tileHeight,
            child: _CrowdSaintFigure(
              saint: saint,
              spriteSize: (metrics.spriteBaseSize * spriteScale).clamp(
                48.0,
                metrics.spriteBaseSize * 1.06,
              ),
              spriteSlotHeight: metrics.spriteBaseSize + 4.0,
              pillMaxWidth: metrics.pillMaxWidth,
              isFeastToday: isFeastToday,
              isMary: isMary,
              onTap: () => onSaintTap(saint),
            ),
          ),
        );
      }
    }

    return SizedBox(
      key: Key('saints_crowd_band_$bandIndex'),
      width: metrics.availableWidth,
      height: bandHeight,
      child: Stack(clipBehavior: Clip.none, children: children),
    );
  }
}

class _CrowdSaintFigure extends StatefulWidget {
  final Saint saint;
  final double spriteSize;
  final double spriteSlotHeight;
  final double pillMaxWidth;
  final bool isFeastToday;
  final bool isMary;
  final VoidCallback onTap;

  const _CrowdSaintFigure({
    required this.saint,
    required this.spriteSize,
    required this.spriteSlotHeight,
    required this.pillMaxWidth,
    required this.isFeastToday,
    required this.isMary,
    required this.onTap,
  });

  @override
  State<_CrowdSaintFigure> createState() => _CrowdSaintFigureState();
}

class _CrowdSaintFigureState extends State<_CrowdSaintFigure> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final saint = widget.saint;
    final displayLabel = crowdSaintDisplayName(saint);
    final gold = AppThemeTokens.liturgicalGold;
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.55)
        : const Color(0xFF3E2E14).withValues(alpha: 0.24);

    final pillBg = widget.isFeastToday
        ? (isDark
              ? const Color(0xFF2D2412).withValues(alpha: 0.94)
              : const Color(0xFFFFF6DF).withValues(alpha: 0.96))
        : theme.colorScheme.surface.withValues(alpha: isDark ? 0.86 : 0.9);
    final pillBorder = widget.isFeastToday
        ? gold.withValues(alpha: 0.72)
        : theme.colorScheme.outlineVariant.withValues(
            alpha: isDark ? 0.35 : 0.45,
          );

    return Semantics(
      button: true,
      label: widget.isFeastToday
          ? '${saint.name}, Feast Day today'
          : saint.name,
      child: GestureDetector(
        key: Key('saint_tile_${saint.id}'),
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          if (mounted) setState(() => _pressed = true);
        },
        onTapUp: (_) {
          if (mounted) setState(() => _pressed = false);
        },
        onTapCancel: () {
          if (mounted) setState(() => _pressed = false);
        },
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.93 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // Sprite stage with ground shadow + feast/Marian halo glow
              SizedBox(
                height: widget.spriteSlotHeight,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  clipBehavior: Clip.none,
                  children: [
                    if (widget.isFeastToday || widget.isMary)
                      Positioned(
                        bottom: 4,
                        child: Container(
                          width: widget.spriteSize * 1.18,
                          height: widget.spriteSize * 1.18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                (widget.isFeastToday
                                        ? gold
                                        : AppThemeTokens.marianBlue)
                                    .withValues(
                                      alpha: widget.isFeastToday ? 0.38 : 0.24,
                                    ),
                                Colors.transparent,
                              ],
                              stops: const [0.15, 0.78],
                            ),
                          ),
                        ),
                      ),
                    // Ground shadow beneath feet
                    Positioned(
                      bottom: 1,
                      child: Container(
                        width: widget.spriteSize * 0.62,
                        height: 7,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: RadialGradient(
                            colors: [shadowColor, Colors.transparent],
                          ),
                        ),
                      ),
                    ),
                    // Crisp nearest-neighbor 32x32 pixel-art saint
                    Positioned(
                      bottom: 3,
                      child: SaintSpriteImage(
                        assetPath: saint.primarySpriteAssetPath,
                        size: widget.spriteSize,
                        fallbackIcon: saint.categoryIcon,
                        fallbackColor: saint.categoryColor(theme),
                      ),
                    ),
                    if (widget.isFeastToday)
                      Positioned(
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: gold,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'FEAST',
                            textScaler: const TextScaler.linear(1.0),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 8.5,
                              height: 1.1,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: const Color(0xFF1A1407),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 1),
              // Floating translucent name pill constrained strictly narrower
              // than pitch so neighboring labels never cover each other.
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: widget.pillMaxWidth),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4.5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: pillBorder, width: 0.7),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (saint.isDoctor) ...[
                          Icon(Icons.star_rounded, size: 10, color: gold),
                          const SizedBox(width: 2),
                        ],
                        Flexible(
                          child: Text(
                            displayLabel,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10.0,
                              height: 1.12,
                              fontWeight: widget.isFeastToday
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: widget.isFeastToday
                                  ? (isDark ? gold : const Color(0xFF7B5608))
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
