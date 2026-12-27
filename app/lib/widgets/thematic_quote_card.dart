import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/thematic_bookmark_helper.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/logic/user_settings_model.dart';
import 'package:twelve_stars/widgets/library/library_book_cover.dart';
import 'package:twelve_stars/widgets/library/library_shelf_model.dart';

/// Full-bleed "Illuminated Folio" passage card for the vertical swipe browser.
///
/// Harmonizes the vertical passage reader with the Library overhaul:
/// - Subtle book-binding top wash and gilt hairline rule driven by
///   [LibraryBookStyles.forBook]
/// - Illuminated `CinzelDecorative` initial + reader-synced body typography
/// - Collapsible subtle reflection insight
/// - Compact scrollable TikTok-style right action rail (mini [LibraryBookCover]
///   opening the Book Detail Sheet / Desk toggle, Star favorite with double-tap
///   burst, Note composer, and Copy/Share)
/// - Responsive bottom attribution dock with clickable Saint bio,
///   `Read in Context` CTA, and tappable `#theme` chips to pivot the stream.
class ThematicQuoteCard extends StatefulWidget {
  final ThematicPassage passage;
  final bool isBookmarked;
  final VoidCallback onToggleBookmark;
  final VoidCallback onOpenReaderContext;
  final ValueChanged<String>? onShowSaintDetails;
  final LibraryBookItem? resolvedBook;
  final bool isOnDesk;
  final int noteCount;
  final VoidCallback? onOpenBookSheet;
  final VoidCallback? onOpenNotes;
  final VoidCallback? onShare;
  final ValueChanged<String>? onSelectTheme;
  final double fontSize;
  final double? progressFraction;

  const ThematicQuoteCard({
    super.key,
    required this.passage,
    required this.isBookmarked,
    required this.onToggleBookmark,
    required this.onOpenReaderContext,
    this.onShowSaintDetails,
    this.resolvedBook,
    this.isOnDesk = false,
    this.noteCount = 0,
    this.onOpenBookSheet,
    this.onOpenNotes,
    this.onShare,
    this.onSelectTheme,
    this.fontSize = kDefaultReaderFontSize,
    this.progressFraction,
  });

  @override
  State<ThematicQuoteCard> createState() => _ThematicQuoteCardState();
}

class _ThematicQuoteCardState extends State<ThematicQuoteCard>
    with SingleTickerProviderStateMixin {
  bool _showReflection = true;
  late final AnimationController _burstController;
  late final Animation<double> _burstScale;
  late final Animation<double> _burstOpacity;

  // Deep antique gold for WCAG >= 3:1 UI contrast on light parchment; luminous
  // warm gold on dark surfaces.
  static const Color _goldStarLight = Color(0xFF9E7214);
  static const Color _goldStarDark = Color(0xFFE8C87A);
  static const Color _parchmentLightBg = Color(0xFFFBF8F1);

  static final RegExp _unicodeLetter = RegExp(r'\p{L}', unicode: true);
  static final RegExp _unicodeCombiningMark = RegExp(r'\p{M}', unicode: true);
  static const Set<String> _leadingQuoteChars = {
    '"',
    '“',
    "'",
    '‘',
    '«',
    '(',
    '[',
  };

  @override
  void initState() {
    super.initState();
    _burstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
    );
    _burstScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.45,
          end: 1.25,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.25,
          end: 1.5,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: 55,
      ),
    ]).animate(_burstController);
    _burstOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.95), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.95, end: 0.0), weight: 70),
    ]).animate(_burstController);
  }

  bool _isSamePassage(ThematicPassage a, ThematicPassage b) {
    return a.bookId == b.bookId &&
        a.sectionId == b.sectionId &&
        a.itemIndex == b.itemIndex &&
        a.keyExcerpt == b.keyExcerpt &&
        a.primaryTheme == b.primaryTheme;
  }

  @override
  void didUpdateWidget(covariant ThematicQuoteCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isSamePassage(oldWidget.passage, widget.passage)) {
      _showReflection = true;
      _burstController.reset();
    }
  }

  @override
  void dispose() {
    _burstController.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    if (widget.passage.isScripturePassage) return;
    if (!widget.isBookmarked) {
      widget.onToggleBookmark();
    }
    _burstController.forward(from: 0.0);
  }

  LibraryBookItem _effectiveBook() {
    if (widget.resolvedBook != null) return widget.resolvedBook!;
    if (widget.passage.isScripturePassage) {
      return LibraryBookItem(
        id: 'sacred-scripture',
        title: widget.passage.bookTitle,
        subtitle: widget.passage.author,
        category: 'Sacred Scripture',
        author: widget.passage.author,
        description: '',
      );
    }
    final target = ThematicBookmarkHelper.resolveReaderLaunchTarget(
      widget.passage,
      fallbackIfMissing: true,
    );
    if (target != null) return target.bookItem;
    return LibraryBookItem(
      id: widget.passage.bookId,
      title: widget.passage.bookTitle,
      subtitle: '',
      category: 'Spiritual Classics',
      author: widget.passage.author,
      authorSaintId: widget.passage.authorSaintId,
      description: '',
    );
  }

  List<String> _themeChips() {
    final ids = <String>[];
    void addIfValid(String id) {
      if (id.isNotEmpty && !ids.contains(id)) {
        ids.add(id);
      }
    }

    addIfValid(widget.passage.primaryTheme);
    for (final sec in widget.passage.secondaryThemes) {
      if (ids.length >= 4) break;
      addIfValid(sec);
    }
    return ids;
  }

  String _shortThemeLabel(String themeId) {
    final full = ThematicHelper.getThemeTitle(themeId);
    final ampIdx = full.indexOf(' & ');
    if (ampIdx > 0 && full.length > 26) {
      return full.substring(0, ampIdx);
    }
    final colonIdx = full.indexOf(': ');
    if (colonIdx > 0 && full.length > 26) {
      return full.substring(colonIdx + 2);
    }
    return full;
  }

  TextSpan _buildIlluminatedQuoteSpan(
    String quote,
    TextStyle bodyStyle,
    Color accentColor,
  ) {
    if (quote.isEmpty) {
      return TextSpan(text: quote, style: bodyStyle);
    }
    final runes = quote.runes.toList();
    // Skip any leading quotation mark / opening bracket so quoted passages
    // still receive an illuminated initial on their first letter.
    var letterIdx = 0;
    while (letterIdx < runes.length &&
        _leadingQuoteChars.contains(String.fromCharCode(runes[letterIdx]))) {
      letterIdx++;
    }
    if (letterIdx >= runes.length) {
      return TextSpan(text: quote, style: bodyStyle);
    }
    final baseChar = String.fromCharCode(runes[letterIdx]);
    if (!_unicodeLetter.hasMatch(baseChar)) {
      return TextSpan(text: quote, style: bodyStyle);
    }
    // Keep any trailing combining diacritical marks attached to the initial.
    var clusterEnd = letterIdx + 1;
    while (clusterEnd < runes.length &&
        _unicodeCombiningMark.hasMatch(
          String.fromCharCode(runes[clusterEnd]),
        )) {
      clusterEnd++;
    }

    final prefix = letterIdx > 0
        ? String.fromCharCodes(runes.sublist(0, letterIdx))
        : '';
    final initialCluster = String.fromCharCodes(
      runes.sublist(letterIdx, clusterEnd),
    );
    final rest = String.fromCharCodes(runes.sublist(clusterEnd));

    return TextSpan(
      children: [
        if (prefix.isNotEmpty)
          TextSpan(
            text: prefix,
            style: bodyStyle.copyWith(color: accentColor),
          ),
        TextSpan(
          text: initialCluster,
          style: bodyStyle.copyWith(
            fontFamily: 'CinzelDecorative',
            fontSize: (bodyStyle.fontSize ?? 18.0) * 1.58,
            height: 1.0,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
            color: accentColor,
          ),
        ),
        TextSpan(text: rest, style: bodyStyle),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bookItem = _effectiveBook();
    final bookStyle = LibraryBookStyles.forBook(bookItem);

    final Color folioBg = isDark
        ? theme.colorScheme.surface
        : _parchmentLightBg;
    final Color starColor = isDark ? _goldStarDark : _goldStarLight;
    final Color washBase = bookStyle.isLightBinding && !isDark
        ? bookStyle.accentGold
        : bookStyle.bindingColor;
    final Color accentColor = isDark
        ? const Color(0xFFE8C87A)
        : (bookStyle.isLightBinding
              ? bookStyle.accentGold
              : bookStyle.bindingColor);
    final Color hairlineBorder = isDark
        ? const Color(0xFFE8C87A).withValues(alpha: 0.18)
        : const Color(0xFF82622A).withValues(alpha: 0.20);
    final Color railChipBg = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFF3C2A14).withValues(alpha: 0.06);

    final String quoteText = widget.passage.keyExcerpt.isNotEmpty
        ? widget.passage.keyExcerpt
        : widget.passage.fullText;
    final String displayAuthor = ThematicBookmarkHelper.formatDisplayAuthor(
      widget.passage.author,
    );
    final bool hasSaintTap =
        widget.passage.authorSaintId != null &&
        widget.passage.authorSaintId!.isNotEmpty &&
        widget.onShowSaintDetails != null;

    final double effectiveFontSize = widget.fontSize.clamp(14.0, 26.0);
    final TextStyle quoteBodyStyle =
        (theme.textTheme.bodyLarge ?? const TextStyle()).copyWith(
          fontSize: effectiveFontSize,
          height: 1.58,
          fontWeight: FontWeight.w400,
          color: theme.colorScheme.onSurface,
        );

    final themeChips = _themeChips();

    return Container(
      color: folioBg,
      child: Stack(
        children: [
          // Subtle top wash tinted with the work's leather binding color
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 185,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      washBase.withValues(alpha: isDark ? 0.28 : 0.14),
                      washBase.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Main Folio Column
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Thin gilded rule separating top bar from the folio body
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  height: 1.5,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        const Color(0xFFD4AF5A).withValues(alpha: 0.72),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Center Folio Body + Right Vertical Action Rail + Scoped Progress Rail
              Expanded(
                child: Stack(
                  children: [
                    if (widget.progressFraction != null)
                      PositionedDirectional(
                        end: 3,
                        top: 12,
                        bottom: 12,
                        child: IgnorePointer(
                          child: Container(
                            width: 2.5,
                            decoration: BoxDecoration(
                              color: hairlineBorder,
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: FractionallySizedBox(
                                heightFactor: widget.progressFraction!.clamp(
                                  0.04,
                                  1.0,
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: accentColor,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Left Editorial Reading Column
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return SingleChildScrollView(
                                  physics: const BouncingScrollPhysics(),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: constraints.maxHeight,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (widget
                                            .passage
                                            .sectionTitle
                                            .isNotEmpty) ...[
                                          Row(
                                            children: [
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                  color: accentColor,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 7),
                                              Expanded(
                                                child: Text(
                                                  widget.passage.sectionTitle
                                                      .toUpperCase(),
                                                  style: theme
                                                      .textTheme
                                                      .labelSmall
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        letterSpacing: 1.2,
                                                        color: accentColor,
                                                      ),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 14),
                                        ],
                                        GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onDoubleTap:
                                              widget.passage.isScripturePassage
                                              ? null
                                              : _handleDoubleTap,
                                          child: Text.rich(
                                            _buildIlluminatedQuoteSpan(
                                              quoteText,
                                              quoteBodyStyle,
                                              accentColor,
                                            ),
                                          ),
                                        ),
                                        if (widget
                                            .passage
                                            .oneSentenceSummary
                                            .isNotEmpty) ...[
                                          const SizedBox(height: 18),
                                          Semantics(
                                            button: true,
                                            expanded: _showReflection,
                                            child: InkWell(
                                              key: const Key(
                                                'folio_reflection_toggle',
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              onTap: () {
                                                setState(() {
                                                  _showReflection =
                                                      !_showReflection;
                                                });
                                              },
                                              child: Container(
                                                padding: const EdgeInsets.only(
                                                  top: 10,
                                                  bottom: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  border: Border(
                                                    top: BorderSide(
                                                      color: hairlineBorder,
                                                    ),
                                                  ),
                                                ),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .auto_awesome_rounded,
                                                          size: 13,
                                                          color: accentColor,
                                                        ),
                                                        const SizedBox(
                                                          width: 5,
                                                        ),
                                                        Expanded(
                                                          child: Text(
                                                            'REFLECTION',
                                                            style: theme
                                                                .textTheme
                                                                .labelSmall
                                                                ?.copyWith(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                  letterSpacing:
                                                                      1.1,
                                                                  color:
                                                                      accentColor,
                                                                ),
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                        ),
                                                        Icon(
                                                          _showReflection
                                                              ? Icons
                                                                    .keyboard_arrow_up_rounded
                                                              : Icons
                                                                    .keyboard_arrow_down_rounded,
                                                          size: 16,
                                                          color: theme
                                                              .colorScheme
                                                              .onSurfaceVariant,
                                                        ),
                                                      ],
                                                    ),
                                                    if (_showReflection) ...[
                                                      const SizedBox(height: 6),
                                                      Text(
                                                        widget
                                                            .passage
                                                            .oneSentenceSummary,
                                                        style: theme
                                                            .textTheme
                                                            .bodySmall
                                                            ?.copyWith(
                                                              fontStyle:
                                                                  FontStyle
                                                                      .italic,
                                                              height: 1.45,
                                                              color: theme
                                                                  .colorScheme
                                                                  .onSurfaceVariant,
                                                            ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Compact Scrollable Right TikTok-Style Vertical Action Rail
                          SizedBox(
                            width: 56,
                            child: LayoutBuilder(
                              builder: (railCtx, railConstraints) {
                                return SingleChildScrollView(
                                  physics: const BouncingScrollPhysics(),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: railConstraints.maxHeight,
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        if (!widget
                                            .passage
                                            .isScripturePassage) ...[
                                          _RailBookCoverAction(
                                            key: const Key(
                                              'folio_rail_book_cover',
                                            ),
                                            bookItem: bookItem,
                                            isOnDesk: widget.isOnDesk,
                                            labelColor: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                            onTap:
                                                widget.onOpenBookSheet ??
                                                widget.onOpenReaderContext,
                                          ),
                                          const SizedBox(height: 12),
                                          Semantics(
                                            button: true,
                                            toggled: widget.isBookmarked,
                                            child: _RailIconAction(
                                              key: const Key(
                                                'folio_rail_star_button',
                                              ),
                                              icon: widget.isBookmarked
                                                  ? Icons.star_rounded
                                                  : Icons.star_border_rounded,
                                              label: widget.isBookmarked
                                                  ? 'Saved'
                                                  : 'Star',
                                              tooltip: widget.isBookmarked
                                                  ? 'Remove from favorites'
                                                  : 'Save to favorites',
                                              iconColor: widget.isBookmarked
                                                  ? starColor
                                                  : theme.colorScheme.onSurface,
                                              bgColor: widget.isBookmarked
                                                  ? starColor.withValues(
                                                      alpha: 0.14,
                                                    )
                                                  : railChipBg,
                                              borderColor: widget.isBookmarked
                                                  ? starColor.withValues(
                                                      alpha: 0.55,
                                                    )
                                                  : hairlineBorder,
                                              labelColor: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                              onTap: widget.onToggleBookmark,
                                            ),
                                          ),
                                        ] else ...[
                                          _RailIconAction(
                                            key: const Key(
                                              'folio_rail_bible_button',
                                            ),
                                            icon: Icons.menu_book_rounded,
                                            label: 'Bible',
                                            tooltip: 'Open in Bible',
                                            iconColor: accentColor,
                                            bgColor: accentColor.withValues(
                                              alpha: 0.12,
                                            ),
                                            borderColor: accentColor.withValues(
                                              alpha: 0.4,
                                            ),
                                            labelColor: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                            onTap: widget.onOpenReaderContext,
                                          ),
                                        ],
                                        if (widget.onOpenNotes != null) ...[
                                          const SizedBox(height: 10),
                                          _RailIconAction(
                                            key: const Key(
                                              'folio_rail_note_button',
                                            ),
                                            icon: Icons.edit_note_rounded,
                                            label: widget.noteCount > 0
                                                ? '${widget.noteCount} ${widget.noteCount == 1 ? 'Note' : 'Notes'}'
                                                : 'Note',
                                            tooltip: 'Passage notes',
                                            iconColor: widget.noteCount > 0
                                                ? accentColor
                                                : theme.colorScheme.onSurface,
                                            bgColor: widget.noteCount > 0
                                                ? accentColor.withValues(
                                                    alpha: 0.14,
                                                  )
                                                : railChipBg,
                                            borderColor: widget.noteCount > 0
                                                ? accentColor.withValues(
                                                    alpha: 0.45,
                                                  )
                                                : hairlineBorder,
                                            labelColor: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                            onTap: widget.onOpenNotes!,
                                          ),
                                        ],
                                        if (widget.onShare != null) ...[
                                          const SizedBox(height: 10),
                                          _RailIconAction(
                                            key: const Key(
                                              'folio_rail_share_button',
                                            ),
                                            icon: Icons.ios_share_rounded,
                                            label: 'Copy',
                                            tooltip: 'Copy passage',
                                            iconColor:
                                                theme.colorScheme.onSurface,
                                            bgColor: railChipBg,
                                            borderColor: hairlineBorder,
                                            labelColor: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                            onTap: widget.onShare!,
                                          ),
                                        ],
                                        const SizedBox(height: 4),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom Attribution Dock + Responsive Read in Context + Tappable Theme Chips
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 16),
                decoration: BoxDecoration(
                  color: folioBg,
                  border: Border(top: BorderSide(color: hairlineBorder)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LayoutBuilder(
                      builder: (dockCtx, dockConstraints) {
                        final textScale = MediaQuery.textScalerOf(
                          dockCtx,
                        ).scale(1.0);
                        final stackDock =
                            dockConstraints.maxWidth < 360 || textScale >= 1.35;

                        final attributionColumn = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: widget.onOpenBookSheet,
                              child: Text(
                                widget.passage.bookTitle,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(height: 2),
                            InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: hasSaintTap
                                  ? () => widget.onShowSaintDetails!(
                                      widget.passage.authorSaintId!,
                                    )
                                  : null,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        displayAuthor,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: hasSaintTap
                                                  ? accentColor
                                                  : theme
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                              decoration: hasSaintTap
                                                  ? TextDecoration.underline
                                                  : TextDecoration.none,
                                              decorationColor: accentColor
                                                  .withValues(alpha: 0.45),
                                            ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (hasSaintTap) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.auto_awesome,
                                        size: 12,
                                        color: accentColor,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );

                        final readButton = FilledButton.icon(
                          key: const Key('folio_read_context_button'),
                          style: FilledButton.styleFrom(
                            backgroundColor: bookStyle.bindingColor,
                            foregroundColor: bookStyle.inkColor,
                            side: BorderSide(
                              color: bookStyle.accentGold.withValues(
                                alpha: 0.55,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                          ),
                          onPressed: widget.onOpenReaderContext,
                          icon: Icon(
                            widget.passage.isScripturePassage
                                ? Icons.menu_book_rounded
                                : Icons.auto_stories_rounded,
                            size: 16,
                          ),
                          label: Text(
                            widget.passage.isScripturePassage
                                ? 'Read in Bible'
                                : 'Read in Context',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );

                        if (stackDock) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              attributionColumn,
                              const SizedBox(height: 8),
                              readButton,
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Expanded(child: attributionColumn),
                            const SizedBox(width: 10),
                            readButton,
                          ],
                        );
                      },
                    ),
                    if (themeChips.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (var i = 0; i < themeChips.length; i++) ...[
                              if (i > 0) const SizedBox(width: 6),
                              _ThemePivotChip(
                                label: '#${_shortThemeLabel(themeChips[i])}',
                                isPrimary: i == 0,
                                accentColor: accentColor,
                                chipBg: railChipBg,
                                borderColor: hairlineBorder,
                                mutedTextColor:
                                    theme.colorScheme.onSurfaceVariant,
                                onTap: widget.onSelectTheme != null
                                    ? () => widget.onSelectTheme!(themeChips[i])
                                    : null,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          // Double-tap gold star burst overlay
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _burstController,
                builder: (context, _) {
                  if (_burstController.isDismissed) {
                    return const SizedBox.shrink();
                  }
                  return Center(
                    child: Opacity(
                      opacity: _burstOpacity.value,
                      child: Transform.scale(
                        scale: _burstScale.value,
                        child: Icon(
                          Icons.star_rounded,
                          size: 84,
                          color: starColor,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RailBookCoverAction extends StatelessWidget {
  final LibraryBookItem bookItem;
  final bool isOnDesk;
  final Color labelColor;
  final VoidCallback onTap;

  const _RailBookCoverAction({
    super.key,
    required this.bookItem,
    required this.isOnDesk,
    required this.labelColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: isOnDesk
          ? '${bookItem.title} (On Your Desk)'
          : 'Inspect ${bookItem.title}',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  LibraryBookCover(
                    bookItem: bookItem,
                    width: 40,
                    height: 54,
                    showFooterLabel: false,
                  ),
                  if (isOnDesk)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8C87A),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF352414),
                            width: 1,
                          ),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 11,
                          color: Color(0xFF352414),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              MediaQuery.withClampedTextScaling(
                minScaleFactor: 0.9,
                maxScaleFactor: 1.2,
                child: Text(
                  isOnDesk ? 'On Desk' : 'Book',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: labelColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RailIconAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final Color iconColor;
  final Color bgColor;
  final Color borderColor;
  final Color labelColor;
  final VoidCallback onTap;

  const _RailIconAction({
    super.key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.iconColor,
    required this.bgColor,
    required this.borderColor,
    required this.labelColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: bgColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(height: 3),
              MediaQuery.withClampedTextScaling(
                minScaleFactor: 0.9,
                maxScaleFactor: 1.2,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: labelColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemePivotChip extends StatelessWidget {
  final String label;
  final bool isPrimary;
  final Color accentColor;
  final Color chipBg;
  final Color borderColor;
  final Color mutedTextColor;
  final VoidCallback? onTap;

  const _ThemePivotChip({
    required this.label,
    required this.isPrimary,
    required this.accentColor,
    required this.chipBg,
    required this.borderColor,
    required this.mutedTextColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: isPrimary ? accentColor.withValues(alpha: 0.14) : chipBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isPrimary
                ? accentColor.withValues(alpha: 0.42)
                : borderColor,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontSize: 11,
            fontWeight: isPrimary ? FontWeight.w700 : FontWeight.w500,
            color: isPrimary ? accentColor : mutedTextColor,
          ),
        ),
      ),
    );
  }
}
