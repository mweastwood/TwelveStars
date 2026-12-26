import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/search/search_models.dart';

/// Returns the canonical leading icon for a [SearchCorpus].
IconData iconForSearchCorpus(SearchCorpus corpus, {bool isFavorite = false}) {
  switch (corpus) {
    case SearchCorpus.bible:
      return Icons.menu_book_rounded;
    case SearchCorpus.library:
      return Icons.auto_stories_rounded;
    case SearchCorpus.prayer:
      return Icons.volunteer_activism_rounded;
    case SearchCorpus.saint:
      return Icons.person_outline_rounded;
    case SearchCorpus.notes:
      return isFavorite ? Icons.star_rounded : Icons.edit_note_rounded;
  }
}

/// Instant OneBox card for a resolved *Summa Theologiae* reference
/// (`ST I, q. 2, a. 3` or `ST I, q. 2`).
class SummaOneBoxCard extends StatelessWidget {
  final SummaOneBoxResult result;
  final VoidCallback onOpenInSumma;

  const SummaOneBoxCard({
    super.key,
    required this.result,
    required this.onOpenInSumma,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ref = result.reference;

    return Card(
      key: Key(
        'summa_onebox_${ref.volumeKey}_${ref.questionNumber}_${ref.articleNumber ?? 0}',
      ),
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: scheme.primaryContainer.withValues(alpha: 0.25),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onOpenInSumma,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.account_balance_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            ref.displayLabel,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        ref.partName,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                result.articleTitle ?? result.questionTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              if (result.articleTitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  '${result.questionTitle} · St. Thomas Aquinas',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (result.previewText.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  result.previewText,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurface,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  key: Key(
                    'onebox_open_summa_${ref.volumeKey}_${ref.questionNumber}_${ref.articleNumber ?? 0}',
                  ),
                  onPressed: onOpenInSumma,
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Open in Summa'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Instant OneBox card for a resolved Bible reference (including semicolon-separated
/// multi-passage queries) plus a collapsible/preview **"Cited in Library"** section.
class BibleOneBoxCard extends StatelessWidget {
  final BibleOneBoxResult result;
  final VoidCallback onOpenInBible;
  final ValueChanged<SearchResultItem> onOpenCitedLibrary;
  final bool showInlineCitations;

  const BibleOneBoxCard({
    super.key,
    required this.result,
    required this.onOpenInBible,
    required this.onOpenCitedLibrary,
    this.showInlineCitations = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: scheme.primaryContainer.withValues(alpha: 0.25),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.menu_book_rounded, size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    result.citation.displayLabel,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    result.translationCode.toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (result.verses.isEmpty)
              Text(
                'Open in Bible to read this passage.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              )
            else
              ...result.verses
                  .take(6)
                  .map(
                    (v) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: RichText(
                        text: TextSpan(
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurface,
                            height: 1.45,
                          ),
                          children: [
                            TextSpan(
                              text: '${v.verseNumber}  ',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                color: scheme.primary,
                              ),
                            ),
                            TextSpan(text: v.text),
                          ],
                        ),
                      ),
                    ),
                  ),
            if (result.verses.length > 6)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '+ ${result.verses.length - 6} more verses…',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: Key(
                  'onebox_open_bible_${result.citation.abbrev}_${result.citation.chapter}',
                ),
                onPressed: onOpenInBible,
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Read in Context'),
              ),
            ),
            if (showInlineCitations && result.citedInLibrary.isNotEmpty) ...[
              const Divider(height: 16),
              Row(
                children: [
                  Icon(
                    Icons.auto_stories_rounded,
                    size: 15,
                    color: scheme.secondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Cited in Library (${result.totalCitedInLibrary})',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...result.citedInLibrary
                  .take(3)
                  .map(
                    (cited) => InkWell(
                      onTap: () => onOpenCitedLibrary(cited),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 6,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cited.title,
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (cited.subtitle.isNotEmpty)
                              Text(
                                cited.subtitle,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            const SizedBox(height: 2),
                            _SnippetRichText(
                              spans: cited.snippetSpans,
                              maxLines: 2,
                            ),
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
  }
}

/// Instant OneBox jump chips/cards for matching Library Books, Saints, and Themes.
class EntityJumpSection extends StatelessWidget {
  final List<SearchEntityJump> jumps;
  final ValueChanged<SearchEntityJump> onTap;

  const EntityJumpSection({
    super.key,
    required this.jumps,
    required this.onTap,
  });

  IconData _iconForType(String type) {
    switch (type) {
      case 'book':
        return Icons.menu_book_outlined;
      case 'saint':
        return Icons.person_outline_rounded;
      case 'theme':
        return Icons.auto_awesome_outlined;
      default:
        return Icons.search_rounded;
    }
  }

  String _badgeForType(String type) {
    switch (type) {
      case 'book':
        return 'Book';
      case 'saint':
        return 'Saint';
      case 'theme':
        return 'Theme';
      default:
        return 'Jump';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (jumps.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Quick Jump',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: jumps.map((jump) {
              return ActionChip(
                key: Key('entity_jump_${jump.entityType}_${jump.id}'),
                avatar: Icon(
                  _iconForType(jump.entityType),
                  size: 16,
                  color: scheme.primary,
                ),
                label: Text(
                  '${jump.title} · ${_badgeForType(jump.entityType)}',
                  overflow: TextOverflow.ellipsis,
                ),
                onPressed: () => onTap(jump),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Unified result card for a Bible, Library, Prayer, Saint, or Personal Note hit.
class SearchResultCard extends StatelessWidget {
  final SearchResultItem item;
  final String activeBibleTranslation;
  final String activePrayerLanguage;
  final bool showEraBadge;
  final VoidCallback onTap;

  const SearchResultCard({
    super.key,
    required this.item,
    required this.activeBibleTranslation,
    required this.activePrayerLanguage,
    this.showEraBadge = false,
    required this.onTap,
  });

  bool get _shouldShowTranslationBadge {
    if (item.corpus == SearchCorpus.bible) {
      return item.translation.toLowerCase() !=
          activeBibleTranslation.toLowerCase();
    }
    if (item.corpus == SearchCorpus.prayer) {
      return item.translation.toLowerCase() !=
          activePrayerLanguage.toLowerCase();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      iconForSearchCorpus(
                        item.corpus,
                        isFavorite: item.isPersonalFavorite,
                      ),
                      size: 17,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.primary,
                          ),
                        ),
                        if (item.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 1),
                          Text(
                            item.subtitle,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    alignment: WrapAlignment.end,
                    children: [
                      if (_shouldShowTranslationBadge)
                        _MetaPill(
                          label: item.translation.toUpperCase(),
                          background: scheme.tertiaryContainer,
                          foreground: scheme.onTertiaryContainer,
                        ),
                      if (showEraBadge)
                        _MetaPill(
                          label: item.era.label,
                          background: scheme.secondaryContainer,
                          foreground: scheme.onSecondaryContainer,
                        )
                      else
                        _MetaPill(
                          label: item.corpus.label,
                          background: scheme.surfaceContainerHighest,
                          foreground: scheme.onSurfaceVariant,
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _SnippetRichText(spans: item.snippetSpans, maxLines: 4),
              if (item.matchHint != null && item.matchHint!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.6,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 14,
                        color: scheme.secondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.matchHint!,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;

  const _MetaPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
          fontSize: 10.5,
        ),
      ),
    );
  }
}

class _SnippetRichText extends StatelessWidget {
  final List<SearchSnippetSpan> spans;
  final int maxLines;

  const _SnippetRichText({required this.spans, this.maxLines = 4});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (spans.isEmpty) return const SizedBox.shrink();

    return RichText(
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: theme.textTheme.bodyMedium?.copyWith(
          color: scheme.onSurface,
          height: 1.42,
        ),
        children: spans.map((s) {
          if (!s.isMatch) {
            return TextSpan(text: s.text);
          }
          return TextSpan(
            text: s.text,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: scheme.onPrimaryContainer,
              backgroundColor: scheme.primaryContainer.withValues(alpha: 0.75),
            ),
          );
        }).toList(),
      ),
    );
  }
}
