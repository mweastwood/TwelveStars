import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/conscience/examination_models.dart';
import 'package:twelve_stars/logic/thematic_models.dart';

/// Interactive section-by-section Examination of Conscience view.
///
/// Asks each reflective question, lets the penitent record "No" or "Confess",
/// adjust an approximate count, add an optional private note, add custom sins,
/// and proceed smoothly into the Guided Confession walkthrough.
class ExaminationQuestionsView extends StatefulWidget {
  final ExaminationGuide guide;
  final ExaminationDraft draft;
  final int initialSectionIndex;
  final ValueChanged<int>? onSectionChanged;
  final VoidCallback onBackToHub;
  final VoidCallback onOpenConfessionGuide;
  final ValueChanged<BiblePassageLink> onOpenBibleLink;
  final void Function(String questionId, ExaminationResponseStatus status)
  onSetResponseStatus;
  final void Function(String questionId, int delta) onAdjustResponseCount;
  final void Function(String questionId, String note) onSetResponseNote;
  final void Function(String text, int count) onAddCustomItem;
  final ValueChanged<String> onRemoveCustomItem;

  const ExaminationQuestionsView({
    super.key,
    required this.guide,
    required this.draft,
    this.initialSectionIndex = 0,
    this.onSectionChanged,
    required this.onBackToHub,
    required this.onOpenConfessionGuide,
    required this.onOpenBibleLink,
    required this.onSetResponseStatus,
    required this.onAdjustResponseCount,
    required this.onSetResponseNote,
    required this.onAddCustomItem,
    required this.onRemoveCustomItem,
  });

  @override
  State<ExaminationQuestionsView> createState() =>
      _ExaminationQuestionsViewState();
}

class _ExaminationQuestionsViewState extends State<ExaminationQuestionsView> {
  late int _sectionIndex;
  final ScrollController _scrollController = ScrollController();
  final Map<String, TextEditingController> _noteControllers = {};
  final TextEditingController _customItemController = TextEditingController();

  static const Color _penitentialVioletLight = Color(0xFF5B3A7A);
  static const Color _penitentialVioletDark = Color(0xFFB99EE0);

  @override
  void initState() {
    super.initState();
    _sectionIndex = widget.initialSectionIndex.clamp(
      0,
      widget.guide.sections.length - 1,
    );
  }

  @override
  void didUpdateWidget(covariant ExaminationQuestionsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.guide.id != widget.guide.id) {
      _sectionIndex = widget.initialSectionIndex.clamp(
        0,
        widget.guide.sections.length - 1,
      );
      _scrollToTop();
    } else if (_sectionIndex >= widget.guide.sections.length) {
      _sectionIndex = widget.guide.sections.length - 1;
    }

    // Keep note controllers in sync if draft was externally cleared/reset.
    for (final entry in _noteControllers.entries) {
      final persistedNote = widget.draft.responses[entry.key]?.note ?? '';
      if (entry.value.text != persistedNote) {
        entry.value.value = TextEditingValue(
          text: persistedNote,
          selection: TextSelection.collapsed(offset: persistedNote.length),
        );
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _customItemController.dispose();
    for (final controller in _noteControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerForQuestion(String questionId) {
    return _noteControllers.putIfAbsent(questionId, () {
      final initial = widget.draft.responses[questionId]?.note ?? '';
      return TextEditingController(text: initial);
    });
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _goToSection(int index) {
    if (index < 0 || index >= widget.guide.sections.length) return;
    setState(() => _sectionIndex = index);
    widget.onSectionChanged?.call(index);
    _scrollToTop();
  }

  void _submitCustomItem() {
    final text = _customItemController.text.trim();
    if (text.isEmpty) return;
    widget.onAddCustomItem(text, 1);
    _customItemController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final violet = isDark ? _penitentialVioletDark : _penitentialVioletLight;
    final sections = widget.guide.sections;
    final section = sections[_sectionIndex];
    final markedTotal = widget.draft.totalMarkedCount;
    final isLastSection = _sectionIndex == sections.length - 1;
    final progress = (_sectionIndex + 1) / sections.length;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('examination_back_to_hub_button'),
          tooltip: 'Back to Hub',
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onBackToHub,
        ),
        title: Text(
          widget.guide.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: IconButton(
              key: const Key('examination_top_confess_chip'),
              tooltip: markedTotal > 0
                  ? 'Open Confession Guide ($markedTotal marked)'
                  : 'Open Confession Guide',
              onPressed: widget.onOpenConfessionGuide,
              icon: Badge(
                isLabelVisible: markedTotal > 0,
                backgroundColor: violet,
                textColor: isDark ? Colors.black : Colors.white,
                label: Text('$markedTotal'),
                child: Icon(Icons.auto_stories_outlined, color: violet),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: progress,
              minHeight: 3,
              color: violet,
              backgroundColor: violet.withValues(alpha: 0.14),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Section ${_sectionIndex + 1} of ${sections.length}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (markedTotal > 0)
                      Text(
                        '$markedTotal marked to confess',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: violet,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  for (int idx = 0; idx < sections.length; idx++) ...[
                    if (idx > 0) const SizedBox(width: 8),
                    Builder(
                      builder: (context) {
                        final sec = sections[idx];
                        final selected = idx == _sectionIndex;
                        final secMarked = sec.questions.where((q) {
                          return widget
                                  .draft
                                  .responses[q.id]
                                  ?.isMarkedToConfess ??
                              false;
                        }).length;
                        final label = secMarked > 0
                            ? '${sec.title} ($secMarked)'
                            : sec.title;
                        return ChoiceChip(
                          key: Key('examination_section_pill_${sec.id}'),
                          showCheckmark: false,
                          label: Text(label),
                          selected: selected,
                          selectedColor: violet.withValues(
                            alpha: isDark ? 0.28 : 0.16,
                          ),
                          side: BorderSide(
                            color: selected
                                ? violet
                                : theme.colorScheme.outlineVariant,
                          ),
                          onSelected: (_) => _goToSection(idx),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final horizontalPad = ((constraints.maxWidth - 688) / 2)
                      .clamp(16.0, double.infinity);
                  return ListView(
                    controller: _scrollController,
                    padding: EdgeInsets.fromLTRB(
                      horizontalPad,
                      16,
                      horizontalPad,
                      24,
                    ),
                    children: [
                      _buildSectionHeader(theme, isDark, violet, section),
                      const SizedBox(height: 14),
                      for (final question in section.questions) ...[
                        _buildQuestionCard(theme, isDark, violet, question),
                        const SizedBox(height: 12),
                      ],
                      if (isLastSection) ...[
                        const SizedBox(height: 4),
                        _buildCustomItemsCard(theme, isDark, violet),
                      ],
                    ],
                  );
                },
              ),
            ),
            _buildBottomNavBar(
              theme,
              isDark,
              violet,
              isLastSection: isLastSection,
              markedTotal: markedTotal,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    ThemeData theme,
    bool isDark,
    Color violet,
    ExaminationSection section,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: violet.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: violet.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            section.subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          if (section.scriptureQuote != null) ...[
            const SizedBox(height: 10),
            Text(
              '“${section.scriptureQuote}”',
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
                color: theme.colorScheme.onSurface,
                height: 1.4,
              ),
            ),
          ],
          if (section.bibleLink != null) ...[
            const SizedBox(height: 6),
            InkWell(
              key: Key('examination_scripture_link_${section.id}'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => widget.onOpenBibleLink(section.bibleLink!),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.menu_book_rounded, size: 15, color: violet),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Read ${section.bibleLink!.citation} in Bible',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: violet,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuestionCard(
    ThemeData theme,
    bool isDark,
    Color violet,
    ExaminationQuestion question,
  ) {
    final response = widget.draft.responses[question.id];
    final status = response?.status ?? ExaminationResponseStatus.unanswered;
    final isClear = status == ExaminationResponseStatus.clear;
    final isConfess = status == ExaminationResponseStatus.confess;
    final count = response?.count ?? 1;

    return Card(
      key: Key('examination_question_${question.id}'),
      elevation: 0,
      margin: EdgeInsets.zero,
      color: isConfess
          ? violet.withValues(alpha: isDark ? 0.16 : 0.07)
          : theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isConfess
              ? violet.withValues(alpha: 0.6)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.55),
          width: isConfess ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              question.prompt,
              style: theme.textTheme.bodyLarge?.copyWith(
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (question.graveMatterHint) ...[
              const SizedBox(height: 6),
              Text(
                'Grave matter when done with full knowledge and deliberate consent',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: violet,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  key: Key('examination_clear_${question.id}'),
                  showCheckmark: false,
                  avatar: Icon(
                    isClear
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    size: 16,
                    color: isClear
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  label: const Text('No'),
                  selected: isClear,
                  selectedColor: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.55,
                  ),
                  onSelected: (_) {
                    widget.onSetResponseStatus(
                      question.id,
                      isClear
                          ? ExaminationResponseStatus.unanswered
                          : ExaminationResponseStatus.clear,
                    );
                  },
                ),
                ChoiceChip(
                  key: Key('examination_confess_${question.id}'),
                  showCheckmark: false,
                  avatar: Icon(
                    isConfess
                        ? Icons.bookmark_added_rounded
                        : Icons.bookmark_add_outlined,
                    size: 16,
                    color: isConfess
                        ? (isDark ? Colors.black : Colors.white)
                        : violet,
                  ),
                  label: Text(
                    'Confess',
                    style: TextStyle(
                      color: isConfess
                          ? (isDark ? Colors.black : Colors.white)
                          : violet,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  selected: isConfess,
                  selectedColor: violet,
                  side: BorderSide(color: violet.withValues(alpha: 0.55)),
                  onSelected: (_) {
                    widget.onSetResponseStatus(
                      question.id,
                      isConfess
                          ? ExaminationResponseStatus.unanswered
                          : ExaminationResponseStatus.confess,
                    );
                  },
                ),
              ],
            ),
            if (isConfess) ...[
              const SizedBox(height: 12),
              Divider(height: 1, color: violet.withValues(alpha: 0.2)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Approximate count:',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: Key('examination_dec_${question.id}'),
                        tooltip: 'Decrease count',
                        visualDensity: VisualDensity.compact,
                        onPressed: count > 1
                            ? () =>
                                  widget.onAdjustResponseCount(question.id, -1)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                      ),
                      Text(
                        '$count×',
                        key: Key('examination_count_${question.id}'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: violet,
                        ),
                      ),
                      IconButton(
                        key: Key('examination_inc_${question.id}'),
                        tooltip: 'Increase count',
                        visualDensity: VisualDensity.compact,
                        onPressed: count < 99
                            ? () => widget.onAdjustResponseCount(question.id, 1)
                            : null,
                        icon: const Icon(Icons.add_circle_outline, size: 20),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                key: Key('examination_note_${question.id}'),
                controller: _controllerForQuestion(question.id),
                minLines: 1,
                maxLines: 3,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Optional private note for confession…',
                  filled: true,
                  fillColor: theme.colorScheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (value) =>
                    widget.onSetResponseNote(question.id, value),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCustomItemsCard(ThemeData theme, bool isDark, Color violet) {
    final customItems = widget.draft.customItems;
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
                Icon(Icons.note_add_outlined, color: violet, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Anything Else Weighing on Your Heart?',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Add any other sin or reflection not covered above.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (customItems.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final item in customItems)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(Icons.circle, size: 7, color: violet),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.text,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove item',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => widget.onRemoveCustomItem(item.id),
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (ctx, constraints) {
                final scale = MediaQuery.textScalerOf(ctx).scale(1.0);
                final stack = constraints.maxWidth < 290 || scale >= 1.5;
                final field = TextField(
                  key: const Key('examination_custom_item_field'),
                  controller: _customItemController,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submitCustomItem(),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Write a private note to confess…',
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
                final addButton = FilledButton(
                  key: const Key('examination_add_custom_item_button'),
                  onPressed: _submitCustomItem,
                  style: FilledButton.styleFrom(
                    backgroundColor: violet,
                    foregroundColor: isDark ? Colors.black : Colors.white,
                  ),
                  child: const Text('Add'),
                );
                if (stack) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [field, const SizedBox(height: 8), addButton],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: field),
                    const SizedBox(width: 8),
                    addButton,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavBar(
    ThemeData theme,
    bool isDark,
    Color violet, {
    required bool isLastSection,
    required int markedTotal,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: 8,
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  key: const Key('examination_prev_section_button'),
                  onPressed: _sectionIndex > 0
                      ? () => _goToSection(_sectionIndex - 1)
                      : null,
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Previous'),
                ),
                FilledButton.icon(
                  key: const Key('examination_next_section_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: violet,
                    foregroundColor: isDark ? Colors.black : Colors.white,
                  ),
                  onPressed: isLastSection
                      ? widget.onOpenConfessionGuide
                      : () => _goToSection(_sectionIndex + 1),
                  icon: Icon(
                    isLastSection
                        ? Icons.auto_stories_rounded
                        : Icons.arrow_forward,
                    size: 18,
                  ),
                  label: Text(
                    isLastSection
                        ? (markedTotal > 0
                              ? 'Confession Guide ($markedTotal)'
                              : 'Confession Guide')
                        : 'Next Section',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
