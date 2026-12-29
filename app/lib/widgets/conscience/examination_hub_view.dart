import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/conscience/examination_guide_data.dart';
import 'package:twelve_stars/logic/conscience/examination_models.dart';
import 'package:twelve_stars/theme/app_theme_tokens.dart';

/// Landing hub for the Examination of Conscience & Guided Confession feature.
///
/// Presents concise catechesis on making a good confession, on-device privacy
/// assurance, an optional "time since last confession" selector, three curated
/// Catholic examination guides, an opening prayer, and direct entry to the
/// Guided Confession walkthrough & Act of Contrition.
class ExaminationHubView extends StatefulWidget {
  final ExaminationDraft draft;
  final ValueChanged<ExaminationGuideId> onStartGuide;
  final ValueChanged<String> onSelectTimeSince;
  final VoidCallback onOpenConfessionGuide;
  final VoidCallback onRequestErase;

  const ExaminationHubView({
    super.key,
    required this.draft,
    required this.onStartGuide,
    required this.onSelectTimeSince,
    required this.onOpenConfessionGuide,
    required this.onRequestErase,
  });

  @override
  State<ExaminationHubView> createState() => _ExaminationHubViewState();
}

class _ExaminationHubViewState extends State<ExaminationHubView> {
  bool _showFiveSteps = false;

  // Liturgical penitential violet paired with Twelve Stars antique gold.
  static const Color _penitentialVioletLight = Color(0xFF5B3A7A);
  static const Color _penitentialVioletDark = Color(0xFFB99EE0);
  static const Color _parchmentLight = Color(0xFFFBF8F1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final violet = isDark ? _penitentialVioletDark : _penitentialVioletLight;
    final gold = isDark
        ? const Color(0xFFE8C87A)
        : AppThemeTokens.liturgicalGold;
    final draft = widget.draft;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Examination of Conscience'),
        actions: [
          if (draft.hasAnyActivity)
            IconButton(
              key: const Key('examination_hub_erase_action'),
              tooltip: 'Erase private notes',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: widget.onRequestErase,
            ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPad = ((constraints.maxWidth - 688) / 2).clamp(
              16.0,
              double.infinity,
            );
            return ListView(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                12,
                horizontalPad,
                32,
              ),
              children: [
                _buildHeroCard(theme, isDark, violet, gold),
                if (draft.hasAnyActivity) ...[
                  const SizedBox(height: 16),
                  _buildActiveSessionCard(theme, isDark, violet, gold, draft),
                ],
                const SizedBox(height: 18),
                _buildGuidesSection(theme, isDark, violet, draft),
                const SizedBox(height: 18),
                _buildTimeSinceCard(theme, isDark, violet, draft),
                const SizedBox(height: 18),
                _buildQuickConfessionCard(theme, isDark, violet, gold, draft),
                const SizedBox(height: 18),
                _buildOpeningPrayerCard(theme, isDark, violet),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeroCard(
    ThemeData theme,
    bool isDark,
    Color violet,
    Color gold,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.surfaceContainerLow : _parchmentLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: violet.withValues(alpha: isDark ? 0.35 : 0.22),
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: violet.withValues(alpha: isDark ? 0.22 : 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.church_outlined, size: 14, color: violet),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'SACRAMENT OF RECONCILIATION',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: violet,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            ExaminationGuideData.heroTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              color: theme.colorScheme.onSurface,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            ExaminationGuideData.heroDescription,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: gold.withValues(alpha: isDark ? 0.14 : 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: gold.withValues(alpha: 0.4)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: isDark ? gold : const Color(0xFF7B5608),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    ExaminationGuideData.privacyNotice,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('examination_five_steps_toggle'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _showFiveSteps = !_showFiveSteps),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Row(
                  children: [
                    Icon(Icons.menu_book_rounded, size: 18, color: violet),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'How to Make a Good Confession (5 Steps)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: violet,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Icon(
                      _showFiveSteps
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: violet,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_showFiveSteps) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(
                  alpha: isDark ? 0.55 : 0.85,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.45,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (
                    int i = 0;
                    i < ExaminationGuideData.fiveStepsToGoodConfession.length;
                    i++
                  ) ...[
                    if (i > 0) const SizedBox(height: 12),
                    Text(
                      ExaminationGuideData.fiveStepsToGoodConfession[i].title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      ExaminationGuideData.fiveStepsToGoodConfession[i].body,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActiveSessionCard(
    ThemeData theme,
    bool isDark,
    Color violet,
    Color gold,
    ExaminationDraft draft,
  ) {
    final marked = draft.totalMarkedCount;
    final answered = draft.answeredTotalCount;
    final summaryText = marked > 0
        ? '$marked ${marked == 1 ? 'item' : 'items'} marked for confession'
        : answered > 0
        ? '$answered ${answered == 1 ? 'question' : 'questions'} reviewed so far'
        : 'Confession preparation in progress';

    return Container(
      key: const Key('examination_active_session_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: violet.withValues(alpha: isDark ? 0.18 : 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: violet.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.fact_check_outlined, color: violet, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CURRENT PREPARATION',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: violet,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summaryText,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                key: const Key('examination_resume_confess_button'),
                onPressed: widget.onOpenConfessionGuide,
                style: FilledButton.styleFrom(
                  backgroundColor: violet,
                  foregroundColor: isDark ? Colors.black : Colors.white,
                ),
                icon: const Icon(Icons.auto_stories_outlined, size: 18),
                label: const Text('Confession Guide'),
              ),
              OutlinedButton.icon(
                key: const Key('examination_resume_questions_button'),
                onPressed: () => widget.onStartGuide(draft.guideId),
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                label: const Text('Continue Questions'),
              ),
              TextButton.icon(
                key: const Key('examination_hub_erase_button'),
                onPressed: widget.onRequestErase,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Erase'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGuidesSection(
    ThemeData theme,
    bool isDark,
    Color violet,
    ExaminationDraft draft,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, bottom: 10),
          child: Row(
            children: [
              Icon(Icons.checklist_rounded, color: violet, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Choose an Examination Guide',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        for (final guide in ExaminationGuideData.allGuides) ...[
          _buildGuideCard(theme, isDark, violet, guide, draft),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildGuideCard(
    ThemeData theme,
    bool isDark,
    Color violet,
    ExaminationGuide guide,
    ExaminationDraft draft,
  ) {
    final answered = draft.answeredCountForGuide(guide);
    final marked = draft.markedCountForGuide(guide);
    final isSelected = draft.guideId == guide.id && draft.hasAnyActivity;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isSelected
              ? violet.withValues(alpha: 0.65)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.55),
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        key: Key('examination_guide_${guide.id.id}'),
        borderRadius: BorderRadius.circular(18),
        onTap: () => widget.onStartGuide(guide.id),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: violet.withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(guide.icon, color: violet, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      guide.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      guide.subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _buildMetaChip(
                          theme,
                          '~${guide.estimatedMinutes} min · ${guide.totalQuestions} questions',
                        ),
                        if (answered > 0)
                          _buildMetaChip(
                            theme,
                            marked > 0
                                ? '$answered/${guide.totalQuestions} reviewed · $marked marked'
                                : '$answered/${guide.totalQuestions} reviewed',
                            accent: violet,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetaChip(ThemeData theme, String text, {Color? accent}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent != null
            ? accent.withValues(alpha: 0.14)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          color: accent ?? theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTimeSinceCard(
    ThemeData theme,
    bool isDark,
    Color violet,
    ExaminationDraft draft,
  ) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.schedule_outlined, color: violet, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Time Since Last Confession',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Optional — pre-fills your opening greeting in the Confession Guide.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in ExaminationGuideData.timeSincePresets)
                  ChoiceChip(
                    key: Key(
                      'time_since_${preset.toLowerCase().replaceAll(' ', '_')}',
                    ),
                    showCheckmark: false,
                    label: Text(preset),
                    selected: draft.timeSinceConfession == preset,
                    selectedColor: violet.withValues(
                      alpha: isDark ? 0.28 : 0.16,
                    ),
                    side: BorderSide(
                      color: draft.timeSinceConfession == preset
                          ? violet
                          : theme.colorScheme.outlineVariant,
                    ),
                    onSelected: (selected) {
                      widget.onSelectTimeSince(selected ? preset : '');
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickConfessionCard(
    ThemeData theme,
    bool isDark,
    Color violet,
    Color gold,
    ExaminationDraft draft,
  ) {
    final marked = draft.totalMarkedCount;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: isDark ? theme.colorScheme.surfaceContainerLow : _parchmentLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: gold.withValues(alpha: 0.55)),
      ),
      child: InkWell(
        key: const Key('examination_quick_confess_card'),
        borderRadius: BorderRadius.circular(18),
        onTap: widget.onOpenConfessionGuide,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: gold.withValues(alpha: isDark ? 0.2 : 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.auto_stories_rounded,
                  color: isDark ? gold : const Color(0xFF7B5608),
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Guided Confession & Act of Contrition',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      marked > 0
                          ? 'Step-by-step confessional walkthrough with your $marked recorded ${marked == 1 ? 'item' : 'items'} and the Act of Contrition.'
                          : 'Already in line? Jump straight to the step-by-step confession walkthrough and Act of Contrition.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, color: violet),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOpeningPrayerCard(ThemeData theme, bool isDark, Color violet) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.volunteer_activism_outlined,
                  color: violet,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ExaminationGuideData.openingPrayerTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              ExaminationGuideData.openingPrayerText,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontStyle: FontStyle.italic,
                height: 1.55,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
