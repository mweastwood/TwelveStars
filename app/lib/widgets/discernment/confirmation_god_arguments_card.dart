import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/discernment/confirmation_guide_data.dart';
import 'package:twelve_stars/logic/thematic_models.dart';

/// Section 3 of the Confirmation Discernment Hub: classic Catholic arguments
/// for the existence of God across 8 voices (St. Thomas Aquinas's Five Ways,
/// St. Anselm, St. Augustine, St. Bonaventure, St. Gregory of Nazianzus,
/// St. John Damascene, First Vatican Council's Dei Filius, and G. K.
/// Chesterton), each with a plain-English summary, what it reveals about God,
/// and a direct Library deep-link.
class ConfirmationGodArgumentsCard extends StatefulWidget {
  final Color crimson;
  final Color goldText;
  final Color goldBorder;
  final ValueChanged<ConfirmationLibraryLink> onOpenLibraryLink;
  final ValueChanged<BiblePassageLink> onOpenBibleLink;

  const ConfirmationGodArgumentsCard({
    super.key,
    required this.crimson,
    required this.goldText,
    required this.goldBorder,
    required this.onOpenLibraryLink,
    required this.onOpenBibleLink,
  });

  @override
  State<ConfirmationGodArgumentsCard> createState() =>
      _ConfirmationGodArgumentsCardState();
}

class _ConfirmationGodArgumentsCardState
    extends State<ConfirmationGodArgumentsCard> {
  final Map<String, GlobalKey> _thinkerChipKeys = {
    for (final t in ConfirmationGuideData.godExistenceThinkers)
      t.id: GlobalKey(),
  };
  String _selectedThinkerId =
      ConfirmationGuideData.godExistenceThinkers.first.id;
  int _selectedArgumentIndex = 0;

  GodThinkerGroup get _selectedThinker =>
      ConfirmationGuideData.godExistenceThinkers.firstWhere(
        (t) => t.id == _selectedThinkerId,
        orElse: () => ConfirmationGuideData.godExistenceThinkers.first,
      );

  void _selectThinker(String thinkerId) {
    setState(() {
      _selectedThinkerId = thinkerId;
      _selectedArgumentIndex = 0;
    });
    final chipCtx = _thinkerChipKeys[thinkerId]?.currentContext;
    if (chipCtx == null) return;
    final scrollable = Scrollable.maybeOf(chipCtx);
    final renderObject = chipCtx.findRenderObject();
    if (scrollable == null || renderObject == null || !renderObject.attached) {
      return;
    }
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 260);
    scrollable.position.ensureVisible(
      renderObject,
      alignment: 0.5,
      duration: duration,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final thinker = _selectedThinker;
    final safeIdx = _selectedArgumentIndex.clamp(
      0,
      thinker.arguments.length - 1,
    );
    final argument = thinker.arguments[safeIdx];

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
            Text(
              'Having honest questions before Confirmation is healthy — the '
              'Catholic tradition teaches that faith and reason never '
              'contradict. Explore classic arguments from Church Fathers, '
              'Doctors, Vatican I, and modern apologists — and what each '
              'reveals about God:',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),

            // Single-row horizontal carousel of 8 Catholic voices (48dp touch targets)
            SingleChildScrollView(
              key: const Key('confirmation_god_thinker_bar'),
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (
                    var i = 0;
                    i < ConfirmationGuideData.godExistenceThinkers.length;
                    i++
                  ) ...[
                    if (i > 0) const SizedBox(width: 8),
                    KeyedSubtree(
                      key:
                          _thinkerChipKeys[ConfirmationGuideData
                              .godExistenceThinkers[i]
                              .id],
                      child: ChoiceChip(
                        key: Key(
                          'confirmation_god_thinker_${ConfirmationGuideData.godExistenceThinkers[i].id}',
                        ),
                        showCheckmark: false,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        avatar: Icon(
                          ConfirmationGuideData.godExistenceThinkers[i].icon,
                          size: 16,
                          color:
                              ConfirmationGuideData
                                      .godExistenceThinkers[i]
                                      .id ==
                                  thinker.id
                              ? widget.crimson
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        label: Text(
                          ConfirmationGuideData
                              .godExistenceThinkers[i]
                              .tabLabel,
                        ),
                        selected:
                            ConfirmationGuideData.godExistenceThinkers[i].id ==
                            thinker.id,
                        selectedColor: widget.crimson.withValues(
                          alpha: isDark ? 0.25 : 0.14,
                        ),
                        side: BorderSide(
                          color:
                              ConfirmationGuideData
                                      .godExistenceThinkers[i]
                                      .id ==
                                  thinker.id
                              ? widget.crimson.withValues(alpha: 0.55)
                              : theme.colorScheme.outlineVariant.withValues(
                                  alpha: 0.5,
                                ),
                        ),
                        onSelected: (_) => _selectThinker(
                          ConfirmationGuideData.godExistenceThinkers[i].id,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Sub-argument pills (e.g., Aquinas's Five Ways or Chesterton's chapters)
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
                        setState(() => _selectedArgumentIndex = i);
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
                  const SizedBox(height: 4),
                  Text(
                    argument.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    argument.summary,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.48,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // "What we learn about God" gilded takeaway callout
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
                              Icons.lightbulb_outline_rounded,
                              size: 15,
                              color: widget.goldText,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'WHAT WE LEARN ABOUT GOD',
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
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Tooltip(
                      message: argument.libraryLink.subtitle,
                      child: TextButton.icon(
                        key: Key('confirmation_god_read_${argument.id}'),
                        onPressed: () =>
                            widget.onOpenLibraryLink(argument.libraryLink),
                        icon: const Icon(Icons.auto_stories_outlined, size: 17),
                        label: Text(argument.libraryLink.label),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),
            Text(
              'SCRIPTURE ON CREATION’S WITNESS',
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
                for (final item in ConfirmationGuideData.godExistenceBibleLinks)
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
          ],
        ),
      ),
    );
  }
}
