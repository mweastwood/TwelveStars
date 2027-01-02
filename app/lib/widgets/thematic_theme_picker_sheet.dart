import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/thematic_database.dart';

/// Maps a [ThematicCategoryGroup.id] to a crisp liturgical Material icon,
/// replacing raw emoji icons across the passage picker and thematic UI.
IconData thematicPillarIcon(String groupId) {
  switch (groupId) {
    case 'sacraments':
      return Icons.local_fire_department_rounded;
    case 'theology':
      return Icons.account_balance_rounded;
    case 'prayer':
      return Icons.self_improvement_rounded;
    case 'combat':
      return Icons.shield_outlined;
    case 'virtues':
      return Icons.spa_outlined;
    case 'ecclesiology':
      return Icons.church_outlined;
    case 'devotion_eschatology':
      return Icons.auto_awesome_rounded;
    default:
      return Icons.menu_book_rounded;
  }
}

/// Modal bottom sheet allowing users to browse and select a passage stream:
/// All Passages, On Your Desk, any of the 7 Pillars, or any of the 35 themes.
class ThematicThemePickerSheet extends StatelessWidget {
  final String selectedThemeId;
  final Map<String, int> themeCounts;
  final int? totalPassageCount;
  final int? deskPassageCount;
  final int deskBookCount;
  final String? curatedStreamTitle;
  final String? curatedStreamSubtitle;
  final int? curatedStreamCount;
  final ValueChanged<String> onThemeSelected;

  const ThematicThemePickerSheet({
    super.key,
    required this.selectedThemeId,
    required this.themeCounts,
    this.totalPassageCount,
    this.deskPassageCount,
    this.deskBookCount = 0,
    this.curatedStreamTitle,
    this.curatedStreamSubtitle,
    this.curatedStreamCount,
    required this.onThemeSelected,
  });

  /// Displays [ThematicThemePickerSheet] in a modal bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required String selectedThemeId,
    required Map<String, int> themeCounts,
    int? totalPassageCount,
    int? deskPassageCount,
    int deskBookCount = 0,
    String? curatedStreamTitle,
    String? curatedStreamSubtitle,
    int? curatedStreamCount,
    required ValueChanged<String> onThemeSelected,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ThematicThemePickerSheet(
        selectedThemeId: selectedThemeId,
        themeCounts: themeCounts,
        totalPassageCount: totalPassageCount,
        deskPassageCount: deskPassageCount,
        deskBookCount: deskBookCount,
        curatedStreamTitle: curatedStreamTitle,
        curatedStreamSubtitle: curatedStreamSubtitle,
        curatedStreamCount: curatedStreamCount,
        onThemeSelected: onThemeSelected,
      ),
    );
  }

  Widget _buildCountBadge(ThemeData theme, int count, bool isSelected) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isSelected
            ? theme.colorScheme.primary
            : theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        count.toString(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: isSelected
              ? theme.colorScheme.onPrimary
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildQuickStreamTile(
    BuildContext ctx,
    ThemeData theme, {
    required Key key,
    required String streamId,
    required IconData icon,
    required String title,
    required String subtitle,
    int? count,
  }) {
    final isSelected = selectedThemeId == streamId;
    return ListTile(
      key: key,
      selected: isSelected,
      selectedTileColor: theme.colorScheme.primaryContainer.withValues(
        alpha: 0.35,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          size: 18,
          color: isSelected
              ? theme.colorScheme.onPrimary
              : theme.colorScheme.primary,
        ),
      ),
      title: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: isSelected ? theme.colorScheme.primary : null,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: count != null
          ? _buildCountBadge(theme, count, isSelected)
          : null,
      onTap: () {
        if (!(ModalRoute.of(ctx)?.isCurrent ?? false)) return;
        Navigator.pop(ctx);
        onThemeSelected(streamId);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveTotal = totalPassageCount;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, scrollController) {
        return Column(
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Row(
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Select Theme',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${ThematicHelper.allThemes.length} Themes',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                children: [
                  if (curatedStreamTitle != null &&
                      curatedStreamTitle!.isNotEmpty) ...[
                    _buildQuickStreamTile(
                      ctx,
                      theme,
                      key: const Key('theme_picker_curated_stream'),
                      streamId: ThematicHelper.curatedStreamId,
                      icon: Icons.local_fire_department_rounded,
                      title: curatedStreamTitle!,
                      subtitle:
                          curatedStreamSubtitle ??
                          'Curated Scripture & Church Fathers stream',
                      count: curatedStreamCount,
                    ),
                    const SizedBox(height: 4),
                  ],
                  _buildQuickStreamTile(
                    ctx,
                    theme,
                    key: const Key('theme_picker_all_passages'),
                    streamId: ThematicHelper.allPassagesStreamId,
                    icon: Icons.auto_awesome_rounded,
                    title: 'All Passages',
                    subtitle: 'Shuffle curated passages across the library',
                    count: effectiveTotal,
                  ),
                  const SizedBox(height: 4),
                  _buildQuickStreamTile(
                    ctx,
                    theme,
                    key: const Key('theme_picker_desk_passages'),
                    streamId: ThematicHelper.deskPassagesStreamId,
                    icon: Icons.auto_stories_rounded,
                    title: 'On Your Desk',
                    subtitle: deskBookCount > 0
                        ? 'Passages from $deskBookCount ${deskBookCount == 1 ? 'book' : 'books'} on your desk'
                        : 'Add books to your Reading Desk to filter here',
                    count: deskBookCount > 0 ? deskPassageCount : null,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: Divider(height: 1),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                    child: Text(
                      'BY SPIRITUAL THEME',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  for (final group in ThematicHelper.categoryGroups)
                    ExpansionTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      collapsedShape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      initiallyExpanded:
                          group.themes.containsKey(selectedThemeId) ||
                          selectedThemeId ==
                              ThematicHelper.pillarStreamId(group.id),
                      leading: Icon(
                        thematicPillarIcon(group.id),
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(
                        group.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      children: [
                        Builder(
                          builder: (tileCtx) {
                            final pillarId = ThematicHelper.pillarStreamId(
                              group.id,
                            );
                            final isPillarSelected =
                                selectedThemeId == pillarId;
                            return ListTile(
                              key: ValueKey('theme_picker_pillar_${group.id}'),
                              selected: isPillarSelected,
                              selectedTileColor: theme
                                  .colorScheme
                                  .primaryContainer
                                  .withValues(alpha: 0.35),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              leading: Icon(
                                Icons.layers_outlined,
                                size: 18,
                                color: isPillarSelected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              title: Text(
                                'All in ${group.name}',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: isPillarSelected
                                      ? theme.colorScheme.primary
                                      : null,
                                ),
                              ),
                              onTap: () {
                                if (!(ModalRoute.of(ctx)?.isCurrent ?? false)) {
                                  return;
                                }
                                Navigator.pop(ctx);
                                onThemeSelected(pillarId);
                              },
                            );
                          },
                        ),
                        ...group.themes.entries.map((entry) {
                          final isSelected = entry.key == selectedThemeId;
                          final count = themeCounts[entry.key] ?? 0;

                          return ListTile(
                            selected: isSelected,
                            selectedTileColor: theme
                                .colorScheme
                                .primaryContainer
                                .withValues(alpha: 0.35),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            title: Text(
                              entry.value,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : null,
                              ),
                            ),
                            trailing: _buildCountBadge(
                              theme,
                              count,
                              isSelected,
                            ),
                            onTap: () {
                              if (!(ModalRoute.of(ctx)?.isCurrent ?? false)) {
                                return;
                              }
                              Navigator.pop(ctx);
                              onThemeSelected(entry.key);
                            },
                          );
                        }),
                      ],
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
