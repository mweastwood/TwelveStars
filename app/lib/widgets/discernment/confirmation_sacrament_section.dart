import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/discernment/confirmation_guide_data.dart';
import 'package:twelve_stars/logic/thematic_models.dart';

/// Section 1 of the Confirmation Discernment Hub: explains what the Sacrament
/// of Confirmation is, walks through the 5 moments of the Confirmation Mass
/// step-by-step, links directly to key Bible passages & Library books, and
/// surfaces the Scripture & Church Fathers swipe reader.
class ConfirmationSacramentSection extends StatefulWidget {
  final Color crimson;
  final Color goldText;
  final Color goldBorder;
  final int? confirmationPatristicCount;
  final int? holySpiritPassageCount;
  final ValueChanged<ConfirmationQuoteStreamMode> onOpenQuoteReader;
  final ValueChanged<BiblePassageLink> onOpenBibleLink;
  final ValueChanged<ConfirmationLibraryLink> onOpenLibraryLink;

  const ConfirmationSacramentSection({
    super.key,
    required this.crimson,
    required this.goldText,
    required this.goldBorder,
    this.confirmationPatristicCount,
    this.holySpiritPassageCount,
    required this.onOpenQuoteReader,
    required this.onOpenBibleLink,
    required this.onOpenLibraryLink,
  });

  @override
  State<ConfirmationSacramentSection> createState() =>
      _ConfirmationSacramentSectionState();
}

class _ConfirmationSacramentSectionState
    extends State<ConfirmationSacramentSection> {
  // Start at Step 1 so candidates walk chronologically through the Mass.
  int _selectedMassStepIndex = 0;
  bool _showMoreStreams = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final heroBg = isDark ? const Color(0xFF241617) : const Color(0xFFFAF2EC);
    final borderCol = isDark
        ? widget.goldBorder.withValues(alpha: 0.28)
        : widget.crimson.withValues(alpha: 0.22);
    final step =
        ConfirmationGuideData.massWalkthroughSteps[_selectedMassStepIndex];
    final featuredQuote = ConfirmationGuideData.scripturePassages.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1A. Core Sacrament Overview + Interactive Mass Mechanics
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                heroBg,
                isDark
                    ? theme.colorScheme.surfaceContainerLow
                    : ConfirmationGuideColors.parchmentLight,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderCol, width: 1.1),
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: widget.crimson.withValues(
                        alpha: isDark ? 0.22 : 0.12,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: widget.goldBorder.withValues(
                          alpha: isDark ? 0.5 : 0.45,
                        ),
                      ),
                    ),
                    child: Icon(
                      Icons.local_fire_department_rounded,
                      color: widget.crimson,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SACRAMENT OF CONFIRMATION',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                            color: widget.crimson,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          ConfirmationGuideData.heroTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            height: 1.22,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                ConfirmationGuideData.introWhatIsConfirmation,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.48,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),

              // Interactive "What Happens During the Confirmation Mass" stepper
              Container(
                key: const Key('confirmation_mass_walkthrough_card'),
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withValues(
                    alpha: isDark ? 0.72 : 0.94,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.5,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.church_outlined,
                            size: 16,
                            color: widget.goldText,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'WHAT HAPPENS DURING THE MASS',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                              color: widget.goldText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          flex: 0,
                          child: Text(
                            'Step ${step.stepNumber} of ${ConfirmationGuideData.massWalkthroughSteps.length}',
                            textAlign: TextAlign.end,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (
                          var i = 0;
                          i < ConfirmationGuideData.massWalkthroughSteps.length;
                          i++
                        )
                          ChoiceChip(
                            key: Key('confirmation_mass_step_${i + 1}'),
                            showCheckmark: false,
                            visualDensity: const VisualDensity(
                              horizontal: -1,
                              vertical: -2,
                            ),
                            label: Text(
                              ConfirmationGuideData
                                  .massWalkthroughSteps[i]
                                  .shortLabel,
                            ),
                            selected: i == _selectedMassStepIndex,
                            selectedColor: widget.crimson.withValues(
                              alpha: isDark ? 0.25 : 0.14,
                            ),
                            side: BorderSide(
                              color: i == _selectedMassStepIndex
                                  ? widget.crimson.withValues(alpha: 0.55)
                                  : theme.colorScheme.outlineVariant.withValues(
                                      alpha: 0.45,
                                    ),
                            ),
                            onSelected: (_) {
                              setState(() => _selectedMassStepIndex = i);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(step.icon, size: 18, color: widget.crimson),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                step.timing,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      step.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.48,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    if (step.dialogue != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? ConfirmationGuideColors.warmGoldCardDark
                              : ConfirmationGuideColors.warmGoldCardLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: widget.goldBorder.withValues(
                              alpha: isDark ? 0.35 : 0.45,
                            ),
                          ),
                        ),
                        child: Text(
                          step.dialogue!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: widget.goldText,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Direct Bible & Library Reading Links
              Text(
                'READ IN SCRIPTURE & THE LIBRARY',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in ConfirmationGuideData.sacramentBibleLinks)
                    ActionChip(
                      key: Key('confirmation_sacrament_bible_${item.id}'),
                      avatar: Icon(
                        Icons.menu_book_rounded,
                        size: 15,
                        color: widget.crimson,
                      ),
                      label: Text(item.label),
                      onPressed: () => widget.onOpenBibleLink(item.link),
                    ),
                  for (final book
                      in ConfirmationGuideData.sacramentLibraryLinks)
                    ActionChip(
                      key: Key('confirmation_sacrament_book_${book.id}'),
                      tooltip: book.subtitle,
                      avatar: Icon(
                        Icons.auto_stories_outlined,
                        size: 15,
                        color: widget.goldText,
                      ),
                      label: Text(book.label),
                      onPressed: () => widget.onOpenLibraryLink(book),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 1B. Featured Scripture & Fathers Vertical Swipe Reader
        Material(
          color: isDark
              ? theme.colorScheme.surfaceContainerLow
              : ConfirmationGuideColors.parchmentLight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: widget.goldBorder.withValues(alpha: isDark ? 0.32 : 0.45),
              width: 1.1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const Key('confirmation_featured_quote_card'),
            onTap: () => widget.onOpenQuoteReader(
              ConfirmationQuoteStreamMode.scriptureAndFathers,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 14,
                        color: widget.crimson,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'SCRIPTURE & CHURCH FATHERS · ${featuredQuote.sectionTitle.toUpperCase()}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                            color: widget.crimson,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.swipe_vertical_rounded,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '“${featuredQuote.keyExcerpt}”',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontStyle: FontStyle.italic,
                      height: 1.5,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '— ${featuredQuote.author} · Tap to swipe Scripture & Fathers',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: widget.crimson,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('confirmation_more_streams_toggle'),
            onPressed: () =>
                setState(() => _showMoreStreams = !_showMoreStreams),
            icon: Icon(
              _showMoreStreams
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.layers_outlined,
              size: 17,
            ),
            label: Text(
              _showMoreStreams
                  ? 'Hide quote collections'
                  : 'Browse all Scripture & Fathers collections',
            ),
          ),
        ),
        if (_showMoreStreams) ...[
          const SizedBox(height: 4),
          _buildQuoteStreamList(theme),
        ],
      ],
    );
  }

  Widget _buildQuoteStreamList(ThemeData theme) {
    final patristicCount = widget.confirmationPatristicCount;
    final spiritCount = widget.holySpiritPassageCount;
    final totalCombined =
        ConfirmationGuideData.scripturePassages.length + (patristicCount ?? 0);

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        children: [
          _buildStreamTile(
            theme,
            key: const Key('confirmation_open_all_quotes'),
            icon: Icons.layers_outlined,
            title: 'Scripture & Fathers on Confirmation',
            subtitle: patristicCount != null && patristicCount > 0
                ? '$totalCombined interleaved Bible & Patristic passages'
                : 'Interleaved Bible & Patristic passages',
            onTap: () => widget.onOpenQuoteReader(
              ConfirmationQuoteStreamMode.scriptureAndFathers,
            ),
          ),
          const Divider(height: 1, indent: 56),
          _buildStreamTile(
            theme,
            key: const Key('confirmation_open_scripture_quotes'),
            icon: Icons.menu_book_rounded,
            title: 'Sacred Scripture on Confirmation',
            subtitle:
                '${ConfirmationGuideData.scripturePassages.length} key passages with direct Bible links',
            onTap: () => widget.onOpenQuoteReader(
              ConfirmationQuoteStreamMode.scriptureOnly,
            ),
          ),
          const Divider(height: 1, indent: 56),
          _buildStreamTile(
            theme,
            key: const Key('confirmation_open_patristic_quotes'),
            icon: Icons.account_balance_outlined,
            title: 'Church Fathers & Doctors on Confirmation',
            subtitle: patristicCount != null && patristicCount > 0
                ? '$patristicCount passages (St. Ambrose, St. Thomas Aquinas & more)'
                : 'St. Ambrose, St. Thomas Aquinas & Magisterium',
            onTap: () => widget.onOpenQuoteReader(
              ConfirmationQuoteStreamMode.patristicConfirmation,
            ),
          ),
          const Divider(height: 1, indent: 56),
          _buildStreamTile(
            theme,
            key: const Key('confirmation_open_spirit_quotes'),
            icon: Icons.air_rounded,
            title: 'The Holy Spirit & Sanctifying Grace',
            subtitle: spiritCount != null && spiritCount > 0
                ? '$spiritCount passages across the Catholic Library'
                : 'Classic works on life in the Holy Spirit',
            onTap: () => widget.onOpenQuoteReader(
              ConfirmationQuoteStreamMode.holySpiritAndGrace,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreamTile(
    ThemeData theme, {
    required Key key,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      key: key,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: widget.crimson.withValues(alpha: 0.12),
        child: Icon(icon, size: 18, color: widget.crimson),
      ),
      title: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
  }
}
