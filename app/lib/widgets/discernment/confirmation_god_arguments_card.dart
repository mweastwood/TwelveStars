import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/discernment/confirmation_guide_data.dart';
import 'package:twelve_stars/logic/thematic_models.dart';

class _StageMeta {
  final ConfirmationApologeticStage stage;
  final int stepNumber;
  final String shortTitle;
  final String fullTitle;
  final String intro;
  final String defaultCalloutHeading;
  final IconData calloutIcon;
  final String scriptureHeading;
  final ConfirmationApologeticStage? nextStage;
  final String? nextButtonLabel;

  const _StageMeta({
    required this.stage,
    required this.stepNumber,
    required this.shortTitle,
    required this.fullTitle,
    required this.intro,
    required this.defaultCalloutHeading,
    required this.calloutIcon,
    required this.scriptureHeading,
    this.nextStage,
    this.nextButtonLabel,
  });
}

/// Section 3 of the Confirmation Discernment Hub: a 3-step Catholic apologetic
/// progression ("Faith & Reason"):
/// 1. Does God Exist? (8 voices / 15 classic arguments)
/// 2. Why Is Christianity True? (Josephus & Tacitus, Dead Sea Scrolls,
///    Resurrection, Trilemma, Cross, and conversion of the Roman Empire)
/// 3. Why the Catholic Church? (Peter & the Keys, Apostolic Succession,
///    Four Marks, Real Presence, Scripture & Tradition, Biblical Canon, and
///    Documented Miracles: Fatima, Lourdes, Lanciano, St. Padre Pio)
class ConfirmationGodArgumentsCard extends StatefulWidget {
  final Color crimson;
  final Color goldText;
  final Color goldBorder;
  final ValueChanged<ConfirmationLibraryLink> onOpenLibraryLink;
  final ValueChanged<BiblePassageLink> onOpenBibleLink;
  final ValueChanged<String>? onOpenSaintById;

  const ConfirmationGodArgumentsCard({
    super.key,
    required this.crimson,
    required this.goldText,
    required this.goldBorder,
    required this.onOpenLibraryLink,
    required this.onOpenBibleLink,
    this.onOpenSaintById,
  });

  @override
  State<ConfirmationGodArgumentsCard> createState() =>
      _ConfirmationGodArgumentsCardState();
}

class _ConfirmationGodArgumentsCardState
    extends State<ConfirmationGodArgumentsCard> {
  static const List<_StageMeta> _stages = [
    _StageMeta(
      stage: ConfirmationApologeticStage.godExists,
      stepNumber: 1,
      shortTitle: 'God Exists?',
      fullTitle: 'Does God Exist?',
      intro:
          'Primary texts from Church Fathers, Doctors, Vatican I, and '
          'modern thinkers on knowing God through reason:',
      defaultCalloutHeading: 'WHAT WE LEARN ABOUT GOD',
      calloutIcon: Icons.lightbulb_outline_rounded,
      scriptureHeading: 'SCRIPTURE ON CREATION’S WITNESS',
      nextStage: ConfirmationApologeticStage.whyChristianity,
      nextButtonLabel: 'Next · Step 2: Why Christianity?',
    ),
    _StageMeta(
      stage: ConfirmationApologeticStage.whyChristianity,
      stepNumber: 2,
      shortTitle: 'Why Christ?',
      fullTitle: 'Why Is Christianity True?',
      intro:
          '1st-century historians, Qumran manuscripts, apostolic creeds, and '
          'patristic witnesses to Jesus Christ:',
      defaultCalloutHeading: 'HISTORICAL & PATRISTIC WITNESS',
      calloutIcon: Icons.history_edu_outlined,
      scriptureHeading: 'SCRIPTURE ON CHRIST & PROPHECY',
      nextStage: ConfirmationApologeticStage.whyCatholicism,
      nextButtonLabel: 'Next · Step 3: Why Catholicism?',
    ),
    _StageMeta(
      stage: ConfirmationApologeticStage.whyCatholicism,
      stepNumber: 3,
      shortTitle: 'Why Catholic?',
      fullTitle: 'Why the Catholic Church?',
      intro:
          'Scripture, 1st–5th century Church Fathers, and documented modern '
          'miracles on Christ’s Church:',
      defaultCalloutHeading: 'EARLY CHURCH WITNESS',
      calloutIcon: Icons.account_balance_outlined,
      scriptureHeading: 'SCRIPTURE ON CHRIST’S CHURCH',
    ),
  ];

  final ScrollController _thinkerBarController = ScrollController();
  final Map<String, GlobalKey> _thinkerChipKeys = {
    for (final stage in ConfirmationApologeticStage.values)
      for (final g in ConfirmationGuideData.apologeticGroupsForStage(stage))
        g.id: GlobalKey(),
  };

  ConfirmationApologeticStage _selectedStage =
      ConfirmationApologeticStage.godExists;

  final Map<ConfirmationApologeticStage, String> _selectedGroupIdByStage = {
    for (final stage in ConfirmationApologeticStage.values)
      stage: ConfirmationGuideData.apologeticGroupsForStage(stage).first.id,
  };

  final Map<ConfirmationApologeticStage, int> _selectedArgIndexByStage = {
    for (final stage in ConfirmationApologeticStage.values) stage: 0,
  };

  @override
  void dispose() {
    _thinkerBarController.dispose();
    super.dispose();
  }

  _StageMeta get _activeStageMeta =>
      _stages.firstWhere((s) => s.stage == _selectedStage);

  List<GodThinkerGroup> get _activeGroups =>
      ConfirmationGuideData.apologeticGroupsForStage(_selectedStage);

  GodThinkerGroup get _selectedThinker {
    final groups = _activeGroups;
    final selectedId = _selectedGroupIdByStage[_selectedStage];
    return groups.firstWhere(
      (g) => g.id == selectedId,
      orElse: () => groups.first,
    );
  }

  Duration _motionDuration(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 260);
  }

  void _selectStage(
    ConfirmationApologeticStage stage, {
    bool scrollCardTopIntoView = false,
  }) {
    if (_selectedStage == stage) return;
    setState(() {
      _selectedStage = stage;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _selectedStage != stage) return;
      final selectedId = _selectedGroupIdByStage[stage];
      final firstId = ConfirmationGuideData.apologeticGroupsForStage(
        stage,
      ).first.id;
      if (_thinkerBarController.hasClients) {
        if (selectedId == firstId) {
          _thinkerBarController.jumpTo(0.0);
        } else if (selectedId != null) {
          _ensureChipVisible(selectedId, animate: false);
        }
      }
      if (scrollCardTopIntoView) {
        final scrollable = Scrollable.maybeOf(context);
        final renderObject = context.findRenderObject();
        if (scrollable != null &&
            renderObject != null &&
            renderObject.attached) {
          scrollable.position.ensureVisible(
            renderObject,
            alignment: 0.0,
            duration: _motionDuration(context),
            curve: Curves.easeOutCubic,
          );
        }
      }
    });
  }

  void _selectThinker(String thinkerId) {
    if (_selectedGroupIdByStage[_selectedStage] == thinkerId) {
      _ensureChipVisible(thinkerId, animate: true);
      return;
    }
    setState(() {
      _selectedGroupIdByStage[_selectedStage] = thinkerId;
      _selectedArgIndexByStage[_selectedStage] = 0;
    });
    _ensureChipVisible(thinkerId, animate: true);
  }

  void _ensureChipVisible(String thinkerId, {required bool animate}) {
    final chipCtx = _thinkerChipKeys[thinkerId]?.currentContext;
    if (chipCtx == null) return;
    final scrollable = Scrollable.maybeOf(chipCtx);
    final renderObject = chipCtx.findRenderObject();
    if (scrollable == null || renderObject == null || !renderObject.attached) {
      return;
    }
    scrollable.position.ensureVisible(
      renderObject,
      alignment: 0.5,
      duration: animate ? _motionDuration(context) : Duration.zero,
      curve: Curves.easeOutCubic,
    );
  }

  String _calloutHeadingFor(GodThinkerGroup thinker) {
    if (_selectedStage == ConfirmationApologeticStage.whyCatholicism &&
        thinker.id == 'miracles_and_signs') {
      return 'CHURCH DISCERNMENT & WITNESS';
    }
    return _activeStageMeta.defaultCalloutHeading;
  }

  IconData _calloutIconFor(GodThinkerGroup thinker) {
    if (_selectedStage == ConfirmationApologeticStage.whyCatholicism &&
        thinker.id == 'miracles_and_signs') {
      return Icons.auto_awesome_outlined;
    }
    return _activeStageMeta.calloutIcon;
  }

  Widget _buildStepLadder(ThemeData theme, bool isDark) {
    final activeIdx = _stages.indexWhere((s) => s.stage == _selectedStage);
    final railBg = isDark
        ? theme.colorScheme.surface
        : ConfirmationGuideColors.parchmentLight;

    return Container(
      key: const Key('confirmation_apologetics_step_ladder'),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: railBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.goldBorder.withValues(alpha: isDark ? 0.28 : 0.42),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _stages.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: _buildStepSegment(
                theme: theme,
                isDark: isDark,
                meta: _stages[i],
                isActive: i == activeIdx,
                isCompleted: i < activeIdx,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStepSegment({
    required ThemeData theme,
    required bool isDark,
    required _StageMeta meta,
    required bool isActive,
    required bool isCompleted,
  }) {
    final activeFill = widget.crimson.withValues(alpha: isDark ? 0.15 : 0.12);
    final activeBorder = widget.crimson.withValues(alpha: isDark ? 0.65 : 0.50);
    // High-contrast rose ink over dark tinted activeFill (>= 7:1 WCAG AA).
    final activeStepInk = isDark ? const Color(0xFFF3A6A9) : widget.crimson;
    final badgeBg = isActive
        ? widget.crimson
        : isCompleted
        ? widget.goldBorder.withValues(alpha: isDark ? 0.30 : 0.22)
        : theme.colorScheme.surfaceContainerHighest;
    final badgeFg = isActive
        ? (isDark ? Colors.black : Colors.white)
        : isCompleted
        ? widget.goldText
        : theme.colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: isActive,
      excludeSemantics: true,
      label: isCompleted
          ? 'Step ${meta.stepNumber} (completed): ${meta.fullTitle}'
          : 'Step ${meta.stepNumber}: ${meta.fullTitle}',
      child: Material(
        color: isActive ? activeFill : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isActive ? activeBorder : Colors.transparent,
            width: 1.2,
          ),
        ),
        child: InkWell(
          key: Key('confirmation_apologetics_step_${meta.stage.name}'),
          borderRadius: BorderRadius.circular(12),
          onTap: () => _selectStage(meta.stage),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 18,
                        height: 18,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: badgeBg,
                          shape: BoxShape.circle,
                        ),
                        child: isCompleted
                            ? Icon(
                                Icons.check_rounded,
                                size: 12,
                                color: badgeFg,
                              )
                            : Text(
                                '${meta.stepNumber}',
                                textScaler: MediaQuery.textScalerOf(
                                  context,
                                ).clamp(maxScaleFactor: 1.1),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: badgeFg,
                                  height: 1.0,
                                ),
                              ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'STEP ${meta.stepNumber}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textScaler: MediaQuery.textScalerOf(
                            context,
                          ).clamp(maxScaleFactor: 1.25),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: isActive
                                ? activeStepInk
                                : isCompleted
                                ? widget.goldText
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    meta.shortTitle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 1.35),
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                      height: 1.15,
                      color: isActive
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final meta = _activeStageMeta;
    final groups = _activeGroups;
    final thinker = _selectedThinker;
    final rawIdx = _selectedArgIndexByStage[_selectedStage] ?? 0;
    final safeIdx = rawIdx.clamp(0, thinker.arguments.length - 1);
    final argument = thinker.arguments[safeIdx];
    final stageBibleLinks = ConfirmationGuideData.apologeticBibleLinksForStage(
      _selectedStage,
    );

    final parchmentBg = isDark
        ? theme.colorScheme.surface
        : ConfirmationGuideColors.parchmentLight;
    final lessonBg = isDark
        ? ConfirmationGuideColors.warmGoldCardDark
        : ConfirmationGuideColors.warmGoldCardLight;

    return Card(
      key: const Key('confirmation_god_arguments_card'),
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
            // 3-step apologetic progression ladder
            IntrinsicHeight(child: _buildStepLadder(theme, isDark)),
            const SizedBox(height: 14),

            // Stage title + intro
            Text(
              'Step ${meta.stepNumber}: ${meta.fullTitle}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              meta.intro,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),

            // Single-row horizontal carousel of voices/pillars (48dp touch targets)
            SingleChildScrollView(
              key: const Key('confirmation_god_thinker_bar'),
              controller: _thinkerBarController,
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < groups.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    KeyedSubtree(
                      key: _thinkerChipKeys[groups[i].id],
                      child: ChoiceChip(
                        key: Key('confirmation_god_thinker_${groups[i].id}'),
                        showCheckmark: false,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        avatar: Icon(
                          groups[i].icon,
                          size: 16,
                          color: groups[i].id == thinker.id
                              ? widget.crimson
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        label: Text(groups[i].tabLabel),
                        selected: groups[i].id == thinker.id,
                        selectedColor: widget.crimson.withValues(
                          alpha: isDark ? 0.25 : 0.14,
                        ),
                        side: BorderSide(
                          color: groups[i].id == thinker.id
                              ? widget.crimson.withValues(alpha: 0.55)
                              : theme.colorScheme.outlineVariant.withValues(
                                  alpha: 0.5,
                                ),
                        ),
                        onSelected: (_) => _selectThinker(groups[i].id),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Sub-argument pills (Aquinas's Five Ways, Chesterton, or 4 Miracles)
            if (thinker.arguments.length > 1) ...[
              const SizedBox(height: 10),
              Text(
                thinker.subArgumentsHeading ?? 'ARGUMENTS',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: widget.goldText,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (var i = 0; i < thinker.arguments.length; i++)
                    ChoiceChip(
                      key: Key(
                        'confirmation_god_way_${thinker.arguments[i].id}',
                      ),
                      showCheckmark: false,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      visualDensity: const VisualDensity(
                        horizontal: -1,
                        vertical: -1,
                      ),
                      label: Text(thinker.arguments[i].shortLabel),
                      selected: i == safeIdx,
                      selectedColor: widget.goldBorder.withValues(
                        alpha: isDark ? 0.22 : 0.18,
                      ),
                      side: BorderSide(
                        color: i == safeIdx
                            ? widget.goldBorder.withValues(alpha: 0.7)
                            : theme.colorScheme.outlineVariant.withValues(
                                alpha: 0.45,
                              ),
                      ),
                      onSelected: (_) {
                        setState(() {
                          _selectedArgIndexByStage[_selectedStage] = i;
                        });
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),

            // Active argument detail panel
            Container(
              key: const Key('confirmation_god_argument_detail'),
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: parchmentBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: widget.goldBorder.withValues(
                    alpha: isDark ? 0.30 : 0.42,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${thinker.author} · ${argument.workTitle ?? thinker.workTitle}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (argument.question != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      argument.question!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w700,
                        color: widget.crimson,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    argument.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  if (argument.primaryQuote != null) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      key: Key('confirmation_primary_quote_${argument.id}'),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        decoration: BoxDecoration(
                          color: isDark
                              ? theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.45)
                              : theme.colorScheme.surface,
                          border: BorderDirectional(
                            start: BorderSide(color: widget.crimson, width: 3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              argument.primaryQuote!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontStyle: FontStyle.italic,
                                height: 1.5,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            if (argument.primaryQuoteAttribution != null) ...[
                              const SizedBox(height: 6),
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: Text(
                                  '— ${argument.primaryQuoteAttribution!}',
                                  textAlign: TextAlign.end,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    argument.summary,
                    style: theme.textTheme.bodySmall?.copyWith(
                      height: 1.45,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Gilded takeaway / historical & patristic witness callout
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: lessonBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: widget.goldBorder.withValues(
                          alpha: isDark ? 0.35 : 0.45,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _calloutIconFor(thinker),
                              size: 15,
                              color: widget.goldText,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _calloutHeadingFor(thinker),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.9,
                                  color: widget.goldText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          argument.whatWeLearn,
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.45,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Action row: optional Scripture chip, optional Saint sheet,
                  // and direct Library deep-link (wraps cleanly at 320px/2.0x)
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (argument.bibleLink != null)
                          ActionChip(
                            key: Key(
                              'confirmation_apologetics_entry_bible_${argument.id}',
                            ),
                            avatar: Icon(
                              Icons.menu_book_rounded,
                              size: 15,
                              color: widget.crimson,
                            ),
                            label: Text(
                              argument.bibleLabel ?? 'Read Scripture',
                            ),
                            onPressed: () =>
                                widget.onOpenBibleLink(argument.bibleLink!),
                          ),
                        if (argument.saintId != null &&
                            widget.onOpenSaintById != null)
                          ActionChip(
                            key: Key(
                              'confirmation_apologetics_saint_${argument.id}',
                            ),
                            avatar: Icon(
                              Icons.person_outline_rounded,
                              size: 15,
                              color: widget.goldText,
                            ),
                            label: Text(
                              argument.saintActionLabel ?? 'View Saint',
                            ),
                            onPressed: () =>
                                widget.onOpenSaintById!(argument.saintId!),
                          ),
                        Tooltip(
                          message: argument.libraryLink.subtitle,
                          child: TextButton.icon(
                            key: Key('confirmation_god_read_${argument.id}'),
                            onPressed: () =>
                                widget.onOpenLibraryLink(argument.libraryLink),
                            icon: const Icon(
                              Icons.auto_stories_outlined,
                              size: 17,
                            ),
                            label: Text(argument.libraryLink.label),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),
            Text(
              meta.scriptureHeading,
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
                for (final item in stageBibleLinks)
                  ActionChip(
                    key: Key('confirmation_god_bible_${item.id}'),
                    avatar: Icon(
                      Icons.menu_book_rounded,
                      size: 15,
                      color: widget.crimson,
                    ),
                    label: Text(item.label),
                    onPressed: () => widget.onOpenBibleLink(item.link),
                  ),
              ],
            ),

            // Progression CTA to the next step (Steps 1 & 2) or Step 3 badge
            const SizedBox(height: 14),
            if (meta.nextStage != null && meta.nextButtonLabel != null)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: const Key('confirmation_apologetics_next_step'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: widget.crimson,
                    side: BorderSide(
                      color: widget.crimson.withValues(alpha: 0.50),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => _selectStage(
                    meta.nextStage!,
                    scrollCardTopIntoView: true,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          meta.nextButtonLabel!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_rounded, size: 17),
                    ],
                  ),
                ),
              )
            else
              Container(
                key: const Key('confirmation_apologetics_complete_banner'),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: lessonBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: widget.goldBorder.withValues(
                      alpha: isDark ? 0.30 : 0.42,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: 16,
                      color: widget.goldText,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Step 3 of 3 · From God’s existence to Christ and His Church',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
