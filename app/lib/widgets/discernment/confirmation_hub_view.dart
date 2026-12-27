import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/confirmation_discernment.dart';
import 'package:twelve_stars/logic/discernment/confirmation_guide_data.dart';
import 'package:twelve_stars/logic/thematic_models.dart';
import 'package:twelve_stars/theme/app_theme_tokens.dart';
import 'package:twelve_stars/widgets/saints/saint_sprite.dart';
import 'package:twelve_stars/widgets/saints/saint_ui_extensions.dart';

/// Modes for launching the vertical swipeable quote reader from the
/// Confirmation Discernment Hub.
enum ConfirmationQuoteStreamMode {
  scriptureAndFathers,
  scriptureOnly,
  patristicConfirmation,
  holySpiritAndGrace,
}

/// Cohesive Confirmation Discernment Hub combining introductory catechesis,
/// the Seven Gifts of the Holy Spirit, Scripture & Patristic swipeable quotes,
/// preparatory prayer, and entry into the Patron Saint Quiz & Tournament.
class ConfirmationHubView extends StatefulWidget {
  final int saintCount;
  final int? confirmationPatristicCount;
  final int? holySpiritPassageCount;
  final TournamentState? activeTournament;
  final VoidCallback onStartQuiz;
  final VoidCallback? onResumeTournament;
  final VoidCallback? onViewChampion;
  final ValueChanged<ConfirmationQuoteStreamMode> onOpenQuoteReader;
  final ValueChanged<BiblePassageLink> onOpenBibleLink;
  final VoidCallback? onBrowseSaints;

  const ConfirmationHubView({
    super.key,
    required this.saintCount,
    this.confirmationPatristicCount,
    this.holySpiritPassageCount,
    this.activeTournament,
    required this.onStartQuiz,
    this.onResumeTournament,
    this.onViewChampion,
    required this.onOpenQuoteReader,
    required this.onOpenBibleLink,
    this.onBrowseSaints,
  });

  @override
  State<ConfirmationHubView> createState() => _ConfirmationHubViewState();
}

class _ConfirmationHubViewState extends State<ConfirmationHubView> {
  bool _showRiteDetails = false;
  bool _showVeniCreator = false;
  String _selectedGiftId = ConfirmationGuideData.sevenGifts.first.id;

  // Liturgical Pentecost crimson paired with Twelve Stars antique gold.
  static const Color _pentecostCrimsonLight = Color(0xFF8B1E24);
  static const Color _pentecostCrimsonDark = Color(0xFFD96B6F);
  static const Color _parchmentLight = Color(0xFFFBF8F1);

  ConfirmationSpiritGift get _selectedGift =>
      ConfirmationGuideData.sevenGifts.firstWhere(
        (g) => g.id == _selectedGiftId,
        orElse: () => ConfirmationGuideData.sevenGifts.first,
      );

  Future<void> _copyPrayer() async {
    final text = _showVeniCreator
        ? 'Veni Creator Spiritus\n\n${ConfirmationGuideData.veniCreatorExcerpt}'
        : 'Come, Holy Spirit\n\n${ConfirmationGuideData.comeHolySpiritPrayer}';
    try {
      await Clipboard.setData(ClipboardData(text: text));
      HapticFeedback.selectionClick();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('Prayer copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('Could not copy prayer'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final crimson = isDark ? _pentecostCrimsonDark : _pentecostCrimsonLight;
    final gold = AppThemeTokens.liturgicalGold;
    final featuredQuote = ConfirmationGuideData.scripturePassages.first;

    return Scaffold(
      appBar: AppBar(title: const Text('Confirmation Discernment')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              key: const Key('confirmation_hub_scroll'),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeroAndIntro(theme, isDark, crimson, gold),
                  const SizedBox(height: 18),
                  _buildDiscernmentJourneyCard(theme, isDark, crimson, gold),
                  const SizedBox(height: 20),
                  _buildScriptureAndFathersSection(
                    theme,
                    isDark,
                    crimson,
                    gold,
                    featuredQuote,
                  ),
                  const SizedBox(height: 20),
                  _buildSevenGiftsSection(theme, isDark, crimson, gold),
                  const SizedBox(height: 20),
                  _buildPrayerSection(theme, isDark, crimson, gold),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroAndIntro(
    ThemeData theme,
    bool isDark,
    Color crimson,
    Color gold,
  ) {
    final heroBg = isDark ? const Color(0xFF241617) : const Color(0xFFFAF2EC);
    final borderCol = isDark
        ? gold.withValues(alpha: 0.28)
        : crimson.withValues(alpha: 0.22);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            heroBg,
            isDark ? theme.colorScheme.surfaceContainerLow : _parchmentLight,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderCol, width: 1.1),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: crimson.withValues(alpha: isDark ? 0.22 : 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: gold.withValues(alpha: isDark ? 0.5 : 0.45),
                  ),
                ),
                child: Icon(
                  Icons.local_fire_department_rounded,
                  color: crimson,
                  size: 24,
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
                        letterSpacing: 1.2,
                        color: crimson,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ConfirmationGuideData.heroTitle,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            ConfirmationGuideData.introWhatIsConfirmation,
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.5,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            ConfirmationGuideData.introWhyPatronSaint,
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.5,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            button: true,
            expanded: _showRiteDetails,
            child: InkWell(
              key: const Key('confirmation_rite_toggle'),
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _showRiteDetails = !_showRiteDetails),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                child: Row(
                  children: [
                    Icon(Icons.auto_stories_outlined, size: 17, color: crimson),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'The Rite & Meaning of Confirmation',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: crimson,
                        ),
                      ),
                    ),
                    Icon(
                      _showRiteDetails
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: crimson,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_showRiteDetails) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(
                  alpha: isDark ? 0.55 : 0.82,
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
                    i < ConfirmationGuideData.riteAndMeaningPoints.length;
                    i++
                  ) ...[
                    if (i > 0) const SizedBox(height: 12),
                    Text(
                      ConfirmationGuideData.riteAndMeaningPoints[i].title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      ConfirmationGuideData.riteAndMeaningPoints[i].body,
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.45,
                        color: theme.colorScheme.onSurfaceVariant,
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

  Widget _buildDiscernmentJourneyCard(
    ThemeData theme,
    bool isDark,
    Color crimson,
    Color gold,
  ) {
    final tournament = widget.activeTournament;
    final champion = tournament?.champion;
    final inProgress = tournament != null && !tournament.isComplete;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.emoji_events_outlined, color: crimson, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Patron Saint Discernment',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Discover a patron from ${widget.saintCount > 0 ? widget.saintCount : 223} saints through a two-part discernment journey:',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            _buildStepRow(
              theme,
              number: '1',
              title: '14-Question Spiritual Profile',
              subtitle:
                  'Reflect on your spirituality, virtues, prayer life, and calling.',
              accent: crimson,
            ),
            const SizedBox(height: 10),
            _buildStepRow(
              theme,
              number: '2',
              title: '16-Saint Head-to-Head Tournament',
              subtitle:
                  'Compare your top saint matches round by round until your patron emerges.',
              accent: crimson,
            ),
            if (champion != null) ...[
              const SizedBox(height: 14),
              Container(
                key: const Key('confirmation_hub_champion_banner'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: gold.withValues(alpha: isDark ? 0.14 : 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: gold.withValues(alpha: 0.55)),
                ),
                child: LayoutBuilder(
                  builder: (bannerCtx, bannerConstraints) {
                    final scale = MediaQuery.textScalerOf(bannerCtx).scale(1.0);
                    final stackAction =
                        bannerConstraints.maxWidth < 290 || scale >= 1.4;
                    final infoRow = Row(
                      children: [
                        SaintSpriteImage(
                          assetPath: champion.saint.primarySpriteAssetPath,
                          size: 40,
                          fallbackIcon: champion.saint.categoryIcon,
                          fallbackColor: champion.saint.categoryColor(theme),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CHOSEN PATRON THIS SESSION',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: isDark
                                      ? gold
                                      : const Color(0xFF7B5608),
                                ),
                              ),
                              Text(
                                champion.saint.name,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!stackAction && widget.onViewChampion != null)
                          TextButton(
                            key: const Key('confirmation_view_champion_button'),
                            onPressed: widget.onViewChampion,
                            child: const Text('View'),
                          ),
                      ],
                    );

                    if (!stackAction || widget.onViewChampion == null) {
                      return infoRow;
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        infoRow,
                        const SizedBox(height: 6),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            key: const Key('confirmation_view_champion_button'),
                            onPressed: widget.onViewChampion,
                            child: const Text('View'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (inProgress && widget.onResumeTournament != null) ...[
              FilledButton.icon(
                key: const Key('confirmation_resume_tournament_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: crimson,
                  foregroundColor: isDark ? Colors.black : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: widget.onResumeTournament,
                icon: const Icon(Icons.emoji_events_rounded),
                label: Text(
                  'Resume Tournament (Match ${tournament.completedMatchCount + 1} of ${tournament.totalMatches})',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('confirmation_start_quiz_button'),
                onPressed: widget.onStartQuiz,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Start New Patron Saint Quiz'),
              ),
            ] else ...[
              FilledButton.icon(
                key: const Key('confirmation_start_quiz_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: crimson,
                  foregroundColor: isDark ? Colors.black : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: widget.onStartQuiz,
                icon: const Icon(Icons.quiz_outlined),
                label: Text(
                  champion != null
                      ? 'Start New Patron Saint Quiz'
                      : 'Begin Patron Saint Quiz',
                ),
              ),
            ],
            if (widget.onBrowseSaints != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                key: const Key('confirmation_browse_saints_button'),
                onPressed: widget.onBrowseSaints,
                icon: const Icon(Icons.groups_2_outlined, size: 18),
                label: const Text('Explore the Communion of Saints'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStepRow(
    ThemeData theme, {
    required String number,
    required String title,
    required String subtitle,
    required Color accent,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            shape: BoxShape.circle,
            border: Border.all(color: accent.withValues(alpha: 0.4)),
          ),
          child: Text(
            number,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScriptureAndFathersSection(
    ThemeData theme,
    bool isDark,
    Color crimson,
    Color gold,
    ThematicPassage featuredQuote,
  ) {
    final patristicCount = widget.confirmationPatristicCount;
    final spiritCount = widget.holySpiritPassageCount;
    final totalCombined =
        ConfirmationGuideData.scripturePassages.length + (patristicCount ?? 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.auto_stories_rounded, size: 20, color: crimson),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Scripture & Church Fathers',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Swipe vertically through Sacred Scripture and Patristic teachings on Confirmation and the Holy Spirit.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),

        // Full-card tap target launching the vertical TikTok-style reader
        // with the complete, untruncated featured Scripture passage.
        InkWell(
          key: const Key('confirmation_featured_quote_card'),
          borderRadius: BorderRadius.circular(18),
          onTap: () => widget.onOpenQuoteReader(
            ConfirmationQuoteStreamMode.scriptureAndFathers,
          ),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark
                  ? theme.colorScheme.surfaceContainerLow
                  : _parchmentLight,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: gold.withValues(alpha: isDark ? 0.32 : 0.45),
                width: 1.1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, size: 14, color: crimson),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        featuredQuote.sectionTitle.toUpperCase(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: crimson,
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
                const SizedBox(height: 10),
                Text(
                  '“${featuredQuote.keyExcerpt}”',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontStyle: FontStyle.italic,
                    height: 1.55,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '— ${featuredQuote.author} • Tap to swipe Scripture & Fathers',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_forward_rounded, size: 16, color: crimson),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Clean stream launch tiles (zero segmented buttons)
        Card(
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
                color: crimson,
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
                color: crimson,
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
                color: crimson,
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
                color: crimson,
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
        ),
      ],
    );
  }

  Widget _buildStreamTile(
    ThemeData theme, {
    required Key key,
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      key: key,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(icon, size: 18, color: color),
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

  Widget _buildSevenGiftsSection(
    ThemeData theme,
    bool isDark,
    Color crimson,
    Color gold,
  ) {
    final gift = _selectedGift;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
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
                Icon(Icons.auto_awesome_outlined, color: crimson, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'The Seven Gifts of the Holy Spirit',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Tap a gift to meditate on how the Spirit strengthens your soul.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in ConfirmationGuideData.sevenGifts)
                  ChoiceChip(
                    key: Key('confirmation_gift_${item.id}'),
                    showCheckmark: false,
                    avatar: Icon(
                      item.icon,
                      size: 16,
                      color: item.id == gift.id
                          ? crimson
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    label: Text(item.name),
                    selected: item.id == gift.id,
                    selectedColor: crimson.withValues(
                      alpha: isDark ? 0.25 : 0.14,
                    ),
                    side: BorderSide(
                      color: item.id == gift.id
                          ? crimson.withValues(alpha: 0.55)
                          : theme.colorScheme.outlineVariant.withValues(
                              alpha: 0.5,
                            ),
                    ),
                    onSelected: (_) {
                      setState(() => _selectedGiftId = item.id);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              key: const Key('confirmation_gift_detail_box'),
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: gold.withValues(alpha: isDark ? 0.28 : 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(gift.icon, size: 18, color: crimson),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${gift.name} (${gift.latinName})',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    gift.summary,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '“${gift.prayerPrompt}”',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                key: const Key('confirmation_read_isaiah_button'),
                onPressed: () => widget.onOpenBibleLink(
                  ConfirmationGuideData.sevenGiftsScriptureLink,
                ),
                icon: const Icon(Icons.menu_book_rounded, size: 16),
                label: const Text('Read Isaiah 11:1–3 in Bible'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrayerSection(
    ThemeData theme,
    bool isDark,
    Color crimson,
    Color gold,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.surfaceContainerLow : _parchmentLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: gold.withValues(alpha: isDark ? 0.28 : 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.volunteer_activism_outlined, size: 20, color: crimson),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Prayer Before Discerning',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                key: const Key('confirmation_copy_prayer_button'),
                tooltip: 'Copy prayer',
                icon: const Icon(Icons.copy_rounded, size: 18),
                onPressed: _copyPrayer,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _showVeniCreator
                ? ConfirmationGuideData.veniCreatorExcerpt
                : ConfirmationGuideData.comeHolySpiritPrayer,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontStyle: FontStyle.italic,
              height: 1.55,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            key: const Key('confirmation_veni_creator_toggle'),
            onPressed: () =>
                setState(() => _showVeniCreator = !_showVeniCreator),
            icon: const Icon(Icons.music_note_rounded, size: 16),
            label: Text(
              _showVeniCreator
                  ? 'Show Come, Holy Spirit'
                  : 'Pray Veni Creator Spiritus',
            ),
          ),
        ],
      ),
    );
  }
}
