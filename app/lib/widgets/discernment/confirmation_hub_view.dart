import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/confirmation_discernment.dart';
import 'package:twelve_stars/logic/discernment/confirmation_guide_data.dart';
import 'package:twelve_stars/logic/thematic_models.dart';
import 'package:twelve_stars/theme/app_theme_tokens.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_god_arguments_card.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_sacrament_section.dart';
import 'package:twelve_stars/widgets/mouse_drag_scroll_configuration.dart';
import 'package:twelve_stars/widgets/saints/saint_sprite.dart';
import 'package:twelve_stars/widgets/saints/saint_ui_extensions.dart';

export 'package:twelve_stars/logic/discernment/confirmation_guide_data.dart'
    show ConfirmationQuoteStreamMode;

enum _ConfirmationPrayerTab { discernment, comeHolySpirit, veniCreator }

/// Cohesive 5-part Confirmation Discernment Hub structured as a numbered
/// vertical pilgrimage:
/// 1. What Is the Sacrament of Confirmation? (catechesis, Mass mechanics, texts)
/// 2. Prayer for Confirmation Discernment
/// 3. Faith & Reason (3-step case: God Exists -> Why Christ -> Why Catholic)
/// 4. The Gifts of Confirmation (Seven Gifts of the Holy Spirit)
/// 5. Selecting a Patron Saint (14-question profile quiz & 16-saint tournament)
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
  final ValueChanged<ConfirmationLibraryLink> onOpenLibraryLink;
  final ValueChanged<String>? onOpenSaintById;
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
    required this.onOpenLibraryLink,
    this.onOpenSaintById,
    this.onBrowseSaints,
  });

  @override
  State<ConfirmationHubView> createState() => _ConfirmationHubViewState();
}

class _ConfirmationHubViewState extends State<ConfirmationHubView> {
  static const List<({String id, String label})> _jumpSections = [
    (id: 'sacrament', label: '1. Sacrament'),
    (id: 'prayer', label: '2. Prayer'),
    (id: 'god', label: '3. Faith & Reason'),
    (id: 'gifts', label: '4. Seven Gifts'),
    (id: 'patron', label: '5. Patron Saint'),
  ];

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _scrollViewportKey = GlobalKey();
  final List<GlobalKey> _sectionKeys = List.generate(5, (_) => GlobalKey());
  final List<GlobalKey> _jumpChipKeys = List.generate(5, (_) => GlobalKey());
  int _scrollGenerationCounter = 0;
  int? _activeProgrammaticScrollGeneration;
  int _activeJumpIndex = 0;
  _ConfirmationPrayerTab _selectedPrayer = _ConfirmationPrayerTab.discernment;
  String _selectedGiftId = ConfirmationGuideData.sevenGifts.first.id;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_syncActiveJumpOnScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_syncActiveJumpOnScroll);
    _scrollController.dispose();
    super.dispose();
  }

  ConfirmationSpiritGift get _selectedGift =>
      ConfirmationGuideData.sevenGifts.firstWhere(
        (g) => g.id == _selectedGiftId,
        orElse: () => ConfirmationGuideData.sevenGifts.first,
      );

  Duration _motionDuration(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 320);
  }

  void _ensureJumpChipVisible(int index) {
    final chipCtx = _jumpChipKeys[index].currentContext;
    if (chipCtx == null) return;
    Scrollable.ensureVisible(
      chipCtx,
      duration: _motionDuration(context),
      curve: Curves.easeOutCubic,
      alignment: 0.5,
    );
  }

  void _syncActiveJumpOnScroll() {
    if (!mounted ||
        _activeProgrammaticScrollGeneration != null ||
        !_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    int nextIndex = 0;

    if (position.maxScrollExtent > 0 &&
        position.pixels >= position.maxScrollExtent - 16) {
      nextIndex = _sectionKeys.length - 1;
    } else {
      final viewportBox =
          _scrollViewportKey.currentContext?.findRenderObject() as RenderBox?;
      if (viewportBox == null || !viewportBox.attached) return;
      final viewportTop = viewportBox.localToGlobal(Offset.zero).dy;
      const double thresholdOffset = 72;

      for (var i = 0; i < _sectionKeys.length; i++) {
        final box =
            _sectionKeys[i].currentContext?.findRenderObject() as RenderBox?;
        if (box == null || !box.attached) continue;
        final sectionTop = box.localToGlobal(Offset.zero).dy - viewportTop;
        if (sectionTop <= thresholdOffset) {
          nextIndex = i;
        }
      }
    }

    if (nextIndex != _activeJumpIndex) {
      setState(() => _activeJumpIndex = nextIndex);
      _ensureJumpChipVisible(nextIndex);
    }
  }

  Future<void> _scrollToSection(int index) async {
    final ctx = _sectionKeys[index].currentContext;
    if (ctx == null) return;

    final generation = ++_scrollGenerationCounter;
    final hadInFlightScroll = _activeProgrammaticScrollGeneration != null;
    _activeProgrammaticScrollGeneration = generation;

    setState(() => _activeJumpIndex = index);
    _ensureJumpChipVisible(index);

    try {
      // Cancel any prior in-flight animation before calling ensureVisible so an
      // early target == pixels return cannot leave an older animation running.
      if (hadInFlightScroll && _scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.pixels);
      }
      final duration = _motionDuration(context);
      if (index == 0 && _scrollController.hasClients) {
        if (duration == Duration.zero) {
          _scrollController.jumpTo(0.0);
        } else {
          await _scrollController.animateTo(
            0.0,
            duration: duration,
            curve: Curves.easeOutCubic,
          );
        }
      } else {
        await Scrollable.ensureVisible(
          ctx,
          duration: duration,
          curve: Curves.easeOutCubic,
          alignment: 0.02,
        );
      }
    } finally {
      if (_activeProgrammaticScrollGeneration == generation) {
        _activeProgrammaticScrollGeneration = null;
      }
    }
  }

  Future<void> _copyPrayer() async {
    final String text;
    switch (_selectedPrayer) {
      case _ConfirmationPrayerTab.discernment:
        text =
            'Prayer for Confirmation Discernment\n\n${ConfirmationGuideData.discernmentPrayer}';
      case _ConfirmationPrayerTab.comeHolySpirit:
        text =
            'Come, Holy Spirit\n\n${ConfirmationGuideData.comeHolySpiritPrayer}';
      case _ConfirmationPrayerTab.veniCreator:
        text =
            'Veni Creator Spiritus\n\n${ConfirmationGuideData.veniCreatorExcerpt}';
    }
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
    final crimson = isDark
        ? ConfirmationGuideColors.pentecostCrimsonDark
        : ConfirmationGuideColors.pentecostCrimsonLight;
    final goldText = isDark
        ? ConfirmationGuideColors.goldTextDark
        : ConfirmationGuideColors.goldTextLight;
    final goldBorder = AppThemeTokens.liturgicalGold;

    return Scaffold(
      appBar: AppBar(title: const Text('Confirmation Discernment')),
      body: SafeArea(
        child: Column(
          children: [
            // Sticky horizontal quick-jump strip across the 5 discernment parts
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  bottom: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.45,
                    ),
                  ),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) => MouseDragScrollConfiguration(
                  child: SingleChildScrollView(
                    key: const Key('confirmation_jump_bar'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: (constraints.maxWidth - 32).clamp(
                          0.0,
                          double.infinity,
                        ),
                      ),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < _jumpSections.length; i++) ...[
                              if (i > 0) const SizedBox(width: 8),
                              KeyedSubtree(
                                key: _jumpChipKeys[i],
                                child: ChoiceChip(
                                  key: Key(
                                    'confirmation_jump_${_jumpSections[i].id}',
                                  ),
                                  showCheckmark: false,
                                  visualDensity: const VisualDensity(
                                    horizontal: -1,
                                    vertical: -2,
                                  ),
                                  label: Text(_jumpSections[i].label),
                                  selected: _activeJumpIndex == i,
                                  selectedColor: crimson.withValues(
                                    alpha: isDark ? 0.25 : 0.14,
                                  ),
                                  side: BorderSide(
                                    color: _activeJumpIndex == i
                                        ? crimson.withValues(alpha: 0.55)
                                        : theme.colorScheme.outlineVariant
                                              .withValues(alpha: 0.45),
                                  ),
                                  onSelected: (_) => _scrollToSection(i),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Five-part numbered pilgrimage scroll (full-width scroll viewport so
            // desktop scrollbars dock to the window edge and gutters scroll cleanly)
            Expanded(
              key: _scrollViewportKey,
              child: SingleChildScrollView(
                key: const Key('confirmation_hub_scroll'),
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // PART 1: What Is the Sacrament of Confirmation?
                        KeyedSubtree(
                          key: _sectionKeys[0],
                          child: _buildChapterHeader(
                            theme,
                            number: '1',
                            eyebrow: 'THE SACRAMENT',
                            title: 'What Is Confirmation?',
                            crimson: crimson,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ConfirmationSacramentSection(
                          crimson: crimson,
                          goldText: goldText,
                          goldBorder: goldBorder,
                          confirmationPatristicCount:
                              widget.confirmationPatristicCount,
                          holySpiritPassageCount: widget.holySpiritPassageCount,
                          onOpenQuoteReader: widget.onOpenQuoteReader,
                          onOpenBibleLink: widget.onOpenBibleLink,
                          onOpenLibraryLink: widget.onOpenLibraryLink,
                        ),
                        const SizedBox(height: 24),

                        // PART 2: Prayer for Confirmation Discernment
                        KeyedSubtree(
                          key: _sectionKeys[1],
                          child: _buildChapterHeader(
                            theme,
                            number: '2',
                            eyebrow: 'PAUSE & PRAY',
                            title: 'Prayer for Confirmation Discernment',
                            crimson: crimson,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildPrayerSection(theme, isDark, crimson, goldBorder),
                        const SizedBox(height: 24),

                        // PART 3: Faith & Reason (3-Step Catholic Apologetics)
                        KeyedSubtree(
                          key: _sectionKeys[2],
                          child: _buildChapterHeader(
                            theme,
                            number: '3',
                            eyebrow: 'FAITH & REASON · 3-STEP CASE',
                            title: 'Why Believe? (God, Christ & Church)',
                            crimson: crimson,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ConfirmationGodArgumentsCard(
                          crimson: crimson,
                          goldText: goldText,
                          goldBorder: goldBorder,
                          onOpenLibraryLink: widget.onOpenLibraryLink,
                          onOpenBibleLink: widget.onOpenBibleLink,
                          onOpenSaintById: widget.onOpenSaintById,
                        ),
                        const SizedBox(height: 24),

                        // PART 4: The Gifts of Confirmation
                        KeyedSubtree(
                          key: _sectionKeys[3],
                          child: _buildChapterHeader(
                            theme,
                            number: '4',
                            eyebrow: 'ISAIAH 11:2–3',
                            title: 'The Gifts of Confirmation',
                            crimson: crimson,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildSevenGiftsSection(
                          theme,
                          isDark,
                          crimson,
                          goldBorder,
                        ),
                        const SizedBox(height: 24),

                        // PART 5: Selecting a Patron Saint
                        KeyedSubtree(
                          key: _sectionKeys[4],
                          child: _buildChapterHeader(
                            theme,
                            number: '5',
                            eyebrow: 'YOUR HEAVENLY ALLY',
                            title: 'Selecting a Patron Saint',
                            crimson: crimson,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildPatronSaintSection(
                          theme,
                          isDark,
                          crimson,
                          goldText,
                          goldBorder,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChapterHeader(
    ThemeData theme, {
    required String number,
    required String eyebrow,
    required String title,
    required Color crimson,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    return Semantics(
      header: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: crimson, shape: BoxShape.circle),
            child: Text(
              number,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.black : Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: crimson,
                  ),
                ),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrayerSection(
    ThemeData theme,
    bool isDark,
    Color crimson,
    Color goldBorder,
  ) {
    final String prayerText;
    switch (_selectedPrayer) {
      case _ConfirmationPrayerTab.discernment:
        prayerText = ConfirmationGuideData.discernmentPrayer;
      case _ConfirmationPrayerTab.comeHolySpirit:
        prayerText = ConfirmationGuideData.comeHolySpiritPrayer;
      case _ConfirmationPrayerTab.veniCreator:
        prayerText = ConfirmationGuideData.veniCreatorExcerpt;
    }

    return Container(
      key: const Key('confirmation_prayer_card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark
            ? theme.colorScheme.surfaceContainerLow
            : ConfirmationGuideColors.parchmentLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: goldBorder.withValues(alpha: isDark ? 0.28 : 0.42),
        ),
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
                  'Invite the Holy Spirit before deciding',
                  style: theme.textTheme.titleSmall?.copyWith(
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
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                key: const Key('confirmation_prayer_discernment_chip'),
                showCheckmark: false,
                visualDensity: const VisualDensity(
                  horizontal: -1,
                  vertical: -2,
                ),
                label: const Text('Discernment Prayer'),
                selected: _selectedPrayer == _ConfirmationPrayerTab.discernment,
                selectedColor: crimson.withValues(alpha: isDark ? 0.25 : 0.14),
                side: BorderSide(
                  color: _selectedPrayer == _ConfirmationPrayerTab.discernment
                      ? crimson.withValues(alpha: 0.55)
                      : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
                onSelected: (_) => setState(
                  () => _selectedPrayer = _ConfirmationPrayerTab.discernment,
                ),
              ),
              ChoiceChip(
                key: const Key('confirmation_prayer_come_spirit_chip'),
                showCheckmark: false,
                visualDensity: const VisualDensity(
                  horizontal: -1,
                  vertical: -2,
                ),
                label: const Text('Come, Holy Spirit'),
                selected:
                    _selectedPrayer == _ConfirmationPrayerTab.comeHolySpirit,
                selectedColor: crimson.withValues(alpha: isDark ? 0.25 : 0.14),
                side: BorderSide(
                  color:
                      _selectedPrayer == _ConfirmationPrayerTab.comeHolySpirit
                      ? crimson.withValues(alpha: 0.55)
                      : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
                onSelected: (_) => setState(
                  () => _selectedPrayer = _ConfirmationPrayerTab.comeHolySpirit,
                ),
              ),
              ChoiceChip(
                key: const Key('confirmation_veni_creator_toggle'),
                showCheckmark: false,
                visualDensity: const VisualDensity(
                  horizontal: -1,
                  vertical: -2,
                ),
                label: const Text('Veni Creator Spiritus'),
                selected: _selectedPrayer == _ConfirmationPrayerTab.veniCreator,
                selectedColor: crimson.withValues(alpha: isDark ? 0.25 : 0.14),
                side: BorderSide(
                  color: _selectedPrayer == _ConfirmationPrayerTab.veniCreator
                      ? crimson.withValues(alpha: 0.55)
                      : theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
                onSelected: (_) => setState(
                  () => _selectedPrayer = _ConfirmationPrayerTab.veniCreator,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            prayerText,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontStyle: FontStyle.italic,
              height: 1.55,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSevenGiftsSection(
    ThemeData theme,
    bool isDark,
    Color crimson,
    Color goldBorder,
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
            Text(
              'Tap a gift to meditate on how the Holy Spirit strengthens your soul.',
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
                  color: goldBorder.withValues(alpha: isDark ? 0.28 : 0.35),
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

  Widget _buildPatronSaintSection(
    ThemeData theme,
    bool isDark,
    Color crimson,
    Color goldText,
    Color goldBorder,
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
            Text(
              ConfirmationGuideData.introWhyPatronSaint,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface,
                height: 1.48,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Discover a patron from ${widget.saintCount > 0 ? widget.saintCount : 223} saints through a two-part discernment journey:',
              style: theme.textTheme.bodySmall?.copyWith(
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
                  color: goldBorder.withValues(alpha: isDark ? 0.14 : 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: goldBorder.withValues(alpha: 0.55)),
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
                                  color: goldText,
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
}
