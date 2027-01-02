import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_citation_parser.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/reader/reader_models.dart';
import 'package:twelve_stars/logic/reader/reader_node_id.dart';
import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:twelve_stars/widgets/reader/library_ribbons_widget.dart';
import 'package:twelve_stars/widgets/reader/reader_annotation_chip.dart';

class LibrarySectionView extends StatelessWidget {
  final BookSection section;
  final int sectionIndex;
  final double fontSize;
  final String verseSystem;
  final String? volumeKey;
  final String? defaultVolumeKey;
  final bool isSeries;
  final List<LibraryRibbon>? ribbons;
  final ValueChanged<int> onShowCrossRefModal;
  final ValueChanged<BibleCitation> onShowScriptureModal;
  final Map<int, GlobalKey>? questionKeys;
  final Map<int, GlobalKey>? itemKeys;
  final int? selectedStartIndex;
  final int? selectedEndIndex;
  final ValueChanged<int>? onItemLongPress;
  final ValueChanged<int>? onItemTap;
  final Map<String, List<UserComment>>? commentsMap;
  final Set<String>? bookmarkedNodeIds;
  final Map<String, List<ReaderBookmark>>? bookmarksMap;
  final void Function(
    String nodeId,
    String citation,
    String textPreview,
    List<UserComment> comments,
  )?
  onTapComments;
  final void Function(
    String nodeId,
    String citation,
    List<ReaderBookmark> bookmarks,
  )?
  onTapFavorite;

  const LibrarySectionView({
    super.key,
    required this.section,
    this.sectionIndex = 0,
    required this.fontSize,
    required this.verseSystem,
    this.volumeKey,
    this.defaultVolumeKey,
    this.isSeries = false,
    this.ribbons,
    required this.onShowCrossRefModal,
    required this.onShowScriptureModal,
    this.questionKeys,
    this.itemKeys,
    this.selectedStartIndex,
    this.selectedEndIndex,
    this.onItemLongPress,
    this.onItemTap,
    this.commentsMap,
    this.bookmarkedNodeIds,
    this.bookmarksMap,
    this.onTapComments,
    this.onTapFavorite,
  });

  bool _isRowSelected(int displayIndex) {
    if (selectedStartIndex != null && selectedEndIndex != null) {
      final start = selectedStartIndex! < selectedEndIndex!
          ? selectedStartIndex!
          : selectedEndIndex!;
      final end = selectedStartIndex! > selectedEndIndex!
          ? selectedStartIndex!
          : selectedEndIndex!;
      return displayIndex >= start && displayIndex <= end;
    }
    return false;
  }

  String _getRowCitation(LibraryDisplayRow row) {
    final item = row.sourceItem;
    if (row.kind == LibraryDisplayRowKind.qa &&
        item.questionNumber != null &&
        item.questionNumber! > 0) {
      return '${section.title}, Q. ${item.questionNumber}';
    }
    if (row.passageNumber != null) {
      return '${section.title}, §${row.passageNumber}';
    }
    return section.title;
  }

  String _getRowTextPreview(LibraryDisplayRow row) {
    final item = row.sourceItem;
    if (row.kind == LibraryDisplayRowKind.qa) {
      final q = item.question ?? '';
      final a = item.answer ?? '';
      return 'Q. $q\nA. $a';
    }
    return row.text;
  }

  int? _resolveDisplayIndexForNodeId(
    SegmentedBookSection segmented,
    String nodeId,
  ) {
    final parsedSecId = ReaderNodeId.parseLibrarySectionId(nodeId);
    if (parsedSecId != null &&
        parsedSecId.isNotEmpty &&
        section.id.isNotEmpty &&
        parsedSecId != section.id) {
      return null;
    }
    final parsed = ReaderNodeId.parseLibraryFull(nodeId);
    final effectiveNodeVolKey =
        (parsed.volumeKey != null && parsed.volumeKey!.isNotEmpty)
        ? parsed.volumeKey
        : (isSeries ? defaultVolumeKey : null);
    if (volumeKey != null &&
        volumeKey!.isNotEmpty &&
        effectiveNodeVolKey != null &&
        effectiveNodeVolKey.isNotEmpty &&
        effectiveNodeVolKey != volumeKey) {
      return null;
    }
    return segmented.displayIndexFor(
      itemIndex: parsed.itemIndex,
      subIndex: parsed.subIndex,
      questionNumber: parsed.questionNumber,
    );
  }

  Map<int, List<UserComment>> _indexCommentsByDisplayIndex(
    SegmentedBookSection segmented,
  ) {
    final map = commentsMap;
    if (map == null || map.isEmpty) return const {};
    final resolved = <int, List<UserComment>>{};
    final seenIds = <int, Set<int>>{};
    for (final entry in map.entries) {
      final displayIdx = _resolveDisplayIndexForNodeId(segmented, entry.key);
      if (displayIdx == null) continue;
      final bucket = resolved.putIfAbsent(displayIdx, () => []);
      final seen = seenIds.putIfAbsent(displayIdx, () => {});
      for (final comment in entry.value) {
        if (seen.add(comment.id)) {
          bucket.add(comment);
        }
      }
    }
    return resolved;
  }

  Map<int, List<ReaderBookmark>> _indexBookmarksByDisplayIndex(
    SegmentedBookSection segmented,
  ) {
    final map = bookmarksMap;
    if (map == null || map.isEmpty) return const {};
    final resolved = <int, List<ReaderBookmark>>{};
    final seenIds = <int, Set<String>>{};
    for (final entry in map.entries) {
      final displayIdx = _resolveDisplayIndexForNodeId(segmented, entry.key);
      if (displayIdx == null) continue;
      final bucket = resolved.putIfAbsent(displayIdx, () => []);
      final seen = seenIds.putIfAbsent(displayIdx, () => {});
      for (final bookmark in entry.value) {
        if (seen.add(bookmark.id)) {
          bucket.add(bookmark);
        }
      }
    }
    return resolved;
  }

  Set<int> _indexBookmarkedDisplayIndices(SegmentedBookSection segmented) {
    final ids = bookmarkedNodeIds;
    if (ids == null || ids.isEmpty) return const {};
    final resolved = <int>{};
    for (final nodeId in ids) {
      final displayIdx = _resolveDisplayIndexForNodeId(segmented, nodeId);
      if (displayIdx != null) {
        resolved.add(displayIdx);
      }
    }
    return resolved;
  }

  double _measureNumberColumnWidth({
    required BuildContext context,
    required ThemeData theme,
    required int maxPassageNumber,
    required double numberFontSize,
    required TextScaler textScaler,
    required bool includePilcrow,
  }) {
    final digitCount = '${maxPassageNumber > 0 ? maxPassageNumber : 1}'.length;
    final sampleText = includePilcrow
        ? '¶ ${'8' * digitCount}'
        : '8' * digitCount;
    final baseStyle = theme.textTheme.bodyMedium?.copyWith(
      fontSize: numberFontSize,
      height: 1.5,
      fontWeight: FontWeight.bold,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final painter = TextPainter(
      text: TextSpan(text: sampleText, style: baseStyle),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: textScaler,
    )..layout();
    final measuredWidth = painter.width;
    painter.dispose();
    final baseMin = includePilcrow ? 34.0 : 28.0;
    final minWidth = textScaler.scale(baseMin).clamp(baseMin, 96.0);
    return (measuredWidth + 4.0).clamp(minWidth, double.infinity);
  }

  Widget _buildAnnotationChips({
    required BuildContext context,
    required String nodeId,
    required String citation,
    required String textPreview,
    required List<UserComment> comments,
    required List<ReaderBookmark> bookmarks,
    required bool isBookmarked,
  }) {
    final chips = <Widget>[
      if (isBookmarked)
        ReaderAnnotationChip.favorite(
          onTap: (onTapFavorite != null && bookmarks.isNotEmpty)
              ? () => onTapFavorite!(nodeId, citation, bookmarks)
              : null,
        ),
      if (comments.isNotEmpty)
        ReaderAnnotationChip.comments(
          count: comments.length,
          onTap: () =>
              onTapComments?.call(nodeId, citation, textPreview, comments),
        ),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();

    final isWide = isWideScreen(context);
    if (isWide) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            chips[i],
          ],
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (int i = 0; i < chips.length; i++) ...[
          if (i > 0) const SizedBox(height: 4),
          chips[i],
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final segmented = LibraryPassageSegmenter.segmentSection(section);
    final commentsByDisplayIndex = _indexCommentsByDisplayIndex(segmented);
    final bookmarksByDisplayIndex = _indexBookmarksByDisplayIndex(segmented);
    final bookmarkedDisplayIndices = _indexBookmarkedDisplayIndices(segmented);
    final numberFontSize = (fontSize * 0.85).clamp(10.0, 20.0);
    final numberColumnWidth = segmented.passageCount > 0
        ? _measureNumberColumnWidth(
            context: context,
            theme: theme,
            maxPassageNumber: segmented.passageCount,
            numberFontSize: numberFontSize,
            textScaler: textScaler,
            includePilcrow: segmented.showParagraphMarkers,
          )
        : 28.0;
    final numberTopOffset = (textScaler.scale(fontSize) * 0.12).clamp(1.5, 6.0);

    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(16.0, 44.0, 16.0, 100.0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Section Title (matching BibleChapterView CinzelDecorative typography)
                Text(
                  section.title,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontFamily: 'CinzelDecorative',
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                if (section.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    section.subtitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.secondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (segmented.passageCount > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${segmented.passageCount} ${segmented.passageCount == 1 ? 'passage' : 'passages'}'
                    '${segmented.estimatedMinutes > 0 ? ' · ${segmented.estimatedMinutes} min read' : ''}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),

                // Segmented Content Rows
                for (int i = 0; i < segmented.rows.length; i++) ...[
                  _buildDisplayRow(
                    context,
                    theme,
                    segmented,
                    segmented.rows[i],
                    comments: commentsByDisplayIndex[i] ?? const [],
                    bookmarks: bookmarksByDisplayIndex[i] ?? const [],
                    isBookmarked:
                        (bookmarksByDisplayIndex[i]?.isNotEmpty ?? false) ||
                        bookmarkedDisplayIndices.contains(i),
                    numberFontSize: numberFontSize,
                    numberColumnWidth: numberColumnWidth,
                    numberTopOffset: numberTopOffset,
                  ),
                ],
                const SizedBox(height: 40),
              ],
            ),
          ),
          LibraryPageRibbonsWidget(
            ribbons: ribbons,
            sectionIndex: sectionIndex,
            sectionId: section.id,
            volumeKey: volumeKey,
            defaultVolumeKey: defaultVolumeKey,
            isSeries: isSeries,
            top: -44.0,
            bottom: -16.0,
            start: -12.0,
          ),
        ],
      ),
    );
  }

  Widget _buildDisplayRow(
    BuildContext context,
    ThemeData theme,
    SegmentedBookSection segmented,
    LibraryDisplayRow row, {
    required List<UserComment> comments,
    required List<ReaderBookmark> bookmarks,
    required bool isBookmarked,
    required double numberFontSize,
    required double numberColumnWidth,
    required double numberTopOffset,
  }) {
    final displayIndex = row.displayIndex;
    final item = row.sourceItem;
    final isSelected = _isRowSelected(displayIndex);
    final nodeId = ReaderNodeId.libraryItem(
      sectionId: section.id,
      itemIndex: row.sourceItemIndex,
      subIndex: row.subIndex,
      volumeKey: volumeKey,
    );
    final hasAnnotations = isBookmarked || comments.isNotEmpty;
    final citation = _getRowCitation(row);
    final textPreview = _getRowTextPreview(row);

    final Key? primaryKey =
        (itemKeys != null && itemKeys!.containsKey(displayIndex))
        ? itemKeys![displayIndex]
        : null;
    final bool isFirstForQuestionNumber =
        row.kind == LibraryDisplayRowKind.qa &&
        item.questionNumber != null &&
        segmented.firstDisplayIndexByQuestionNumber[item.questionNumber!] ==
            displayIndex;
    final Key? questionKey =
        (isFirstForQuestionNumber &&
            questionKeys != null &&
            questionKeys!.containsKey(item.questionNumber!))
        ? questionKeys![item.questionNumber!]
        : null;
    final Key? rowKey = primaryKey ?? questionKey;

    final previousRow = displayIndex > 0
        ? segmented.rows[displayIndex - 1]
        : null;
    final bool precededByPassage =
        previousRow != null &&
        previousRow.kind == LibraryDisplayRowKind.passage;

    Widget contentWidget;
    EdgeInsetsGeometry rowPadding = const EdgeInsets.symmetric(
      horizontal: 8.0,
      vertical: 8.0,
    );
    EdgeInsetsGeometry rowMargin = const EdgeInsets.symmetric(vertical: 4.0);
    double borderRadius = 12.0;

    if (row.kind == LibraryDisplayRowKind.heading) {
      rowMargin = EdgeInsets.only(
        top: precededByPassage ? 16.0 : 4.0,
        bottom: 4.0,
      );
      contentWidget = Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                row.text,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                  height: 1.4,
                ),
              ),
            ),
            if (hasAnnotations) ...[
              const SizedBox(width: 8),
              _buildAnnotationChips(
                context: context,
                nodeId: nodeId,
                citation: citation,
                textPreview: textPreview,
                comments: comments,
                bookmarks: bookmarks,
                isBookmarked: isBookmarked,
              ),
            ],
          ],
        ),
      );
    } else if (row.kind == LibraryDisplayRowKind.qa) {
      final qPrefix = (item.questionNumber != null && item.questionNumber! > 0)
          ? 'Q. ${item.questionNumber}. '
          : 'Q. ';

      contentWidget = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: fontSize,
                          height: 1.5,
                          color: theme.colorScheme.onSurface,
                        ),
                        children: [
                          TextSpan(
                            text: qPrefix,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          TextSpan(
                            text: item.question ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    if (item.crossRefQNum != null)
                      ActionChip(
                        avatar: Icon(
                          Icons.auto_stories_rounded,
                          size: 14,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                        label: Text('Ref: #${item.crossRefQNum}'),
                        labelStyle: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                        backgroundColor: theme.colorScheme.primaryContainer,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        visualDensity: VisualDensity.compact,
                        mouseCursor: SystemMouseCursors.click,
                        onPressed: () =>
                            onShowCrossRefModal(item.crossRefQNum!),
                      ),
                  ],
                ),
              ),
              if (hasAnnotations) ...[
                const SizedBox(width: 8),
                _buildAnnotationChips(
                  context: context,
                  nodeId: nodeId,
                  citation: citation,
                  textPreview: textPreview,
                  comments: comments,
                  bookmarks: bookmarks,
                  isBookmarked: isBookmarked,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: fontSize,
                height: 1.5,
                color: theme.colorScheme.onSurface,
              ),
              children: [
                TextSpan(
                  text: 'A. ',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.secondary,
                  ),
                ),
                TextSpan(text: item.answer ?? ''),
              ],
            ),
          ),
          if (item.explanation != null && item.explanation!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHigh.withValues(
                  alpha: 0.6,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border(
                  left: BorderSide(color: theme.colorScheme.primary, width: 4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.menu_book_rounded,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'EXPLANATION',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildExplanationContent(item.explanation!, theme, fontSize),
                ],
              ),
            ),
          ],
        ],
      );
    } else {
      // Option 1: Two-tier paragraph spacing + classic pilcrow (¶) on
      // mid-flow paragraph breaks in multi-row prose sections; crisp
      // BibleVerseRow rhythm without pilcrow clutter on pre-versified texts.
      final bool showPilcrow =
          segmented.showParagraphMarkers &&
          row.isParagraphStart &&
          precededByPassage;
      final bool isBoldNumeral =
          !segmented.showParagraphMarkers || row.isParagraphStart;
      final double topMargin = showPilcrow ? 16.0 : 2.0;
      rowMargin = EdgeInsets.only(top: topMargin, bottom: 2.0);
      rowPadding = const EdgeInsets.symmetric(horizontal: 8.0, vertical: 5.0);
      borderRadius = 8.0;

      final passageNumText = '${row.passageNumber ?? ''}';

      contentWidget = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: numberColumnWidth,
            child: Padding(
              padding: EdgeInsets.only(top: numberTopOffset),
              child: showPilcrow
                  ? Text.rich(
                      TextSpan(
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: numberFontSize,
                          height: 1.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        children: [
                          TextSpan(
                            text: '¶ ',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.65,
                              ),
                            ),
                          ),
                          TextSpan(
                            text: passageNumText,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      softWrap: false,
                    )
                  : Text(
                      passageNumText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: numberFontSize,
                        height: 1.5,
                        fontWeight: isBoldNumeral
                            ? FontWeight.bold
                            : FontWeight.w600,
                        color: isBoldNumeral
                            ? theme.colorScheme.primary
                            : theme.colorScheme.primary.withValues(alpha: 0.72),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      softWrap: false,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildInteractiveTextWithCitations(
              row.text,
              theme,
              fontSize: fontSize,
              height: 1.5,
            ),
          ),
          if (hasAnnotations) ...[
            const SizedBox(width: 8),
            _buildAnnotationChips(
              context: context,
              nodeId: nodeId,
              citation: citation,
              textPreview: textPreview,
              comments: comments,
              bookmarks: bookmarks,
              isBookmarked: isBookmarked,
            ),
          ],
        ],
      );
    }

    Widget itemWidget = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: onItemLongPress != null
          ? () => onItemLongPress!(displayIndex)
          : null,
      onTap: onItemTap != null ? () => onItemTap!(displayIndex) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primaryContainer.withValues(alpha: 0.4)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        padding: rowPadding,
        margin: rowMargin,
        child: contentWidget,
      ),
    );

    if (primaryKey != null &&
        questionKey != null &&
        !identical(primaryKey, questionKey) &&
        !itemKeys!.values.any((k) => identical(k, questionKey))) {
      itemWidget = KeyedSubtree(key: questionKey, child: itemWidget);
    }

    return KeyedSubtree(key: rowKey, child: itemWidget);
  }

  Widget _buildExplanationContent(
    String rawExplanation,
    ThemeData theme,
    double fontSize,
  ) {
    final paragraphs = rawExplanation
        .split('\n\n')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < paragraphs.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _buildInteractiveTextWithCitations(
            paragraphs[i],
            theme,
            fontSize: fontSize,
            height: 1.55,
          ),
        ],
      ],
    );
  }

  static final RegExp _scholasticLeadInRegex = RegExp(
    r'^(Objection\s+\d+:|Reply\s+to\s+Objections?(?:\s+[^:]{1,32})?:|On\s+the\s+contrary,?|I\s+answer(?:\s+that|,?\s+(?:then|therefore)(?:,?\s+that)?|\s+with\s+[A-Z][a-zA-Z]+(?:\s+that)?),?)\s*',
  );

  Widget _buildInteractiveTextWithCitations(
    String text,
    ThemeData theme, {
    required double fontSize,
    required double height,
    Color? color,
  }) {
    InlineSpan? leadInSpan;
    var bodyText = text;
    final leadMatch = _scholasticLeadInRegex.firstMatch(text);
    if (leadMatch != null) {
      final label = leadMatch.group(1)!;
      final isResponse =
          label.startsWith('I answer') || label.startsWith('On the contrary');
      leadInSpan = TextSpan(
        text: leadMatch.group(0)!,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: isResponse
              ? theme.colorScheme.primary
              : theme.colorScheme.secondary,
        ),
      );
      bodyText = text.substring(leadMatch.end);
    }

    final segments = BibleCitationParser.parse(
      bodyText,
      verseSystem: verseSystem,
    );

    return Text.rich(
      TextSpan(
        style: theme.textTheme.bodyLarge?.copyWith(
          fontSize: fontSize,
          height: height,
          color: color ?? theme.colorScheme.onSurface,
        ),
        children: [
          ?leadInSpan,
          for (final seg in segments)
            if (seg.isCitation)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                  child: InkWell(
                    mouseCursor: SystemMouseCursors.click,
                    onTap: () => onShowScriptureModal(seg.citation!),
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer.withValues(
                          alpha: 0.7,
                        ),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.3,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_stories_rounded,
                            size: 13,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            seg.citation?.displayLabel ?? '',
                            style: TextStyle(
                              fontSize: fontSize * 0.85,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else
              TextSpan(text: seg.text ?? ''),
        ],
      ),
    );
  }
}
