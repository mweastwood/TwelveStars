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

/// Curated concise labels for iconic, multi-saint group, or ultra-long names
/// so every saint in the 223-saint crowd remains uniquely identifiable.
const Map<String, String> _kCrowdNameOverrides = {
  'mary-mother-of-god': 'Our Lady',
  'padre-pio': 'St. Padre Pio',
  'mother-teresa': 'Mother Teresa',
  'korean-martyrs': 'Korean Martyrs',
  'charles-lwanga-and-ugandan-martyrs': 'Ugandan Martyrs',
  'vietnamese-martyrs': 'Vietnamese Martyrs',
  'paul-miki-and-companions': 'St. Paul Miki',
  'paul-the-first-hermit': 'St. Paul the Hermit',
  'perpetua-and-felicity': 'Sts. Perpetua & Felicity',
  'teresa-benedicta-of-the-cross': 'St. Edith Stein',
  'stephen-first-martyr': 'St. Stephen',
  'nimatullah-kassab': 'St. Nimatullah',
  'rafqa-pietra-choboq-ar-rayes': 'St. Rafqa',
  'juan-diego': 'St. Juan Diego',
};

/// Concise, unambiguous display label for a [Saint] standing inside
/// [SaintCrowdView].
String crowdSaintDisplayName(Saint saint) {
  final override = _kCrowdNameOverrides[saint.id];
  if (override != null) return override;

  var label = saint.name.trim();
  // Remove trailing parenthetical aliases such as "(Karol Wojtyła)".
  final parenIdx = label.indexOf('(');
  if (parenIdx > 0) {
    label = label.substring(0, parenIdx).trim();
  }

  // Strip verbose Biblical / historical epithets while preserving geographic
  // qualifiers ("of Assisi", "of Loyola", "of Siena") so similarly named
  // saints remain strictly distinguishable side-by-side.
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
    ' King & Priest',
  ]) {
    if (label.endsWith(suffix) && label.length > suffix.length + 2) {
      label = label.substring(0, label.length - suffix.length).trim();
      break;
    }
  }
  return label;
}

/// Pure layout metrics for a brick-staggered, depth-overlapping crowd of saints.
class SaintCrowdMetrics {
  static const double maxCrowdWidth = 980.0;

  final double availableWidth;
  final double crowdWidth;
  final double horizontalOffset;
  final int wideRowCount;
  final int narrowRowCount;
  final double sidePadding;
  final double pitch;
  final double tileWidth;
  final double pillMaxWidth;
  final double spriteBaseSize;
  final double spriteSlotHeight;
  final double pillHeight;
  final double tileHeight;
  final double verticalOverlap;
  final double rowStride;
  final double jitterScale;

  const SaintCrowdMetrics({
    required this.availableWidth,
    required this.crowdWidth,
    required this.horizontalOffset,
    required this.wideRowCount,
    required this.narrowRowCount,
    required this.sidePadding,
    required this.pitch,
    required this.tileWidth,
    required this.pillMaxWidth,
    required this.spriteBaseSize,
    required this.spriteSlotHeight,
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
    final safeWidth = math.max(180.0, availableWidth);
    final crowdWidth = math.min(safeWidth, maxCrowdWidth);
    final horizontalOffset = (safeWidth - crowdWidth) / 2.0;
    final clampedScale = textScale.clamp(1.0, 2.0);

    final int wideCount;
    if (crowdWidth < 280) {
      wideCount = 4;
    } else if (crowdWidth < 340) {
      wideCount = 5;
    } else if (crowdWidth < 480) {
      wideCount = 6;
    } else {
      wideCount = (crowdWidth / 66.0).floor().clamp(7, 14);
    }
    final narrowCount = math.max(2, wideCount - 1);

    const sidePad = 4.0;
    final usableWidth = math.max(168.0, crowdWidth - sidePad * 2);
    final pitch = usableWidth / wideCount;

    // Sprites overlap generously shoulder-to-shoulder for a bustling crowd
    // feel, while each name pill stays strictly narrower than pitch so labels
    // never cover a neighbor's text even on narrow viewports.
    final tileWidth = math.min(
      crowdWidth - 4.0,
      (pitch * 1.24).clamp(54.0, 102.0),
    );
    final pillMaxWidth = math.max(36.0, pitch - 2.0);
    final spriteBaseSize = (pitch * 1.12).clamp(48.0, 76.0);
    // Keep headroom tight so vertical rows pack closely; FEAST badge renders
    // cleanly in Layer 2 on the saint's name pill so halos/miters stay clear.
    final spriteSlotHeight = spriteBaseSize + 6.0;
    final pillHeight = (25.0 * clampedScale).clamp(25.0, 52.0);
    final tileHeight = spriteSlotHeight + pillHeight + 2.0;

    // Foreground staggered rows tuck deeply into the diagonal gaps between
    // the saints behind them; relax overlap at large accessibility text scales.
    final overlapFactor = clampedScale >= 1.45 ? 0.08 : 0.28;
    final verticalOverlap = (spriteBaseSize * overlapFactor).clamp(6.0, 23.0);
    final rowStride = math.max(tileHeight - verticalOverlap, 50.0);
    final jitterScale = clampedScale >= 1.45 ? 0.35 : 1.0;

    return SaintCrowdMetrics(
      availableWidth: safeWidth,
      crowdWidth: crowdWidth,
      horizontalOffset: horizontalOffset,
      wideRowCount: wideCount,
      narrowRowCount: narrowCount,
      sidePadding: sidePad,
      pitch: pitch,
      tileWidth: tileWidth,
      pillMaxWidth: pillMaxWidth,
      spriteBaseSize: spriteBaseSize,
      spriteSlotHeight: spriteSlotHeight,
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
/// depth overlap keep accurate hit-testing (`HitTestBehavior.deferToChild` on
/// visible sprite and pill bounds) while keeping memory usage low across all
/// 223+ saints.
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
              const SliverToBoxAdapter(child: SizedBox(height: 6)),
              SliverList.builder(
                itemCount: bandCount,
                itemBuilder: (context, bandIdx) {
                  final startRow = bandIdx * rowsPerBand;
                  final endRow = math.min(startRow + rowsPerBand, rows.length);
                  final bandRows = rows.sublist(startRow, endRow);
                  return _SaintCrowdBand(
                    bandIndex: bandIdx,
                    isLastBand: bandIdx == bandCount - 1,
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

class _SaintCrowdBand extends StatefulWidget {
  final int bandIndex;
  final bool isLastBand;
  final List<List<Saint>> rows;
  final SaintCrowdMetrics metrics;
  final DateTime today;
  final ValueChanged<Saint> onSaintTap;

  const _SaintCrowdBand({
    required this.bandIndex,
    required this.isLastBand,
    required this.rows,
    required this.metrics,
    required this.today,
    required this.onSaintTap,
  });

  @override
  State<_SaintCrowdBand> createState() => _SaintCrowdBandState();
}

class _SaintCrowdBandState extends State<_SaintCrowdBand> {
  String? _pressedSaintId;
  String? _focusedSaintId;

  void _setPressed(String saintId, bool pressed) {
    if (!mounted) return;
    if (pressed) {
      if (_pressedSaintId != saintId) {
        setState(() => _pressedSaintId = saintId);
      }
    } else if (_pressedSaintId == saintId) {
      setState(() => _pressedSaintId = null);
    }
  }

  void _setFocused(String saintId, bool focused) {
    if (!mounted) return;
    if (focused) {
      if (_focusedSaintId != saintId) {
        setState(() => _focusedSaintId = saintId);
      }
    } else if (_focusedSaintId == saintId) {
      setState(() => _focusedSaintId = null);
    }
  }

  @override
  void didUpdateWidget(covariant _SaintCrowdBand oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_pressedSaintId != null || _focusedSaintId != null) {
      bool containsId(String id) {
        for (final row in widget.rows) {
          for (final s in row) {
            if (s.id == id) return true;
          }
        }
        return false;
      }

      if (_pressedSaintId != null && !containsId(_pressedSaintId!)) {
        _pressedSaintId = null;
      }
      if (_focusedSaintId != null && !containsId(_focusedSaintId!)) {
        _focusedSaintId = null;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    if (rows.isEmpty) return const SizedBox.shrink();

    final metrics = widget.metrics;
    final topJitterPad = widget.bandIndex == 0 ? 8.0 : 4.0;
    final bottomJitterPad = widget.isLastBand ? 8.0 : 2.0;
    final bandHeight =
        topJitterPad +
        (rows.length - 1) * metrics.rowStride +
        metrics.tileHeight +
        bottomJitterPad;

    // Two-pass painting per band:
    // Layer 1 renders all overlapping pixel-art sprites back-to-front so front
    // rows naturally crowd in front of back rows.
    // Layer 2 renders all floating name pills (and FEAST tags) centered on
    // exact column grid centers so adjacent pills never collide horizontally
    // and no back-row pill ever obscures a foreground saint's FEAST badge.
    final spriteChildren = <Widget>[];
    final pillChildren = <Widget>[];

    for (int localRow = 0; localRow < rows.length; localRow++) {
      final rowSaints = rows[localRow];
      final count = rowSaints.length;
      final baseTop = topJitterPad + localRow * metrics.rowStride;

      // Center each row inside crowdWidth; odd rows naturally sit half a pitch
      // shifted into the diagonal gaps between the saints behind them.
      final rowSpanWidth = (count - 1) * metrics.pitch;
      final firstCenterX =
          metrics.horizontalOffset + (metrics.crowdWidth - rowSpanWidth) / 2.0;

      for (int col = 0; col < count; col++) {
        final saint = rowSaints[col];
        final hash = stableCrowdHash(saint.id);
        final xJitter = (((hash >> 8) % 9) - 4) * 1.0 * metrics.jitterScale;
        final yJitter = ((hash % 9) - 4) * 1.0 * metrics.jitterScale;
        final spriteScale =
            0.94 + (((hash >> 16) % 13) / 100.0) * metrics.jitterScale;

        final colCenterX = firstCenterX + col * metrics.pitch;
        final rawSpriteLeft = colCenterX - (metrics.tileWidth / 2.0) + xJitter;
        final minSpriteLeft = metrics.horizontalOffset + 2.0;
        final maxSpriteLeft = math.max(
          minSpriteLeft,
          metrics.horizontalOffset +
              metrics.crowdWidth -
              metrics.tileWidth -
              2.0,
        );
        final spriteLeft = rawSpriteLeft
            .clamp(minSpriteLeft, maxSpriteLeft)
            .toDouble();

        // Keep name pills anchored cleanly to colCenterX (zero horizontal
        // jitter and no tileWidth edge-shove) so adjacent same-row pills
        // always preserve >= 2px horizontal separation.
        final rawPillLeft = colCenterX - (metrics.pillMaxWidth / 2.0);
        final minPillLeft = metrics.horizontalOffset + 2.0;
        final maxPillLeft = math.max(
          minPillLeft,
          metrics.horizontalOffset +
              metrics.crowdWidth -
              metrics.pillMaxWidth -
              2.0,
        );
        final pillLeft = rawPillLeft.clamp(minPillLeft, maxPillLeft).toDouble();

        final top = (baseTop + yJitter)
            .clamp(0.0, math.max(0.0, bandHeight - metrics.tileHeight))
            .toDouble();

        final isFeastToday = saint.hasFeastOnDate(
          widget.today.month,
          widget.today.day,
        );
        final isMary = saint.id == 'mary-mother-of-god';
        final isPressed = _pressedSaintId == saint.id;
        final isFocused = _focusedSaintId == saint.id;
        final spriteSize = (metrics.spriteBaseSize * spriteScale).clamp(
          44.0,
          metrics.spriteBaseSize * 1.05,
        );

        spriteChildren.add(
          Positioned(
            key: ValueKey('crowd_pos_${saint.id}'),
            left: spriteLeft,
            top: top,
            width: metrics.tileWidth,
            height: metrics.spriteSlotHeight,
            child: _CrowdSaintSprite(
              key: ValueKey('crowd_fig_${saint.id}'),
              saint: saint,
              spriteSize: spriteSize,
              isFeastToday: isFeastToday,
              isMary: isMary,
              pressed: isPressed,
              onPressedChanged: (p) => _setPressed(saint.id, p),
              onFocusChanged: (f) => _setFocused(saint.id, f),
              onTap: () => widget.onSaintTap(saint),
            ),
          ),
        );

        final feastCapLift = isFeastToday ? 11.0 : 0.0;
        pillChildren.add(
          Positioned(
            key: ValueKey('crowd_pill_pos_${saint.id}'),
            left: pillLeft,
            top: top + metrics.spriteSlotHeight - feastCapLift,
            width: metrics.pillMaxWidth,
            height: metrics.pillHeight + feastCapLift + 2.0,
            child: _CrowdSaintPill(
              key: ValueKey('crowd_pill_${saint.id}'),
              saint: saint,
              pillMaxWidth: metrics.pillMaxWidth,
              isFeastToday: isFeastToday,
              pressed: isPressed,
              focused: isFocused,
              onPressedChanged: (p) => _setPressed(saint.id, p),
              onTap: () => widget.onSaintTap(saint),
            ),
          ),
        );
      }
    }

    return SizedBox(
      key: Key('saints_crowd_band_${widget.bandIndex}'),
      width: metrics.availableWidth,
      height: bandHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [...spriteChildren, ...pillChildren],
      ),
    );
  }
}

class _CrowdSaintSprite extends StatelessWidget {
  final Saint saint;
  final double spriteSize;
  final bool isFeastToday;
  final bool isMary;
  final bool pressed;
  final ValueChanged<bool> onPressedChanged;
  final ValueChanged<bool> onFocusChanged;
  final VoidCallback onTap;

  const _CrowdSaintSprite({
    super.key,
    required this.saint,
    required this.spriteSize,
    required this.isFeastToday,
    required this.isMary,
    required this.pressed,
    required this.onPressedChanged,
    required this.onFocusChanged,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final gold = AppThemeTokens.liturgicalGold;
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.52)
        : const Color(0xFF3E2E14).withValues(alpha: 0.24);

    final semanticLabel = StringBuffer(saint.name);
    if (saint.isDoctor) {
      semanticLabel.write(', Doctor of the Church');
    }
    if (isFeastToday) {
      semanticLabel.write(', Feast Day today');
    }

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: semanticLabel.toString(),
      onTap: onTap,
      child: Actions(
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              onTap();
              return null;
            },
          ),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) {
              onTap();
              return null;
            },
          ),
        },
        child: Focus(
          onFocusChange: onFocusChanged,
          child: MouseRegion(
            opaque: false,
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              key: Key('saint_tile_${saint.id}'),
              behavior: HitTestBehavior.deferToChild,
              onTapDown: (_) => onPressedChanged(true),
              onTapUp: (_) => onPressedChanged(false),
              onTapCancel: () => onPressedChanged(false),
              onTap: onTap,
              child: AnimatedScale(
                scale: pressed ? 0.93 : 1.0,
                duration: const Duration(milliseconds: 110),
                curve: Curves.easeOut,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  clipBehavior: Clip.none,
                  children: [
                    if (isFeastToday || isMary)
                      Positioned(
                        bottom: 3,
                        child: IgnorePointer(
                          child: Container(
                            width: spriteSize * 1.18,
                            height: spriteSize * 1.18,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  (isFeastToday
                                          ? gold
                                          : AppThemeTokens.marianBlue)
                                      .withValues(
                                        alpha: isFeastToday ? 0.38 : 0.24,
                                      ),
                                  Colors.transparent,
                                ],
                                stops: const [0.15, 0.78],
                              ),
                            ),
                          ),
                        ),
                      ),
                    // True elliptical ground shadow beneath the saint's feet
                    Positioned(
                      bottom: 1,
                      child: IgnorePointer(
                        child: SizedBox(
                          width: spriteSize * 0.68,
                          height: 10,
                          child: CustomPaint(
                            painter: _EllipticalShadowPainter(shadowColor),
                          ),
                        ),
                      ),
                    ),
                    // Crisp nearest-neighbor 32x32 pixel-art saint (visual
                    // only — transparent PNG corners ignore pointers so
                    // densely packed rows never steal neighbor taps).
                    Positioned(
                      bottom: 4,
                      child: IgnorePointer(
                        child: SizedBox(
                          width: spriteSize,
                          height: spriteSize,
                          child: SaintSpriteImage(
                            assetPath: saint.primarySpriteAssetPath,
                            size: spriteSize,
                            fallbackIcon: saint.categoryIcon,
                            fallbackColor: saint.categoryColor(theme),
                          ),
                        ),
                      ),
                    ),
                    // Centered hit target matching the drawn figure bounds
                    Positioned(
                      bottom: 4,
                      child: SizedBox(
                        width: spriteSize * 0.66,
                        height: spriteSize * 0.86,
                        child: const ColoredBox(color: Colors.transparent),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CrowdSaintPill extends StatelessWidget {
  final Saint saint;
  final double pillMaxWidth;
  final bool isFeastToday;
  final bool pressed;
  final bool focused;
  final ValueChanged<bool> onPressedChanged;
  final VoidCallback onTap;

  const _CrowdSaintPill({
    super.key,
    required this.saint,
    required this.pillMaxWidth,
    required this.isFeastToday,
    required this.pressed,
    required this.focused,
    required this.onPressedChanged,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final displayLabel = crowdSaintDisplayName(saint);
    final gold = AppThemeTokens.liturgicalGold;

    final pillBg = isFeastToday
        ? (isDark
              ? const Color(0xFF2D2412).withValues(alpha: 0.94)
              : const Color(0xFFFFF6DF).withValues(alpha: 0.96))
        : theme.colorScheme.surface.withValues(alpha: isDark ? 0.92 : 0.95);
    final pillBorder = focused
        ? theme.colorScheme.primary
        : isFeastToday
        ? gold.withValues(alpha: 0.72)
        : theme.colorScheme.outlineVariant.withValues(
            alpha: isDark ? 0.35 : 0.45,
          );
    final pillBorderWidth = focused ? 1.8 : 0.7;

    final clampedPillScaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 2.0);
    final textStyle = theme.textTheme.labelSmall?.copyWith(
      fontSize: 9.0,
      height: 1.08,
      letterSpacing: -0.15,
      fontWeight: isFeastToday ? FontWeight.w700 : FontWeight.w600,
      color: isFeastToday
          ? (isDark ? gold : const Color(0xFF7B5608))
          : theme.colorScheme.onSurface,
    );

    return ExcludeSemantics(
      child: Align(
        alignment: Alignment.topCenter,
        child: MouseRegion(
          opaque: false,
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.deferToChild,
            onTapDown: (_) => onPressedChanged(true),
            onTapUp: (_) => onPressedChanged(false),
            onTapCancel: () => onPressedChanged(false),
            onTap: onTap,
            child: AnimatedScale(
              scale: pressed ? 0.93 : 1.0,
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOut,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isFeastToday)
                    Container(
                      key: Key('saint_feast_badge_${saint.id}'),
                      margin: const EdgeInsets.only(bottom: 1.0),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 0.5,
                      ),
                      decoration: BoxDecoration(
                        color: gold,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'FEAST',
                        textScaler: const TextScaler.linear(1.0),
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 8.0,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: const Color(0xFF1A1407),
                        ),
                      ),
                    ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: pillMaxWidth),
                    child: Container(
                      key: Key('saint_pill_${saint.id}'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3.0,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: pillBorder,
                          width: pillBorderWidth,
                        ),
                      ),
                      child: saint.isDoctor
                          ? Text.rich(
                              TextSpan(
                                children: [
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                        end: 1.5,
                                      ),
                                      child: Icon(
                                        Icons.star_rounded,
                                        size: 9.0,
                                        color: gold,
                                      ),
                                    ),
                                  ),
                                  TextSpan(text: displayLabel),
                                ],
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              textScaler: clampedPillScaler,
                              style: textStyle,
                            )
                          : Text(
                              displayLabel,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              textScaler: clampedPillScaler,
                              style: textStyle,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EllipticalShadowPainter extends CustomPainter {
  final Color color;

  const _EllipticalShadowPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..color = color
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
    canvas.drawOval(rect.deflate(2.0), paint);
  }

  @override
  bool shouldRepaint(_EllipticalShadowPainter oldDelegate) =>
      oldDelegate.color != color;
}
