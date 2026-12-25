import 'package:material_ui/material_ui.dart';

class ReaderSectionNavigationBar extends StatelessWidget {
  final int currentIndex;
  final int totalSections;
  final String? sectionTitle;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onTapCenter;

  const ReaderSectionNavigationBar({
    super.key,
    required this.currentIndex,
    required this.totalSections,
    this.sectionTitle,
    this.onPrevious,
    this.onNext,
    this.onTapCenter,
  });

  bool get _canGoPrevious => currentIndex > 0 && onPrevious != null;
  bool get _canGoNext => currentIndex < totalSections - 1 && onNext != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasTitle = sectionTitle != null && sectionTitle!.trim().isNotEmpty;
    final sectionCounterText = 'Section ${currentIndex + 1} of $totalSections';

    final Widget labelContent = hasTitle
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      sectionCounterText,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onTapCenter != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_up_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              Text(
                sectionTitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  sectionCounterText,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (onTapCenter != null) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_up_rounded,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ],
          );

    final semanticsLabel = hasTitle
        ? 'Open Table of Contents, $sectionCounterText, ${sectionTitle!.trim()}'
        : 'Open Table of Contents, $sectionCounterText';

    final Widget centerWidget = onTapCenter != null
        ? Center(
            child: Semantics(
              button: true,
              label: semanticsLabel,
              excludeSemantics: true,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: const Key('section_nav_toc_button'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: onTapCenter,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 8.0,
                    ),
                    child: labelContent,
                  ),
                ),
              ),
            ),
          )
        : labelContent;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            key: const Key('prev_section_button'),
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Previous Section',
            onPressed: _canGoPrevious ? onPrevious : null,
          ),
          Expanded(child: centerWidget),
          IconButton(
            key: const Key('next_section_button'),
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Next Section',
            onPressed: _canGoNext ? onNext : null,
          ),
        ],
      ),
    );
  }
}
