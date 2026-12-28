import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/theme/app_theme_tokens.dart';
import 'package:twelve_stars/widgets/saints/saint_ui_extensions.dart';

/// Search bar and horizontal filter ribbon for the Communion of Saints screen.
class SaintsFilterHeader extends StatelessWidget {
  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final SaintSortOption sortOption;
  final VoidCallback onOpenSort;
  final bool feastTodayOnly;
  final ValueChanged<bool> onFeastTodayOnlyChanged;
  final bool doctorsOnly;
  final ValueChanged<bool> onDoctorsOnlyChanged;
  final String? selectedGender;
  final ValueChanged<String?> onGenderChanged;
  final SaintCategory? selectedCategory;
  final ValueChanged<SaintCategory?> onCategoryChanged;
  final SaintEra selectedEra;
  final ValueChanged<SaintEra> onEraChanged;
  final int? selectedFeastMonth;
  final ValueChanged<int?> onFeastMonthChanged;

  const SaintsFilterHeader({
    super.key,
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.sortOption,
    required this.onOpenSort,
    required this.feastTodayOnly,
    required this.onFeastTodayOnlyChanged,
    required this.doctorsOnly,
    required this.onDoctorsOnlyChanged,
    required this.selectedGender,
    required this.onGenderChanged,
    required this.selectedCategory,
    required this.onCategoryChanged,
    required this.selectedEra,
    required this.onEraChanged,
    required this.selectedFeastMonth,
    required this.onFeastMonthChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 1. Search Box
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: TextField(
            key: const Key('saints_search_field'),
            controller: searchController,
            decoration: InputDecoration(
              hintText: 'Search saints by name, patronage, nationality...',
              prefixIcon: const Icon(Icons.search, size: 20),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 40,
                minHeight: 36,
              ),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      key: const Key('clear_saints_search_button'),
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: onClearSearch,
                    )
                  : null,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 9,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.4,
              ),
            ),
            onChanged: onSearchChanged,
          ),
        ),

        // 2. Horizontal Filter Ribbon
        Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 2.0, 16.0, 6.0),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ActionChip(
                  key: const Key('saints_sort_button'),
                  tooltip: 'Sort: ${sortOption.label}',
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  avatar: Icon(
                    sortOption.icon,
                    color: theme.colorScheme.primary,
                    size: 16,
                  ),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(sortOption.label),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.arrow_drop_down,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                  onPressed: onOpenSort,
                ),
                const SizedBox(width: 8),
                FilterChip(
                  key: const Key('feast_today_filter_chip'),
                  label: const Text('Feast Day Today'),
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  avatar: Icon(
                    Icons.auto_awesome,
                    color: feastTodayOnly
                        ? AppThemeTokens.liturgicalGold
                        : theme.colorScheme.onSurfaceVariant,
                    size: 16,
                  ),
                  selected: feastTodayOnly,
                  onSelected: onFeastTodayOnlyChanged,
                ),
                const SizedBox(width: 8),
                FilterChip(
                  key: const Key('men_filter_chip'),
                  label: const Text('Men'),
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  avatar: Icon(
                    Icons.male,
                    color: selectedGender == 'male'
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                    size: 16,
                  ),
                  selected: selectedGender == 'male',
                  onSelected: (selected) =>
                      onGenderChanged(selected ? 'male' : null),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  key: const Key('women_filter_chip'),
                  label: const Text('Women'),
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  avatar: Icon(
                    Icons.female,
                    color: selectedGender == 'female'
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                    size: 16,
                  ),
                  selected: selectedGender == 'female',
                  onSelected: (selected) =>
                      onGenderChanged(selected ? 'female' : null),
                ),
                const SizedBox(width: 8),
                // Canonical Category Order (with Doctors of the Church in its
                // natural place between Evangelists and Popes)
                ...SaintCategory.values
                    .where((c) => c != SaintCategory.other)
                    .map((cat) {
                      if (cat == SaintCategory.doctor) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            key: const Key('doctor_filter_chip'),
                            label: const Text('Doctors of the Church'),
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            avatar: Icon(
                              Icons.star,
                              color: doctorsOnly
                                  ? Colors.amber
                                  : theme.colorScheme.onSurfaceVariant,
                              size: 16,
                            ),
                            selected: doctorsOnly,
                            onSelected: onDoctorsOnlyChanged,
                          ),
                        );
                      }
                      final isSelected = selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: FilterChip(
                          key: Key(cat.filterChipKey),
                          label: Text(cat.filterLabel),
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          avatar: Icon(
                            cat.icon,
                            color: isSelected
                                ? cat.color(theme)
                                : theme.colorScheme.onSurfaceVariant,
                            size: 16,
                          ),
                          selected: isSelected,
                          onSelected: (selected) =>
                              onCategoryChanged(selected ? cat : null),
                        ),
                      );
                    }),
                PopupMenuButton<SaintEra>(
                  tooltip: 'Filter by Era',
                  initialValue: selectedEra,
                  onSelected: onEraChanged,
                  itemBuilder: (context) => SaintEra.values.map((era) {
                    return PopupMenuItem(value: era, child: Text(era.label));
                  }).toList(),
                  child: Chip(
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    avatar: Icon(
                      Icons.history_toggle_off,
                      size: 16,
                      color: selectedEra != SaintEra.all
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    label: Text(
                      selectedEra == SaintEra.all
                          ? 'All Eras'
                          : selectedEra.label,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<int?>(
                  tooltip: 'Filter by Feast Month',
                  initialValue: selectedFeastMonth,
                  onSelected: onFeastMonthChanged,
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: null, child: Text('All Months')),
                    ...List.generate(kMonthNames.length, (index) {
                      return PopupMenuItem(
                        value: index + 1,
                        child: Text(kMonthNames[index]),
                      );
                    }),
                  ],
                  child: Chip(
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    avatar: Icon(
                      Icons.calendar_month,
                      size: 16,
                      color: selectedFeastMonth != null
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    label: Text(
                      selectedFeastMonth == null
                          ? 'All Months'
                          : kMonthNames[selectedFeastMonth! - 1],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
