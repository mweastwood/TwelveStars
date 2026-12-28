import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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

/// Returns the leading alphabetical index letter (`A`–`Z`) for a [Saint],
/// matching the sort order of [SaintDatabase.searchSaints] (`saint.name` with
/// honorifics stripped for human-friendly A–Z scrubbing).
String crowdAlphabetLetter(Saint saint) {
  var s = saint.name.trim();
  for (final prefix in const ['Sts. ', 'St. ', 'Blessed ', 'The ']) {
    if (s.startsWith(prefix) && s.length > prefix.length) {
      s = s.substring(prefix.length).trim();
      break;
    }
  }
  if (s.isEmpty) return '#';
  final first = s[0].toUpperCase();
  // Fold accented Latin initials cleanly onto A–Z (e.g. Óscar -> O).
  switch (first) {
    case 'Á':
    case 'À':
    case 'Â':
    case 'Ä':
      return 'A';
    case 'É':
    case 'È':
    case 'Ê':
    case 'Ë':
      return 'E';
    case 'Í':
    case 'Ì':
    case 'Î':
    case 'Ï':
      return 'I';
    case 'Ó':
    case 'Ò':
    case 'Ô':
    case 'Ö':
      return 'O';
    case 'Ú':
    case 'Ù':
    case 'Û':
    case 'Ü':
      return 'U';
    default:
      final code = first.codeUnitAt(0);
      if (code >= 65 && code <= 90) return first;
      return '#';
  }
}

/// Builds a strictly alphabetical, monotonically non-decreasing A–Z scrub index
/// for [saints] (`A→Z` when [descending] is `false`, `Z→A` when `true`).
///
/// Prefers canonical ASCII `"St. <Name>"` entries so `"Sts. "` prefixes and
/// diacritic UTF-16 outliers (such as `"St. Óscar Romero"`) never cause the
/// scrub rail to jump backwards while dragging.
List<({String letter, int rankIndex})> buildCrowdAlphabetIndex(
  List<Saint> saints, {
  required int perRank,
  required bool descending,
}) {
  if (saints.isEmpty || perRank <= 0) return const [];
  final letterRank = <String, int>{};

  // Pass 1: Prefer strictly "St. <ASCII A-Z>" entries (excluding "Sts. " and
  // non-ASCII leading letters that sort out of ASCII order under UTF-16).
  for (int i = 0; i < saints.length; i++) {
    final name = saints[i].name.trim();
    if (!name.startsWith('St. ') || name.length <= 4) continue;
    final rawChar = name[4].toUpperCase();
    final code = rawChar.codeUnitAt(0);
    if (code < 65 || code > 90) continue;
    letterRank.putIfAbsent(rawChar, () => i ~/ perRank);
  }

  // Pass 2: Fill remaining letters (e.g. A at rank 0, Z at the boundary, or
  // filtered lists without "St. " prefixes).
  for (int i = 0; i < saints.length; i++) {
    final letter = crowdAlphabetLetter(saints[i]);
    if (letter == '#') continue;
    if (letter == 'A' && !descending && i == 0) {
      letterRank['A'] = 0;
    } else {
      letterRank.putIfAbsent(letter, () => i ~/ perRank);
    }
  }

  final sortedLetters = letterRank.keys.toList()
    ..sort(descending ? (a, b) => b.compareTo(a) : (a, b) => a.compareTo(b));

  // Enforce strict monotonic non-decreasing rank order so dragging down the
  // rail can never teleport backwards even on unusual filtered subsets.
  final monotonic = <({String letter, int rankIndex})>[];
  int maxSeenRank = -1;
  for (final letter in sortedLetters) {
    final rank = letterRank[letter]!;
    if (rank < maxSeenRank) continue;
    monotonic.add((letter: letter, rankIndex: rank));
    maxSeenRank = rank;
  }
  return monotonic;
}

/// Pure perspective-crowd layout metrics for the **Spotlight Trio**
/// Communion of Saints vista.
class SaintCrowdMetrics {
  static const double maxCrowdWidth = 760.0;
  static const double rankScrollExtent = 128.0;
  static const int maxDepthRanks = 20;
  static const double _kPerspectiveDecay = 0.20;
  static const double _kDepthExponent = 1.15;

  final double availableWidth;
  final double availableHeight;
  final double bottomInset;
  final double crowdWidth;
  final double horizontalOffset;
  final int perRank;
  final double horizonY;
  final double frontFootY;
  final double frontSpriteSize;
  final double nameplateHeight;
  final double nameplateMaxWidth;
  final double coreSpread;
  final double textScale;
  final bool isCompactHeight;

  const SaintCrowdMetrics({
    required this.availableWidth,
    required this.availableHeight,
    this.bottomInset = 0.0,
    required this.crowdWidth,
    required this.horizontalOffset,
    required this.perRank,
    required this.horizonY,
    required this.frontFootY,
    required this.frontSpriteSize,
    required this.nameplateHeight,
    required this.nameplateMaxWidth,
    required this.coreSpread,
    required this.textScale,
    this.isCompactHeight = false,
  });

  factory SaintCrowdMetrics.compute({
    required double availableWidth,
    required double availableHeight,
    required double textScale,
    double bottomInset = 0.0,
    bool reserveAlphabetRail = false,
    bool isRtl = false,
  }) {
    final safeWidth = availableWidth.isFinite
        ? math.max(180.0, availableWidth)
        : 390.0;
    final safeHeight = availableHeight.isFinite
        ? math.max(100.0, availableHeight)
        : 480.0;
    final safeBottomInset = bottomInset.isFinite
        ? math.max(0.0, bottomInset)
        : 0.0;
    // Reserve the system bottom protected region (iOS home indicator / Android
    // gesture bar) so nameplates, scroll cue, and A–Z rail stay clear while the
    // celestial background still bleeds seamlessly edge-to-edge.
    final usableHeight = math.max(100.0, safeHeight - safeBottomInset);
    final isCompactHeight = usableHeight < 220.0;
    final clampedScale = textScale.clamp(1.0, 2.0).toDouble();

    final railPad = reserveAlphabetRail ? 26.0 : 0.0;
    final usableViewportWidth = math.max(176.0, safeWidth - railPad);
    final crowdWidth = math.min(usableViewportWidth, maxCrowdWidth);
    final leadingPad = isRtl ? railPad : 0.0;
    final horizontalOffset =
        leadingPad + (usableViewportWidth - crowdWidth) / 2.0;

    // Classic Spotlight Trio on phones & compact screens; expanded 5-saint
    // foreground stage on wide tablets/desktops.
    final perRank = crowdWidth >= 660.0 ? 5 : 3;

    // Reserve clean foreground floor space beneath the front rank's feet so
    // nameplates & feast subtitles NEVER overlap any saint's sprite or clip
    // into the bottom safe-area inset.
    final nameplateHeight = isCompactHeight
        ? (48.0 + (clampedScale - 1.0) * 18.0).clamp(48.0, 68.0).toDouble()
        : (54.0 + (clampedScale - 1.0) * 32.0).clamp(54.0, 92.0).toDouble();
    final bottomMargin = isCompactHeight ? 6.0 : 24.0;
    final floorHeight = isCompactHeight
        ? math.min(usableHeight * 0.46, nameplateHeight + bottomMargin + 4.0)
        : math.min(usableHeight * 0.42, nameplateHeight + bottomMargin + 4.0);

    // Keep horizon close to the top edge so the receding crowd fills the
    // vertical stage instead of leaving a large empty sky band.
    final horizonY = isCompactHeight
        ? (usableHeight * 0.025).clamp(4.0, 10.0).toDouble()
        : (usableHeight * 0.03).clamp(10.0, 20.0).toDouble();
    final minStageSpan = isCompactHeight ? 40.0 : 68.0;
    final frontFootY = math.max(
      horizonY + minStageSpan,
      usableHeight - floorHeight,
    );
    final stageSpan = math.max(minStageSpan, frontFootY - horizonY);

    final baseSpriteByWidth = perRank == 3
        ? (crowdWidth * 0.275).clamp(58.0, 100.0).toDouble()
        : (crowdWidth * 0.175).clamp(64.0, 96.0).toDouble();
    final frontSpriteSize = math.min(
      baseSpriteByWidth,
      stageSpan * (isCompactHeight ? 0.72 : 0.56),
    );

    // Keep foreground columns well-spaced and nameplates strictly narrower than
    // column pitch so adjacent front-row labels never collide horizontally.
    final sidePad = 8.0;
    final effectiveSpan = math.max(140.0, crowdWidth - sidePad * 2);
    final coreSpread = effectiveSpan / perRank;
    final nameplateMaxWidth = math.max(44.0, coreSpread - 6.0);

    return SaintCrowdMetrics(
      availableWidth: safeWidth,
      availableHeight: safeHeight,
      bottomInset: safeBottomInset,
      crowdWidth: crowdWidth,
      horizontalOffset: horizontalOffset,
      perRank: perRank,
      horizonY: horizonY,
      frontFootY: frontFootY,
      frontSpriteSize: frontSpriteSize,
      nameplateHeight: nameplateHeight,
      nameplateMaxWidth: nameplateMaxWidth,
      coreSpread: coreSpread,
      textScale: clampedScale,
      isCompactHeight: isCompactHeight,
    );
  }

  /// Perspective scale factor at continuous rank depth [z] (`z = 0` is the
  /// front spotlight rank; `z > 0` recedes into the golden horizon).
  double perspectiveScale(double z) {
    final zc = math.max(-1.8, z);
    if (zc >= 0) {
      return 1.0 / (1.0 + zc * _kPerspectiveDecay);
    }
    return 1.0 + (-zc) * 0.34;
  }

  /// Vertical foot baseline at continuous rank depth [z].
  ///
  /// Normalized for `0 <= z <= maxDepthRanks` so the crowd spans smoothly from
  /// [frontFootY] all the way up to [horizonY], and guaranteed to clear
  /// [availableHeight] cleanly by `z = -1.0` so outgoing saints glide fully
  /// off the bottom edge on every screen height, safe-area inset, and text scale.
  double footYForDepth(double z) {
    final zc = math.max(-1.8, z);
    if (zc >= 0) {
      final persp = perspectiveScale(zc);
      final minPersp = 1.0 / (1.0 + maxDepthRanks * _kPerspectiveDecay);
      final rawDepth = math.pow(persp, _kDepthExponent).toDouble();
      final farRaw = math.pow(minPersp, _kDepthExponent).toDouble();
      final depthT = ((rawDepth - farRaw) / (1.0 - farRaw)).clamp(0.0, 1.0);
      return horizonY + (frontFootY - horizonY) * depthT;
    }
    final nz = -zc;
    final exitSpan = math.max(
      (frontFootY - horizonY) * 0.56,
      (availableHeight - frontFootY) + frontSpriteSize * 1.48,
    );
    return frontFootY + exitSpan * (0.45 * nz + 0.55 * nz * nz);
  }

  /// Splits [saints] into sequential Spotlight ranks of size [perRank].
  List<List<Saint>> buildRanks(List<Saint> saints) {
    if (saints.isEmpty) return const [];
    final ranks = <List<Saint>>[];
    for (int i = 0; i < saints.length; i += perRank) {
      ranks.add(saints.sublist(i, math.min(i + perRank, saints.length)));
    }
    return ranks;
  }
}

/// Perspective-depth **Spotlight Trio** Communion of Saints view.
///
/// Renders the full 223-saint crowd shoulder-to-shoulder receding into a
/// glowing celestial horizon. Scrolling glides deeper ranks smoothly forward
/// into the foreground spotlight, and **only** the saints standing in the front
/// rank display crisp nameplates cleanly beneath their feet — never covering
/// any saint in the crowd.
class SaintCrowdView extends StatefulWidget {
  final List<Saint> saints;
  final DateTime? referenceDate;
  final SaintSortOption sortOption;
  final ValueChanged<Saint>? onSaintTap;
  final Widget? footer;

  const SaintCrowdView({
    super.key,
    required this.saints,
    this.referenceDate,
    this.sortOption = SaintSortOption.nameAsc,
    this.onSaintTap,
    this.footer,
  });

  @override
  State<SaintCrowdView> createState() => _SaintCrowdViewState();
}

class _SaintCrowdViewState extends State<SaintCrowdView> {
  late final ScrollController _scrollController;
  late final FocusNode _stageFocusNode;
  final Map<String, FocusNode> _saintFocusNodes = {};
  String? _pressedSaintId;
  String? _focusedSaintId;
  String? _scrubbingLetter;
  int _glideGeneration = 0;
  int? _keyboardTargetRank;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _stageFocusNode = FocusNode(
      debugLabel: 'SaintCrowdStageFocus',
      skipTraversal: true,
    );
  }

  FocusNode _focusNodeForSaint(String saintId) {
    return _saintFocusNodes.putIfAbsent(
      saintId,
      () => FocusNode(debugLabel: 'SaintCrowd_$saintId'),
    );
  }

  bool _saintListChanged(List<Saint> prev, List<Saint> next) {
    if (prev.length != next.length) return true;
    for (int i = 0; i < prev.length; i++) {
      if (prev[i].id != next[i].id) return true;
    }
    return false;
  }

  @override
  void didUpdateWidget(covariant SaintCrowdView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final listChanged =
        oldWidget.sortOption != widget.sortOption ||
        _saintListChanged(oldWidget.saints, widget.saints);
    if (listChanged) {
      _keyboardTargetRank = null;
      _glideGeneration++;
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0.0);
      }
    }
    final ids = widget.saints.map((s) => s.id).toSet();
    if (_pressedSaintId != null && !ids.contains(_pressedSaintId)) {
      _pressedSaintId = null;
    }
    if (_focusedSaintId != null && !ids.contains(_focusedSaintId)) {
      _focusedSaintId = null;
    }
    final staleIds = _saintFocusNodes.keys
        .where((id) => !ids.contains(id))
        .toList(growable: false);
    for (final id in staleIds) {
      _saintFocusNodes.remove(id)?.dispose();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _stageFocusNode.dispose();
    for (final node in _saintFocusNodes.values) {
      node.dispose();
    }
    _saintFocusNodes.clear();
    super.dispose();
  }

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

  void _handleSaintTap(Saint saint) {
    final handler = widget.onSaintTap;
    if (handler != null) {
      handler(saint);
    } else {
      SaintDetailsSheet.show(context, saint);
    }
  }

  Future<void> _glideToRank(
    int rankIndex,
    int totalRanks, {
    int? perRankForFocus,
  }) async {
    if (!_scrollController.hasClients || totalRanks <= 1) return;
    final clampedRank = rankIndex.clamp(0, totalRanks - 1);
    final target = (clampedRank * SaintCrowdMetrics.rankScrollExtent)
        .toDouble();
    final gen = ++_glideGeneration;
    try {
      await _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } finally {
      if (_glideGeneration == gen) {
        _keyboardTargetRank = null;
      }
    }
    if (!mounted || _glideGeneration != gen || perRankForFocus == null) return;
    if (!_stageFocusNode.hasFocus) return;
    final leadIdx = clampedRank * perRankForFocus;
    if (leadIdx >= 0 && leadIdx < widget.saints.length) {
      final leadSaint = widget.saints[leadIdx];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _glideGeneration != gen || !_stageFocusNode.hasFocus) {
          return;
        }
        final node = _saintFocusNodes[leadSaint.id];
        if (node != null && node.canRequestFocus) {
          node.requestFocus();
        }
      });
    }
  }

  void _jumpToRankImmediate(int rankIndex, int totalRanks) {
    if (!_scrollController.hasClients || totalRanks <= 1) return;
    _keyboardTargetRank = null;
    _glideGeneration++;
    final target =
        (rankIndex.clamp(0, totalRanks - 1) *
                SaintCrowdMetrics.rankScrollExtent)
            .toDouble();
    _scrollController.jumpTo(target);
  }

  void _stepRankBy(int delta, int totalRanks, int perRank) {
    if (!_scrollController.hasClients || totalRanks <= 1) return;
    final baseRank =
        _keyboardTargetRank ??
        (_scrollController.offset / SaintCrowdMetrics.rankScrollExtent).round();
    final nextRank = (baseRank + delta).clamp(0, totalRanks - 1);
    _keyboardTargetRank = nextRank;
    // Anchor focus on the stage container while the outgoing front rank
    // unmounts so repeated Arrow/PageUp/PageDown keys stay inside the crowd.
    if (!_stageFocusNode.hasPrimaryFocus) {
      _stageFocusNode.requestFocus();
    }
    _glideToRank(nextRank, totalRanks, perRankForFocus: perRank);
  }

  bool get _isAlphabeticalSort =>
      widget.sortOption == SaintSortOption.nameAsc ||
      widget.sortOption == SaintSortOption.nameDesc;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final today = widget.referenceDate ?? DateTime.now();
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final showAlphabetRail = _isAlphabeticalSort && widget.saints.length >= 18;

    return LayoutBuilder(
      builder: (context, constraints) {
        final metrics = SaintCrowdMetrics.compute(
          availableWidth: constraints.maxWidth,
          availableHeight: constraints.maxHeight,
          textScale: textScale,
          bottomInset: bottomInset,
          reserveAlphabetRail: showAlphabetRail,
          isRtl: isRtl,
        );
        final ranks = metrics.buildRanks(widget.saints);
        final totalRanks = ranks.length;
        final maxScrollExtent = math.max(
          0.0,
          (totalRanks - 1) * SaintCrowdMetrics.rankScrollExtent,
        );
        final alphabetEntries = showAlphabetRail
            ? buildCrowdAlphabetIndex(
                widget.saints,
                perRank: metrics.perRank,
                descending: widget.sortOption == SaintSortOption.nameDesc,
              )
            : const <({String letter, int rankIndex})>[];

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                _stepRankBy(1, totalRanks, metrics.perRank),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                _stepRankBy(-1, totalRanks, metrics.perRank),
            const SingleActivator(LogicalKeyboardKey.pageDown): () =>
                _stepRankBy(4, totalRanks, metrics.perRank),
            const SingleActivator(LogicalKeyboardKey.pageUp): () =>
                _stepRankBy(-4, totalRanks, metrics.perRank),
          },
          child: Focus(
            focusNode: _stageFocusNode,
            skipTraversal: true,
            child: Stack(
              children: [
                // Native Scrollable with AxisDirection.up: pulling down glides
                // distant saints 1:1 downward into the foreground spotlight,
                // while pushing up recedes them back toward the horizon.
                Scrollable(
                  key: const Key('saints_crowd_scroll_view'),
                  controller: _scrollController,
                  axisDirection: AxisDirection.up,
                  physics: const _CrowdRankSnapPhysics(
                    rankExtent: SaintCrowdMetrics.rankScrollExtent,
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  viewportBuilder: (context, ViewportOffset offset) {
                    return _PerspectiveScrollViewport(
                      offset: offset,
                      maxScrollExtent: maxScrollExtent,
                      onDimensionsCorrected: () {
                        if (mounted) {
                          setState(() {});
                        }
                      },
                      child: AnimatedBuilder(
                        animation: offset,
                        builder: (context, _) {
                          final pixels = offset.hasPixels ? offset.pixels : 0.0;
                          final scrollRank = totalRanks <= 1
                              ? 0.0
                              : (pixels / SaintCrowdMetrics.rankScrollExtent)
                                    .clamp(0.0, (totalRanks - 1).toDouble());
                          return _buildPerspectiveStage(
                            context: context,
                            theme: theme,
                            isDark: isDark,
                            metrics: metrics,
                            ranks: ranks,
                            scrollRank: scrollRank,
                            today: today,
                          );
                        },
                      ),
                    );
                  },
                ),

                // A–Z quick-scrub rail on trailing edge for alphabetical crowds
                if (showAlphabetRail && alphabetEntries.length >= 4)
                  PositionedDirectional(
                    end: 4,
                    top: metrics.isCompactHeight ? 4 : 8,
                    bottom:
                        (metrics.availableHeight -
                                metrics.frontFootY +
                                (metrics.isCompactHeight ? 4 : 10))
                            .clamp(
                              metrics.bottomInset + 16.0,
                              math.max(
                                metrics.bottomInset + 16.0,
                                metrics.availableHeight * 0.58,
                              ),
                            ),
                    child: _AlphabetScrubRail(
                      entries: alphabetEntries,
                      isDark: isDark,
                      activeLetter: _scrubbingLetter,
                      onScrubStart: (entry) {
                        setState(() => _scrubbingLetter = entry.letter);
                        _jumpToRankImmediate(entry.rankIndex, totalRanks);
                      },
                      onScrubUpdate: (entry) {
                        if (_scrubbingLetter != entry.letter) {
                          setState(() => _scrubbingLetter = entry.letter);
                          _jumpToRankImmediate(entry.rankIndex, totalRanks);
                        }
                      },
                      onScrubEnd: () {
                        if (_scrubbingLetter != null) {
                          setState(() => _scrubbingLetter = null);
                        }
                      },
                      onTapEntry: (entry) =>
                          _glideToRank(entry.rankIndex, totalRanks),
                    ),
                  ),

                // Floating golden letter callout while scrubbing the A–Z rail
                if (_scrubbingLetter != null)
                  Center(
                    child: IgnorePointer(
                      child: Container(
                        width: 60,
                        height: 60,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xEE2B2212)
                              : const Color(0xF2FFF6DF),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppThemeTokens.liturgicalGold,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.28),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: Text(
                          _scrubbingLetter!,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AppThemeTokens.liturgicalGold
                                : const Color(0xFF7B5608),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPerspectiveStage({
    required BuildContext context,
    required ThemeData theme,
    required bool isDark,
    required SaintCrowdMetrics metrics,
    required List<List<Saint>> ranks,
    required double scrollRank,
    required DateTime today,
  }) {
    final totalRanks = ranks.length;
    final W = metrics.availableWidth;
    final H = metrics.availableHeight;
    final centerX = metrics.horizontalOffset + metrics.crowdWidth / 2.0;
    final gold = AppThemeTokens.liturgicalGold;
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.52)
        : const Color(0xFF3E2E14).withValues(alpha: 0.22);

    // Subtle golden celestial horizon backdrop
    final bgTop = isDark ? const Color(0xFF281F10) : const Color(0xFFF4E6C5);
    final bgMid = isDark ? const Color(0xFF1A150D) : const Color(0xFFFAF3E2);
    final bgBot = isDark ? const Color(0xFF120E09) : theme.colorScheme.surface;

    final maxDepth = SaintCrowdMetrics.maxDepthRanks;
    final firstRank = math.max(0, scrollRank.floor() - 2);
    final lastRank = math.min(totalRanks - 1, scrollRank.ceil() + maxDepth);

    // Only fill shoulder-to-shoulder flanking perspective companions when we
    // have a substantial crowd (>= 12 saints) so narrow filter results never
    // hallucinate duplicate saints.
    final showFlankCrowd = widget.saints.length >= 12;
    final hasWideMargins = W > metrics.crowdWidth + 48.0;
    final corridorLeft = metrics.horizontalOffset;
    final corridorRight = metrics.horizontalOffset + metrics.crowdWidth;
    const maxFlankSlots = 8;

    final spriteWidgets = <Widget>[];
    final nameplateWidgets = <Widget>[];

    // Paint ranks strictly back-to-front (largest z -> smallest z).
    for (int r = lastRank; r >= firstRank; r--) {
      final z = r - scrollRank;
      if (z > maxDepth || z < -1.8) continue;

      final persp = metrics.perspectiveScale(z);
      final baseFootY = metrics.footYForDepth(z);
      final baseSpriteSize = metrics.frontSpriteSize * persp;

      // Only cull outgoing foreground ranks once even the tallest saint in
      // that rank has completely exited past the bottom edge of the viewport.
      if (z < 0 && baseFootY - baseSpriteSize * 1.15 > H) continue;

      // Keep foreground & outgoing saints crisp as they glide off the bottom
      // edge; attenuate distance and celestial horizon mist multiplicatively so
      // rankAlpha stays strictly continuous and monotonic across 0..maxDepth.
      double rankAlpha = 1.0;
      if (z > 4.0) {
        rankAlpha *= (1.0 - ((z - 4.0) / (maxDepth - 4.0)) * 0.36).clamp(
          0.18,
          1.0,
        );
      }
      if (z > maxDepth - 5.0) {
        rankAlpha *= ((maxDepth - z) / 5.0).clamp(0.0, 1.0);
      }
      if (rankAlpha <= 0.02) continue;

      final rankSaints = ranks[r];
      final count = rankSaints.length;
      final startIdx = r * metrics.perRank;

      // Perspective column spread tightens smoothly toward the horizon
      final spreadAtDepth = metrics.coreSpread * (0.24 + 0.76 * persp);

      // Gentle brick stagger in the distance that centers cleanly as z -> 0
      final staggerBlend = (z / 0.85).clamp(0.0, 1.0);
      final brickShift =
          (r.isOdd ? 0.36 : -0.06) * spreadAtDepth * staggerBlend;

      // 1a. Shoulder-to-shoulder flanking companions on full ranks. Use a fixed
      // slot count (never stepping discontinuously with z) and smoothly part
      // flank spacing as z -> 0 so companions glide naturally past the left
      // and right screen edges instead of popping out while still visible.
      if (showFlankCrowd && count == metrics.perRank) {
        final flankSpacingFactor =
            0.88 + 0.28 * (1.0 - (z / 1.5).clamp(0.0, 1.0));
        final baseFlankAlpha = rankAlpha * 0.94;
        if (baseFlankAlpha > 0.02) {
          for (final side in const [-1, 1]) {
            for (int f = 1; f <= maxFlankSlots; f++) {
              final slot = side < 0
                  ? -((count - 1) / 2.0 + f)
                  : ((count - 1) / 2.0 + f);
              final cx =
                  centerX +
                  slot * spreadAtDepth * flankSpacingFactor +
                  brickShift;
              final pseudoIdx =
                  (startIdx + f * 13 + (side > 0 ? 7 : 31) + r * 5) %
                  widget.saints.length;
              final flankSaint = widget.saints[pseudoIdx];
              final h = stableCrowdHash('${flankSaint.id}_${r}_${side}_$f');
              final yJit = ((h % 7) - 3) * 1.3 * persp;
              final scaleVar = 0.94 + (((h >> 6) % 10) / 100.0);
              final sz = baseSpriteSize * scaleVar;
              final footY = baseFootY + yJit;

              // Once horizontally outside the viewport on this side, all larger
              // f slots are strictly further out — break immediately.
              if ((side < 0 && cx + sz / 2.0 <= 0.0) ||
                  (side > 0 && cx - sz / 2.0 >= W)) {
                break;
              }
              if (footY - sz >= H || footY <= 0.0) {
                continue;
              }

              // On ultrawide tablets/desktops, smoothly feather flank saints
              // across a 64px corridor edge so they dissolve cleanly rather
              // than clipping against an invisible inner boundary.
              double edgeFade = 1.0;
              if (hasWideMargins) {
                if (cx < corridorLeft) {
                  edgeFade = (1.0 - (corridorLeft - cx) / 64.0).clamp(0.0, 1.0);
                } else if (cx > corridorRight) {
                  edgeFade = (1.0 - (cx - corridorRight) / 64.0).clamp(
                    0.0,
                    1.0,
                  );
                }
              }
              final flankAlpha = baseFlankAlpha * edgeFade;
              if (flankAlpha <= 0.02) {
                if (hasWideMargins && edgeFade <= 0.02) break;
                continue;
              }

              spriteWidgets.add(
                Positioned(
                  key: ValueKey('crowd_flank_${r}_${side}_$f'),
                  left: cx - sz / 2.0,
                  top: footY - sz,
                  width: sz,
                  height: sz,
                  child: IgnorePointer(
                    child: SaintSpriteImage(
                      assetPath: flankSaint.primarySpriteAssetPath,
                      size: sz,
                      fallbackIcon: flankSaint.categoryIcon,
                      fallbackColor: flankSaint.categoryColor(theme),
                      opacity: flankAlpha,
                    ),
                  ),
                ),
              );
            }
          }
        }
      }

      // 1b. Core rank saints (each smoothly glides forward to become the front
      // Spotlight Trio / Quintet!)
      for (int c = 0; c < count; c++) {
        final saint = rankSaints[c];
        final offsetFromMid = c - (count - 1) / 2.0;
        final hash = stableCrowdHash(saint.id);
        final xJit = (((hash >> 8) % 7) - 3) * 1.3 * persp * staggerBlend;
        final yJit = ((hash % 7) - 3) * 1.2 * persp * staggerBlend;
        final scaleVar = 0.96 + (((hash >> 16) % 9) / 100.0) * staggerBlend;

        // Subtle center-hero prominence when standing in the front spotlight
        final isCenterHero = count.isOdd && c == count ~/ 2;
        final heroFactor = isCenterHero ? (1.0 - staggerBlend) : 0.0;
        final heroBoost = 1.0 + 0.07 * heroFactor;
        final heroStepDown = 5.0 * heroFactor;

        final cx = centerX + offsetFromMid * spreadAtDepth + brickShift + xJit;
        final sz = baseSpriteSize * scaleVar * heroBoost;
        final footY = baseFootY + yJit + heroStepDown;

        // Cull outgoing core saints only once completely off the bottom edge.
        if (z < 0 && footY - sz >= H) continue;

        final isFeastToday = saint.hasFeastOnDate(today.month, today.day);
        final isMary = saint.id == 'mary-mother-of-god';
        final isFrontRank = z.abs() < 0.48;
        final isPressed = _pressedSaintId == saint.id;
        final isFocused = _focusedSaintId == saint.id;

        void onTapSaint() {
          if (isFrontRank) {
            _handleSaintTap(saint);
          } else {
            _glideToRank(r, totalRanks);
          }
        }

        // Glow + shadow + crisp sprite in Layer 1 (applying alpha directly into
        // paints/images to avoid offscreen GPU saveLayer allocations per frame)
        final auraSize = sz * 1.22;
        if ((isFeastToday || isMary) && z < 6.5) {
          spriteWidgets.add(
            Positioned(
              left: cx - auraSize / 2.0,
              top: footY - sz * 0.52 - auraSize / 2.0,
              width: auraSize,
              height: auraSize,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        (isFeastToday ? gold : AppThemeTokens.marianBlue)
                            .withValues(
                              alpha: (isFeastToday ? 0.42 : 0.28) * rankAlpha,
                            ),
                        Colors.transparent,
                      ],
                      stops: const [0.12, 0.78],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        // Soft elliptical ground shadow beneath the saint's feet (skip blur
        // passes for distant ranks where 3px shadows are occluded by closer rows)
        if (z < 8.0) {
          final shadowW = sz * 0.64;
          final shadowH = (9.5 * persp).clamp(3.0, 10.0);
          spriteWidgets.add(
            Positioned(
              left: cx - shadowW / 2.0,
              top: footY - shadowH * 0.65,
              width: shadowW,
              height: shadowH,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _EllipticalShadowPainter(
                    shadowColor.withValues(alpha: shadowColor.a * rankAlpha),
                  ),
                ),
              ),
            ),
          );
        }

        final semanticLabel = StringBuffer(saint.name);
        if (saint.isDoctor) {
          semanticLabel.write(', Doctor of the Church');
        }
        if (isFeastToday) {
          semanticLabel.write(', Feast Day today');
        }

        final spriteWidget = AnimatedScale(
          scale: isPressed ? 0.93 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: Stack(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.none,
            children: [
              IgnorePointer(
                child: SizedBox(
                  width: sz,
                  height: sz,
                  child: SaintSpriteImage(
                    assetPath: saint.primarySpriteAssetPath,
                    size: sz,
                    fallbackIcon: saint.categoryIcon,
                    fallbackColor: saint.categoryColor(theme),
                    opacity: rankAlpha,
                  ),
                ),
              ),
              // Centered body hit box so transparent corners never steal taps
              SizedBox(
                width: sz * 0.72,
                height: sz * 0.88,
                child: const ColoredBox(color: Colors.transparent),
              ),
            ],
          ),
        );

        final isOutgoing = z <= -0.48;
        final interactiveSprite = IgnorePointer(
          ignoring: isOutgoing,
          child: MouseRegion(
            opaque: false,
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              key: Key('saint_tile_${saint.id}'),
              behavior: HitTestBehavior.deferToChild,
              onTapDown: (_) => _setPressed(saint.id, true),
              onTapUp: (_) => _setPressed(saint.id, false),
              onTapCancel: () => _setPressed(saint.id, false),
              onTap: onTapSaint,
              child: spriteWidget,
            ),
          ),
        );

        // Front-rank saints expose full keyboard Focus & deduplicated Semantics;
        // distant ranks remain tappable (to call forward) without flooding the
        // accessibility tree with 40 background nodes at once.
        final Widget positionedChild = isFrontRank
            ? Semantics(
                button: true,
                excludeSemantics: true,
                label: semanticLabel.toString(),
                onTap: onTapSaint,
                child: Actions(
                  actions: <Type, Action<Intent>>{
                    ActivateIntent: CallbackAction<ActivateIntent>(
                      onInvoke: (_) {
                        onTapSaint();
                        return null;
                      },
                    ),
                    ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
                      onInvoke: (_) {
                        onTapSaint();
                        return null;
                      },
                    ),
                  },
                  child: Focus(
                    focusNode: _focusNodeForSaint(saint.id),
                    onFocusChange: (focused) => _setFocused(saint.id, focused),
                    child: interactiveSprite,
                  ),
                ),
              )
            : ExcludeSemantics(child: interactiveSprite);

        spriteWidgets.add(
          Positioned(
            key: ValueKey('crowd_pos_${saint.id}'),
            left: cx - sz / 2.0,
            top: footY - sz,
            width: sz,
            height: sz,
            child: positionedChild,
          ),
        );

        // ONLY saints arriving in the front Spotlight rank display their name
        // cleanly below their feet on the dedicated foreground floor!
        if (z > -0.52 && z < 0.58) {
          final labelAlpha = z >= 0
              ? (1.0 - z / 0.54).clamp(0.0, 1.0)
              : (1.0 + z / 0.48).clamp(0.0, 1.0);
          if (labelAlpha > 0.02) {
            // Anchor each nameplate cleanly to its uncluttered column center
            final colCenterX = centerX + offsetFromMid * metrics.coreSpread;
            final minPillLeft = metrics.horizontalOffset + 2.0;
            final maxPillLeft = math.max(
              minPillLeft,
              metrics.horizontalOffset +
                  metrics.crowdWidth -
                  metrics.nameplateMaxWidth -
                  2.0,
            );
            final pillLeft = (colCenterX - metrics.nameplateMaxWidth / 2.0)
                .clamp(minPillLeft, maxPillLeft)
                .toDouble();
            final pillTopGap = metrics.isCompactHeight ? 4.0 : 8.0;

            nameplateWidgets.add(
              Positioned(
                key: ValueKey('crowd_pill_pos_${saint.id}'),
                left: pillLeft,
                top: metrics.frontFootY + pillTopGap + z * 8.0,
                width: metrics.nameplateMaxWidth,
                child: IgnorePointer(
                  ignoring: !isFrontRank,
                  child: Opacity(
                    opacity: labelAlpha,
                    child: _SpotlightNameplate(
                      saint: saint,
                      maxWidth: metrics.nameplateMaxWidth,
                      isFeastToday: isFeastToday,
                      isCompactHeight: metrics.isCompactHeight,
                      pressed: isPressed,
                      focused: isFocused,
                      onPressedChanged: (p) => _setPressed(saint.id, p),
                      onTap: () => _handleSaintTap(saint),
                    ),
                  ),
                ),
              ),
            );
          }
        }
      }
    }

    // Show Scripture footer cleanly in the spacious horizon sky when the crowd
    // is small (<= 1 rank, e.g. filtered view) OR gently when reaching the end
    // of the crowd, provided there is enough vertical sky headroom.
    final hasSkyHeadroom =
        (metrics.frontFootY - metrics.frontSpriteSize) >
        (100.0 * metrics.textScale);
    final showFooterInSky =
        widget.footer != null &&
        hasSkyHeadroom &&
        (totalRanks <= 1 || scrollRank >= totalRanks - 1.35);

    final leadRank = scrollRank.round().clamp(0, math.max(0, totalRanks - 1));
    final rangeStart = totalRanks == 0 ? 0 : leadRank * metrics.perRank + 1;
    final rangeEnd = math.min(
      widget.saints.length,
      rangeStart + metrics.perRank - 1,
    );

    return RepaintBoundary(
      child: SizedBox(
        width: W,
        height: H,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // 1. Celestial Horizon Sky & Ground Backdrop
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [bgTop, bgMid, bgBot],
                    stops: const [0.0, 0.42, 1.0],
                  ),
                ),
              ),
            ),
            // Golden vanishing-point radiance at top center
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.0, -0.88),
                      radius: 1.05,
                      colors: [
                        gold.withValues(alpha: isDark ? 0.24 : 0.24),
                        gold.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.72],
                    ),
                  ),
                ),
              ),
            ),

            // Optional Hebrews 12:1 quote in the open golden sky when few saints
            // are displayed or at the end of the assembly
            if (showFooterInSky)
              Positioned(
                left: metrics.horizontalOffset + 12,
                right: W - (metrics.horizontalOffset + metrics.crowdWidth) + 12,
                top: 8,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: totalRanks <= 1
                        ? 0.92
                        : ((scrollRank - (totalRanks - 1.35)) / 0.35).clamp(
                            0.0,
                            0.9,
                          ),
                    child: widget.footer!,
                  ),
                ),
              ),

            // 2. Luminous Foreground Floor & Step Line beneath the Front Trio
            // Painted behind sprites so outgoing saints walk cleanly past the
            // bottom edge rather than getting faded out mid-body behind the floor.
            Positioned(
              left: 0,
              right: 0,
              top: metrics.frontFootY - 6,
              bottom: 0,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        bgBot.withValues(alpha: 0.0),
                        bgBot.withValues(alpha: isDark ? 0.90 : 0.94),
                        bgBot,
                      ],
                      stops: const [0.0, 0.22, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: metrics.horizontalOffset + 16,
              width: math.max(0.0, metrics.crowdWidth - 32),
              top: metrics.frontFootY + 3,
              height: 1,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        gold.withValues(alpha: 0.0),
                        gold.withValues(alpha: isDark ? 0.32 : 0.28),
                        gold.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // 3. Perspective Crowd Sprites (Back-to-Front)
            ...spriteWidgets,

            // 4. Clean Foreground Nameplates (ONLY Front Spotlight Rank!)
            ...nameplateWidgets,

            // 5. Subtle Front-Rank Indicator & Scroll Cue cleanly above system
            // bottom protected region (home indicator / gesture bar)
            if (totalRanks > 1 && !metrics.isCompactHeight)
              Positioned(
                left: metrics.horizontalOffset,
                width: metrics.crowdWidth,
                bottom: metrics.bottomInset + 6.0,
                child: IgnorePointer(
                  child: Text(
                    '$rangeStart–$rangeEnd of ${widget.saints.length} • Pull down to bring saints forward',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    textScaler: const TextScaler.linear(1.0),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10.0,
                      color: theme.colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.65,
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

/// Roomy foreground nameplate displayed cleanly beneath a front-rank saint's
/// feet (never overlapping any saint in the crowd).
class _SpotlightNameplate extends StatelessWidget {
  final Saint saint;
  final double maxWidth;
  final bool isFeastToday;
  final bool isCompactHeight;
  final bool pressed;
  final bool focused;
  final ValueChanged<bool> onPressedChanged;
  final VoidCallback onTap;

  const _SpotlightNameplate({
    required this.saint,
    required this.maxWidth,
    required this.isFeastToday,
    this.isCompactHeight = false,
    required this.pressed,
    required this.focused,
    required this.onPressedChanged,
    required this.onTap,
  });

  String _compactFeastSubtitle() {
    if (isFeastToday) return 'FEAST TODAY';
    final raw = (saint.feastDay ?? '').trim();
    if (raw.isEmpty) return '';
    return raw.split('/').first.trim();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final displayLabel = crowdSaintDisplayName(saint);
    final subtitle = _compactFeastSubtitle();
    final gold = AppThemeTokens.liturgicalGold;

    final pillBg = isFeastToday
        ? (isDark
              ? const Color(0xFF2D2412).withValues(alpha: 0.96)
              : const Color(0xFFFFF6DF).withValues(alpha: 0.98))
        : theme.colorScheme.surface.withValues(alpha: isDark ? 0.92 : 0.96);
    final pillBorder = focused
        ? theme.colorScheme.primary
        : isFeastToday
        ? gold.withValues(alpha: 0.85)
        : theme.colorScheme.outlineVariant.withValues(
            alpha: isDark ? 0.35 : 0.45,
          );
    final pillBorderWidth = focused ? 1.8 : (isFeastToday ? 1.1 : 0.8);

    final clampedScaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: isCompactHeight ? 1.25 : 1.8);
    final nameStyle = theme.textTheme.labelSmall?.copyWith(
      fontSize: isCompactHeight ? 9.8 : 10.5,
      height: 1.12,
      fontWeight: FontWeight.w700,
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
              scale: pressed ? 0.94 : 1.0,
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOut,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Container(
                  key: Key('saint_pill_${saint.id}'),
                  padding: EdgeInsets.symmetric(
                    horizontal: 6.0,
                    vertical: isCompactHeight ? 2.5 : 4.0,
                  ),
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: pillBorder,
                      width: pillBorderWidth,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      saint.isDoctor
                          ? Text.rich(
                              TextSpan(
                                children: [
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                        end: 2.0,
                                      ),
                                      child: Icon(
                                        Icons.star_rounded,
                                        size: 10.5,
                                        color: gold,
                                      ),
                                    ),
                                  ),
                                  TextSpan(text: displayLabel),
                                ],
                              ),
                              maxLines: isCompactHeight ? 1 : 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              textScaler: clampedScaler,
                              style: nameStyle,
                            )
                          : Text(
                              displayLabel,
                              maxLines: isCompactHeight ? 1 : 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              textScaler: clampedScaler,
                              style: nameStyle,
                            ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 1.5),
                        if (isFeastToday)
                          Container(
                            key: Key('saint_feast_badge_${saint.id}'),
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
                          )
                        else
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            textScaler: const TextScaler.linear(1.0),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 9.0,
                              height: 1.1,
                              color: theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.78),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive A–Z quick-scrub rail along the trailing edge of the stage.
class _AlphabetScrubRail extends StatelessWidget {
  final List<({String letter, int rankIndex})> entries;
  final bool isDark;
  final String? activeLetter;
  final ValueChanged<({String letter, int rankIndex})> onScrubStart;
  final ValueChanged<({String letter, int rankIndex})> onScrubUpdate;
  final VoidCallback onScrubEnd;
  final ValueChanged<({String letter, int rankIndex})> onTapEntry;

  const _AlphabetScrubRail({
    required this.entries,
    required this.isDark,
    required this.activeLetter,
    required this.onScrubStart,
    required this.onScrubUpdate,
    required this.onScrubEnd,
    required this.onTapEntry,
  });

  ({String letter, int rankIndex}) _entryForOffset(
    double localY,
    double totalHeight,
    List<({String letter, int rankIndex})> list,
  ) {
    if (totalHeight <= 0 || list.isEmpty) return entries.first;
    final idx = ((localY / totalHeight) * list.length).floor().clamp(
      0,
      list.length - 1,
    );
    return list[idx];
  }

  @override
  Widget build(BuildContext context) {
    final gold = AppThemeTokens.liturgicalGold;
    return LayoutBuilder(
      builder: (context, constraints) {
        final railHeight = constraints.maxHeight;
        // Sample evenly if viewport is very short so letters never overflow.
        final maxLetters = math.max(4, (railHeight / 14.0).floor());
        final visibleEntries = entries.length <= maxLetters
            ? entries
            : List.generate(maxLetters, (i) {
                final idx = ((i * (entries.length - 1)) / (maxLetters - 1))
                    .round()
                    .clamp(0, entries.length - 1);
                return entries[idx];
              });

        return GestureDetector(
          key: const Key('saints_alphabet_rail'),
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: (d) => onScrubStart(
            _entryForOffset(d.localPosition.dy, railHeight, visibleEntries),
          ),
          onVerticalDragUpdate: (d) => onScrubUpdate(
            _entryForOffset(d.localPosition.dy, railHeight, visibleEntries),
          ),
          onVerticalDragEnd: (_) => onScrubEnd(),
          onVerticalDragCancel: onScrubEnd,
          child: Container(
            width: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xDC1A140B) : const Color(0xE8FBF7EE),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: gold.withValues(alpha: isDark ? 0.28 : 0.30),
                width: 0.7,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: visibleEntries
                  .map((entry) {
                    final isActive = activeLetter == entry.letter;
                    return Expanded(
                      child: GestureDetector(
                        key: Key('saints_rail_letter_${entry.letter}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTapEntry(entry),
                        child: Center(
                          child: Text(
                            entry.letter,
                            textScaler: const TextScaler.linear(1.0),
                            style: TextStyle(
                              fontSize: 9.0,
                              height: 1.0,
                              fontWeight: isActive
                                  ? FontWeight.w900
                                  : FontWeight.w700,
                              color: isActive
                                  ? gold
                                  : (isDark
                                        ? const Color(0xCCE8D5A3)
                                        : const Color(0xCC6D5218)),
                            ),
                          ),
                        ),
                      ),
                    );
                  })
                  .toList(growable: false),
            ),
          ),
        );
      },
    );
  }
}

/// Custom scroll physics that allows fluid multi-rank flings while settling
/// cleanly onto an integer rank so a crisp Spotlight Trio always frames the
/// foreground at rest.
class _CrowdRankSnapPhysics extends ScrollPhysics {
  final double rankExtent;

  const _CrowdRankSnapPhysics({required this.rankExtent, super.parent});

  @override
  _CrowdRankSnapPhysics applyTo(ScrollPhysics? ancestor) {
    return _CrowdRankSnapPhysics(
      rankExtent: rankExtent,
      parent: buildParent(ancestor),
    );
  }

  double _estimateLandingPixels(Simulation sim, double fallbackPixels) {
    // Sample finite timestamps instead of calling sim.x(double.infinity),
    // which evaluates 0 * Infinity = double.nan under BouncingScrollSimulation
    // on iOS and macOS.
    double lastFinite = fallbackPixels;
    for (double t = 0.25; t <= 4.0; t += 0.25) {
      final candidate = sim.x(t);
      if (candidate.isFinite) {
        lastFinite = candidate;
      }
      if (sim.isDone(t)) {
        return lastFinite;
      }
    }
    return lastFinite;
  }

  double _snapTarget(double pixels, ScrollMetrics position) {
    if (rankExtent <= 0 || position.maxScrollExtent <= 0 || !pixels.isFinite) {
      return position.minScrollExtent;
    }
    final snapped = (pixels / rankExtent).round() * rankExtent;
    return snapped.clamp(position.minScrollExtent, position.maxScrollExtent);
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    // Delegate out-of-range overscroll (e.g. iOS BouncingScrollPhysics
    // rubber-banding) and boundary flings directly to the parent physics.
    if (position.maxScrollExtent <= 0 ||
        position.outOfRange ||
        (velocity <= 0.0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0.0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }

    final parentSim = super.createBallisticSimulation(position, velocity);
    final landingPixels = parentSim != null
        ? _estimateLandingPixels(parentSim, position.pixels)
        : position.pixels;
    final safeLanding = landingPixels.isFinite
        ? landingPixels
        : position.pixels;
    final target = _snapTarget(safeLanding, position);
    if ((target - position.pixels).abs() < 0.5 && velocity.abs() < 10.0) {
      return null;
    }

    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: toleranceFor(position),
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// Lightweight viewport widget that reports viewport & content dimensions to a
/// [Scrollable]'s [ViewportOffset] without physically translating the 3D
/// perspective stage off screen.
class _PerspectiveScrollViewport extends SingleChildRenderObjectWidget {
  final ViewportOffset offset;
  final double maxScrollExtent;
  final VoidCallback? onDimensionsCorrected;

  const _PerspectiveScrollViewport({
    required this.offset,
    required this.maxScrollExtent,
    this.onDimensionsCorrected,
    required super.child,
  });

  @override
  _RenderPerspectiveScrollViewport createRenderObject(BuildContext context) {
    return _RenderPerspectiveScrollViewport(
      offset: offset,
      maxScrollExtent: maxScrollExtent,
      onDimensionsCorrected: onDimensionsCorrected,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPerspectiveScrollViewport renderObject,
  ) {
    renderObject
      ..offset = offset
      ..maxScrollExtent = maxScrollExtent
      ..onDimensionsCorrected = onDimensionsCorrected;
  }
}

class _RenderPerspectiveScrollViewport extends RenderProxyBox {
  ViewportOffset _offset;
  double _maxScrollExtent;
  VoidCallback? _onDimensionsCorrected;
  bool _correctionCallbackScheduled = false;

  _RenderPerspectiveScrollViewport({
    required ViewportOffset offset,
    required double maxScrollExtent,
    VoidCallback? onDimensionsCorrected,
  }) : this._internal(offset, maxScrollExtent, onDimensionsCorrected);

  _RenderPerspectiveScrollViewport._internal(
    this._offset,
    this._maxScrollExtent,
    this._onDimensionsCorrected,
  );

  set offset(ViewportOffset value) {
    if (_offset == value) return;
    _offset = value;
    markNeedsLayout();
  }

  set maxScrollExtent(double value) {
    if (_maxScrollExtent == value) return;
    _maxScrollExtent = value;
    markNeedsLayout();
  }

  set onDimensionsCorrected(VoidCallback? value) {
    _onDimensionsCorrected = value;
  }

  @override
  void performLayout() {
    super.performLayout();
    final viewportAccepted = _offset.applyViewportDimension(size.height);
    final contentAccepted = _offset.applyContentDimensions(
      0.0,
      _maxScrollExtent,
    );
    if ((!viewportAccepted || !contentAccepted) &&
        !_correctionCallbackScheduled) {
      _correctionCallbackScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _correctionCallbackScheduled = false;
        if (attached) {
          _onDimensionsCorrected?.call();
        }
      });
    }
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
    canvas.drawOval(rect.deflate(1.5), paint);
  }

  @override
  bool shouldRepaint(_EllipticalShadowPainter oldDelegate) =>
      oldDelegate.color != color;
}
