import 'dart:async';
import 'dart:math' as math;
import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_numbering_mapper.dart';
import 'package:twelve_stars/logic/lectionary_reverse_index.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/liturgical_calendar.dart';
import 'package:twelve_stars/logic/reader/annotations_repository.dart';
import 'package:twelve_stars/logic/reverse_citation_service.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';

EdgeInsets _modalSheetPadding(BuildContext context) {
  final mediaQuery = MediaQuery.of(context);
  final extraBottomPadding = math.max(
    0.0,
    mediaQuery.viewPadding.bottom - mediaQuery.padding.bottom,
  );
  return EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 20.0 + extraBottomPadding);
}

class _ModalSheetHeader extends StatelessWidget {
  const _ModalSheetHeader({
    required this.icon,
    required this.title,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontStyle: FontStyle.italic,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const Divider(height: 24),
      ],
    );
  }
}

Future<void> showReverseCitationsModal({
  required BuildContext context,
  required String title,
  required List<ReverseCitation> citations,
}) async {
  final theme = Theme.of(context);

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(ctx).pop(),
        child: GestureDetector(
          onTap: () {},
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              minChildSize: 0.4,
              builder: (sheetCtx, scrollController) {
                return SafeArea(
                  top: false,
                  child: Padding(
                    padding: _modalSheetPadding(sheetCtx),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ModalSheetHeader(
                          icon: Icons.auto_stories_rounded,
                          title: 'Library References to $title',
                        ),
                        Expanded(
                          child: ListView.builder(
                            controller: scrollController,
                            itemCount: citations.length,
                            itemBuilder: (lCtx, index) {
                              final item = citations[index];
                              final qText = item.questionNumber != null
                                  ? 'Q. ${item.questionNumber}. '
                                  : '';
                              final paraLabel =
                                  item.paragraphLabel?.trim() ?? '';
                              final secTitle = item.sectionTitle.trim();
                              final combinedSubtitle = [
                                if (qText.isNotEmpty || secTitle.isNotEmpty)
                                  '$qText$secTitle',
                              ].join();
                              final sectionHeaderLine = paraLabel.isNotEmpty
                                  ? (combinedSubtitle.isNotEmpty
                                        ? '$paraLabel · $combinedSubtitle'
                                        : paraLabel)
                                  : combinedSubtitle;
                              final webHost = item.isWeb
                                  ? (Uri.tryParse(item.webUrl!)?.host ?? '')
                                        .replaceFirst('www.', '')
                                  : '';

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: theme.colorScheme.outlineVariant
                                        .withValues(alpha: 0.5),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        if (item.isWeb) ...[
                                          Icon(
                                            Icons.language_rounded,
                                            size: 14,
                                            color: theme.colorScheme.primary,
                                          ),
                                          const SizedBox(width: 5),
                                        ],
                                        Expanded(
                                          child: Text(
                                            item.sourceBookTitle,
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color:
                                                      theme.colorScheme.primary,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 145,
                                          ),
                                          child: Chip(
                                            label: Text(
                                              item.citation.displayLabel,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 10,
                                              ),
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                            padding: EdgeInsets.zero,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (item.sourceAuthor.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        item.isWeb && webHost.isNotEmpty
                                            ? '${item.sourceAuthor} · $webHost'
                                            : 'By ${item.sourceAuthor}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                              fontStyle: FontStyle.italic,
                                            ),
                                      ),
                                    ],
                                    if (sectionHeaderLine.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        sectionHeaderLine,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                    ],
                                    if (item.snippet.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        item.snippet,
                                        maxLines: 6,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                              height: 1.4,
                                            ),
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton.icon(
                                        icon: const Icon(
                                          Icons.open_in_new_rounded,
                                          size: 16,
                                        ),
                                        label: Text(
                                          item.isWeb
                                              ? (webHost.isNotEmpty
                                                    ? 'Read on $webHost'
                                                    : 'Open Official Source')
                                              : 'Read in Library',
                                        ),
                                        onPressed: () {
                                          final router = GoRouter.maybeOf(
                                            context,
                                          );
                                          Navigator.pop(ctx);

                                          if (item.isWeb &&
                                              item.webUrl != null) {
                                            final pageTitle =
                                                (item.paragraphLabel != null &&
                                                    item
                                                        .paragraphLabel!
                                                        .isNotEmpty)
                                                ? '${item.sourceBookTitle} (${item.paragraphLabel})'
                                                : item.sourceBookTitle;
                                            if (router != null) {
                                              router.push(
                                                AppRoutes.libraryWebPath(
                                                  item.webUrl!,
                                                  title: pageTitle,
                                                  paragraph:
                                                      item.scrollToParagraph,
                                                ),
                                              );
                                            } else {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      WebsiteViewerScreen(
                                                        title: pageTitle,
                                                        url: item.webUrl!,
                                                        scrollToParagraph: item
                                                            .scrollToParagraph,
                                                      ),
                                                ),
                                              );
                                            }
                                            return;
                                          }

                                          final target =
                                              LibraryCatalog.resolveTarget(
                                                bookId: item.sourceBookId,
                                                assetPath: item.sourceAssetPath,
                                                fallbackToFirstBook: true,
                                                fallbackToFirstVolume: true,
                                              )!;
                                          final sessionId = DateTime.now()
                                              .millisecondsSinceEpoch
                                              .toString();

                                          if (router != null) {
                                            router.push(
                                              AppRoutes.libraryBookPath(
                                                target.book.id,
                                                volumeKey: target.volumeKey,
                                                sectionId: item.sectionId,
                                                questionNumber:
                                                    item.questionNumber,
                                                itemIndex: item.itemIndex,
                                              ),
                                              extra: LibraryReaderRouteExtra(
                                                bookItem: target.book,
                                                initialAssetPath:
                                                    target.assetPath ??
                                                    item.sourceAssetPath,
                                                initialVolumeKey:
                                                    target.volumeKey,
                                                initialSectionId:
                                                    item.sectionId,
                                                initialQuestionNumber:
                                                    item.questionNumber,
                                                initialItemIndex:
                                                    item.itemIndex,
                                                initialHighlightText:
                                                    item.snippet.isNotEmpty
                                                    ? item.snippet
                                                    : null,
                                                navigationSessionId: sessionId,
                                              ),
                                            );
                                          } else {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    LibraryReaderScreen(
                                                      bookItem: target.book,
                                                      initialAssetPath:
                                                          target.assetPath ??
                                                          item.sourceAssetPath,
                                                      initialVolumeKey:
                                                          target.volumeKey,
                                                      initialSectionId:
                                                          item.sectionId,
                                                      initialQuestionNumber:
                                                          item.questionNumber,
                                                      initialItemIndex:
                                                          item.itemIndex,
                                                      initialHighlightText:
                                                          item
                                                              .snippet
                                                              .isNotEmpty
                                                          ? item.snippet
                                                          : null,
                                                      navigationSessionId:
                                                          sessionId,
                                                    ),
                                              ),
                                            );
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
    },
  );
}

Future<void> showLectionaryReadingsModal({
  required BuildContext context,
  required String title,
  required List<LectionaryOccurrence> occurrences,
  DateTime? referenceDate,
  ValueChanged<DateTime>? onOpenMissalDate,
}) async {
  final theme = Theme.of(context);
  final now = referenceDate ?? DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final resolved = LectionaryReverseIndex.resolveOccurrencesWithDates(
    occurrences,
    referenceDate: today,
  );

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(ctx).pop(),
        child: GestureDetector(
          onTap: () {},
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              minChildSize: 0.4,
              builder: (sheetCtx, scrollController) {
                return SafeArea(
                  top: false,
                  child: Padding(
                    padding: _modalSheetPadding(sheetCtx),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ModalSheetHeader(
                          icon: Icons.church_rounded,
                          title: 'Mass Readings from $title',
                          subtitle:
                              'Lectionary passages that begin at this verse',
                        ),
                        Expanded(
                          child: ListView.builder(
                            controller: scrollController,
                            itemCount: resolved.length,
                            itemBuilder: (lCtx, index) {
                              final item = resolved[index];
                              final occ = item.occurrence;
                              final litColor = occ.liturgicalColor.colorWidget;
                              final nextDate = item.nextDate;
                              final isToday =
                                  nextDate != null &&
                                  nextDate.year == today.year &&
                                  nextDate.month == today.month &&
                                  nextDate.day == today.day;

                              final roleForegroundColor =
                                  theme.brightness == Brightness.dark
                                  ? Color.lerp(litColor, Colors.white, 0.45)!
                                  : Color.lerp(litColor, Colors.black, 0.35)!;

                              return Container(
                                key: Key(
                                  'lectionary_card_${occ.readingKey}_${occ.role.name}',
                                ),
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: theme.colorScheme.outlineVariant
                                        .withValues(alpha: 0.5),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Stack(
                                  children: [
                                    Positioned(
                                      left: 0,
                                      top: 0,
                                      bottom: 0,
                                      width: 4,
                                      child: ColoredBox(color: litColor),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        12,
                                        12,
                                        12,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              _buildLectionaryPill(
                                                label: occ.role.label,
                                                backgroundColor: litColor
                                                    .withValues(alpha: 0.14),
                                                borderColor: litColor
                                                    .withValues(alpha: 0.45),
                                                foregroundColor:
                                                    roleForegroundColor,
                                              ),
                                              _buildLectionaryPill(
                                                label: occ.rank.label,
                                                backgroundColor: theme
                                                    .colorScheme
                                                    .surfaceContainerHighest
                                                    .withValues(alpha: 0.7),
                                                borderColor: theme
                                                    .colorScheme
                                                    .outlineVariant
                                                    .withValues(alpha: 0.5),
                                                foregroundColor: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                              if (occ.citation.isNotEmpty)
                                                _buildLectionaryPill(
                                                  label: occ.citation,
                                                  backgroundColor: theme
                                                      .colorScheme
                                                      .secondaryContainer
                                                      .withValues(alpha: 0.5),
                                                  borderColor: theme
                                                      .colorScheme
                                                      .secondary
                                                      .withValues(alpha: 0.3),
                                                  foregroundColor: theme
                                                      .colorScheme
                                                      .onSecondaryContainer,
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            occ.title,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                          ),
                                          if (nextDate != null) ...[
                                            const SizedBox(height: 6),
                                            SizedBox(
                                              width: double.infinity,
                                              child: Wrap(
                                                alignment:
                                                    WrapAlignment.spaceBetween,
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                spacing: 8,
                                                runSpacing: 4,
                                                children: [
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons
                                                            .calendar_today_rounded,
                                                        size: 13,
                                                        color: theme
                                                            .colorScheme
                                                            .onSurfaceVariant,
                                                      ),
                                                      const SizedBox(width: 6),
                                                      Flexible(
                                                        child: Text(
                                                          isToday
                                                              ? 'Read today (${_formatLectionaryDate(nextDate)})'
                                                              : 'Next read: ${_formatLectionaryDate(nextDate)}',
                                                          style: theme
                                                              .textTheme
                                                              .bodySmall
                                                              ?.copyWith(
                                                                color: isToday
                                                                    ? theme
                                                                          .colorScheme
                                                                          .primary
                                                                    : theme
                                                                          .colorScheme
                                                                          .onSurfaceVariant,
                                                                fontWeight:
                                                                    isToday
                                                                    ? FontWeight
                                                                          .w600
                                                                    : null,
                                                              ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  TextButton.icon(
                                                    key: Key(
                                                      'open_missal_${occ.readingKey}_${occ.role.name}',
                                                    ),
                                                    style: TextButton.styleFrom(
                                                      visualDensity:
                                                          VisualDensity.compact,
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 8,
                                                            vertical: 4,
                                                          ),
                                                    ),
                                                    icon: const Icon(
                                                      Icons.church_rounded,
                                                      size: 15,
                                                    ),
                                                    label: const Text(
                                                      'Open in Missal',
                                                    ),
                                                    onPressed: () {
                                                      final router =
                                                          GoRouter.maybeOf(
                                                            context,
                                                          );
                                                      Navigator.of(ctx).pop();
                                                      if (onOpenMissalDate !=
                                                          null) {
                                                        onOpenMissalDate(
                                                          nextDate,
                                                        );
                                                      } else if (router !=
                                                          null) {
                                                        router.go(
                                                          AppRoutes.missalPath(
                                                            date: nextDate,
                                                          ),
                                                        );
                                                      }
                                                    },
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
    },
  );
}

Widget _buildLectionaryPill({
  required String label,
  required Color backgroundColor,
  required Color borderColor,
  required Color foregroundColor,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: borderColor),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: foregroundColor,
      ),
    ),
  );
}

String _formatLectionaryDate(DateTime date) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final weekday = weekdays[date.weekday - 1];
  final month = months[date.month - 1];
  return '$weekday, $month ${date.day}, ${date.year}';
}

Future<void> showVerseCommentsModal({
  required BuildContext context,
  required String title,
  required String nodeId,
  required String textPreview,
  required List<UserComment> comments,
  required FutureOr<void> Function() onCommentsChanged,
  required VoidCallback onAddComment,
}) async {
  final theme = Theme.of(context);

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final mediaQuery = MediaQuery.of(sheetCtx);
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: mediaQuery.size.height * 0.85,
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: _modalSheetPadding(sheetCtx),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ModalSheetHeader(
                      icon: Icons.comment_rounded,
                      title: 'Comments for $title',
                      subtitle: textPreview,
                    ),
                    if (comments.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24.0),
                        child: Center(
                          child: Text(
                            'No comments yet.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: comments.length,
                          itemBuilder: (lCtx, index) {
                            final comment = comments[index];
                            final formattedDate =
                                '${comment.createdAt.year}-${comment.createdAt.month.toString().padLeft(2, '0')}-${comment.createdAt.day.toString().padLeft(2, '0')} ${comment.createdAt.hour.toString().padLeft(2, '0')}:${comment.createdAt.minute.toString().padLeft(2, '0')}';
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  8,
                                  12,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            comment.commentText,
                                            style: theme.textTheme.bodyLarge,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            formattedDate,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color:
                                                      theme.colorScheme.outline,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 20,
                                          ),
                                          tooltip: 'Edit comment',
                                          visualDensity: VisualDensity.compact,
                                          color: theme.colorScheme.primary,
                                          onPressed: () async {
                                            await showEditCommentDialog(
                                              context: context,
                                              citation: title,
                                              textPreview: textPreview,
                                              commentId: comment.id,
                                              initialText: comment.commentText,
                                              onCommentUpdated: (newText) async {
                                                if (sheetCtx.mounted) {
                                                  setSheetState(() {
                                                    final targetIndex = comments
                                                        .indexWhere(
                                                          (c) =>
                                                              c.id ==
                                                              comment.id,
                                                        );
                                                    if (targetIndex != -1) {
                                                      comments[targetIndex] =
                                                          comments[targetIndex]
                                                              .copyWith(
                                                                commentText:
                                                                    newText,
                                                              );
                                                    }
                                                  });
                                                }
                                                await onCommentsChanged();
                                              },
                                            );
                                          },
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 20,
                                          ),
                                          tooltip: 'Delete comment',
                                          visualDensity: VisualDensity.compact,
                                          color: theme.colorScheme.error,
                                          onPressed: () async {
                                            final confirmed =
                                                await showDeleteConfirmationDialog(
                                                  context: context,
                                                  title: 'Delete Comment',
                                                  content:
                                                      'Are you sure you want to delete this comment?',
                                                  confirmLabel: 'Delete',
                                                );
                                            if (!confirmed) return;
                                            await AnnotationsRepository.deleteComment(
                                              comment.id,
                                            );
                                            if (sheetCtx.mounted) {
                                              setSheetState(() {
                                                comments.removeWhere(
                                                  (c) => c.id == comment.id,
                                                );
                                              });
                                            }
                                            await onCommentsChanged();
                                          },
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.add_comment),
                        label: const Text('Add Another Comment'),
                        onPressed: () {
                          Navigator.pop(ctx);
                          onAddComment();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Future<void> showEditCommentDialog({
  required BuildContext context,
  required String citation,
  required String textPreview,
  required int commentId,
  required String initialText,
  FutureOr<void> Function(String updatedText)? onCommentUpdated,
}) async {
  final messenger = ScaffoldMessenger.of(context);

  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => _CommentEditorDialog(
      title: 'Edit Comment for $citation',
      textPreview: textPreview,
      initialText: initialText,
    ),
  );

  if (result != null && result.isNotEmpty) {
    await AnnotationsRepository.updateComment(commentId, result);

    if (messenger.mounted) {
      AppSnackBar.showWithMessenger(
        messenger: messenger,
        content: Text('Updated comment for $citation'),
      );
    }
    if (onCommentUpdated != null) {
      await onCommentUpdated(result);
    }
  }
}

Future<void> showAddCommentDialog({
  required BuildContext context,
  required String citation,
  required String textPreview,
  required String documentId,
  required int sectionIndex,
  required String nodeId,
  FutureOr<void> Function()? onCommentSaved,
}) async {
  final messenger = ScaffoldMessenger.of(context);

  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => _CommentEditorDialog(
      title: 'Add Comment for $citation',
      textPreview: textPreview,
    ),
  );

  if (result != null && result.isNotEmpty) {
    await AnnotationsRepository.addComment(
      documentId: documentId,
      sectionIndex: sectionIndex,
      nodeId: nodeId,
      commentText: result,
      textPreview: textPreview,
    );

    if (messenger.mounted) {
      AppSnackBar.showWithMessenger(
        messenger: messenger,
        content: Text('Saved comment for $citation'),
      );
    }
    if (onCommentSaved != null) {
      await onCommentSaved();
    }
  }
}

class _CommentEditorDialog extends StatefulWidget {
  const _CommentEditorDialog({
    required this.title,
    required this.textPreview,
    this.initialText,
  });

  final String title;
  final String textPreview;
  final String? initialText;

  @override
  State<_CommentEditorDialog> createState() => _CommentEditorDialogState();
}

class _CommentEditorDialogState extends State<_CommentEditorDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.textPreview.isNotEmpty) ...[
            Text(
              '"${widget.textPreview}"',
              style: TextStyle(
                fontStyle: FontStyle.italic,
                color: Theme.of(context).colorScheme.outline,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _controller,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Enter your comment...',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

Future<void> showVerseFavoritesModal({
  required BuildContext context,
  required String title,
  required List<FavoritePassage> favorites,
  required FutureOr<void> Function() onFavoritesChanged,
}) async {
  final theme = Theme.of(context);

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final mediaQuery = MediaQuery.of(sheetCtx);
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: mediaQuery.size.height * 0.85,
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: _modalSheetPadding(sheetCtx),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ModalSheetHeader(
                      icon: Icons.star_rounded,
                      title: favorites.length > 1
                          ? 'Favorite Passages for $title'
                          : 'Favorite Passage for $title',
                    ),
                    if (favorites.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24.0),
                        child: Center(
                          child: Text(
                            'No favorite passages found.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: favorites.length,
                          itemBuilder: (lCtx, index) {
                            final fav = favorites[index];
                            final numberingSystem = UserSettingsController
                                .instance
                                .value
                                .bibleNumberingSystem;
                            final citation =
                                BibleVerseResolver.formatVerseCitation(
                                  bookNumber: fav.bookNumber,
                                  bookName: fav.bookName,
                                  startChapter: fav.chapter,
                                  startVerse: fav.startVerse,
                                  endVerse: fav.endVerse,
                                  numberingSystem: numberingSystem,
                                );

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                title: Text(
                                  citation,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                subtitle: Text(
                                  fav.textPreview,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 20,
                                  ),
                                  color: theme.colorScheme.error,
                                  onPressed: () async {
                                    final confirmed =
                                        await showDeleteConfirmationDialog(
                                          context: context,
                                          title: 'Remove Favorite',
                                          content:
                                              'Are you sure you want to remove this favorite passage?',
                                          confirmLabel: 'Remove',
                                        );
                                    if (!confirmed) return;
                                    await AnnotationsRepository.deleteFavoritePassage(
                                      fav.id,
                                    );
                                    if (sheetCtx.mounted) {
                                      setSheetState(() {
                                        favorites.removeWhere(
                                          (f) => f.id == fav.id,
                                        );
                                      });
                                    }
                                    await onFavoritesChanged();
                                    if (favorites.isEmpty && ctx.mounted) {
                                      Navigator.pop(ctx);
                                    }
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Future<bool> showDeleteConfirmationDialog({
  required BuildContext context,
  required String title,
  required String content,
  String confirmLabel = 'Delete',
  String cancelLabel = 'Cancel',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
