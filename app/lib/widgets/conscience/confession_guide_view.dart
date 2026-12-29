import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/conscience/examination_guide_data.dart';
import 'package:twelve_stars/logic/conscience/examination_models.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/theme/app_theme_tokens.dart';

/// Step-by-step confessional walkthrough designed for calm, high-contrast
/// reading while preparing for or making a confession.
///
/// Covers:
/// 1. Sign of the Cross & Greeting (personalized with time since last confession)
/// 2. Confessing Recorded Sins (interactive check-off checklist + closing line)
/// 3. Listening to Counsel & Recording Penance
/// 4. Praying the Act of Contrition (backed by Twelve Stars' multilingual prayer)
/// 5. Receiving Absolution & Dismissal
/// 6. Thanksgiving After Confession & One-Tap Erasure of Private Notes
class ConfessionGuideView extends StatefulWidget {
  final ExaminationDraft draft;
  final Prayer? actOfContritionPrayer;
  final PrayerLanguage initialLanguage;
  final VoidCallback onBackToHub;
  final VoidCallback onEditQuestions;
  final ValueChanged<String> onSelectTimeSince;
  final void Function(ResolvedConfessionItem item) onToggleItemConfessed;
  final void Function(String text, int count) onAddCustomItem;
  final ValueChanged<String> onRemoveCustomItem;
  final ValueChanged<String> onSetPenanceNote;
  final VoidCallback onCompleteAndErase;

  const ConfessionGuideView({
    super.key,
    required this.draft,
    this.actOfContritionPrayer,
    this.initialLanguage = PrayerLanguage.english,
    required this.onBackToHub,
    required this.onEditQuestions,
    required this.onSelectTimeSince,
    required this.onToggleItemConfessed,
    required this.onAddCustomItem,
    required this.onRemoveCustomItem,
    required this.onSetPenanceNote,
    required this.onCompleteAndErase,
  });

  @override
  State<ConfessionGuideView> createState() => _ConfessionGuideViewState();
}

class _ConfessionGuideViewState extends State<ConfessionGuideView> {
  late PrayerLanguage _selectedLanguage;
  bool _showTimePicker = false;
  bool _showAddItemField = false;
  late final TextEditingController _penanceController;
  final TextEditingController _quickAddController = TextEditingController();

  static const Color _penitentialVioletLight = Color(0xFF5B3A7A);
  static const Color _penitentialVioletDark = Color(0xFFB99EE0);
  static const Color _parchmentLight = Color(0xFFFBF8F1);

  @override
  void initState() {
    super.initState();
    _selectedLanguage = _resolveInitialLanguage();
    _penanceController = TextEditingController(text: widget.draft.penanceNote);
  }

  PrayerLanguage _resolveInitialLanguage() {
    final available = _availableLanguages();
    if (available.contains(widget.initialLanguage)) {
      return widget.initialLanguage;
    }
    if (available.contains(PrayerLanguage.english)) {
      return PrayerLanguage.english;
    }
    return available.isNotEmpty ? available.first : PrayerLanguage.english;
  }

  List<PrayerLanguage> _availableLanguages() {
    final prayer = widget.actOfContritionPrayer;
    if (prayer == null) {
      return const [PrayerLanguage.english];
    }
    final byLang = prayer.translations;
    final result = <PrayerLanguage>[];
    for (final lang in PrayerLanguage.values) {
      final translations = byLang[lang];
      if (translations != null &&
          translations.isNotEmpty &&
          translations.first.text.trim().isNotEmpty) {
        result.add(lang);
      }
    }
    return result.isEmpty ? const [PrayerLanguage.english] : result;
  }

  ({String title, String text}) _resolvedActOfContrition() {
    final prayer = widget.actOfContritionPrayer;
    if (prayer != null) {
      final list = prayer.translations[_selectedLanguage];
      if (list != null && list.isNotEmpty) {
        final translation = list.first;
        final rawText = translation.text.trim();
        if (rawText.isNotEmpty) {
          final amen = _selectedLanguage.amenText;
          final isCjk = _selectedLanguage == PrayerLanguage.traditionalChinese;
          final needsAmen =
              prayer.hasAmen &&
              !rawText.toLowerCase().endsWith(amen.toLowerCase()) &&
              !rawText.toLowerCase().endsWith('${amen.toLowerCase()}.') &&
              !rawText.endsWith('$amen。');
          final finalText = needsAmen
              ? (isCjk ? '$rawText$amen。' : '$rawText $amen.')
              : rawText;
          final title = translation.title.trim().isNotEmpty
              ? translation.title.trim()
              : ExaminationGuideData.fallbackActOfContritionTitle;
          return (title: title, text: finalText);
        }
      }
    }
    return (
      title: ExaminationGuideData.fallbackActOfContritionTitle,
      text: ExaminationGuideData.fallbackActOfContritionText,
    );
  }

  @override
  void didUpdateWidget(covariant ConfessionGuideView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.actOfContritionPrayer != widget.actOfContritionPrayer) {
      final available = _availableLanguages();
      if (!available.contains(_selectedLanguage)) {
        _selectedLanguage = _resolveInitialLanguage();
      }
    }
    if (widget.draft.penanceNote != _penanceController.text) {
      _penanceController.value = TextEditingValue(
        text: widget.draft.penanceNote,
        selection: TextSelection.collapsed(
          offset: widget.draft.penanceNote.length,
        ),
      );
    }
  }

  @override
  void dispose() {
    _penanceController.dispose();
    _quickAddController.dispose();
    super.dispose();
  }

  void _submitQuickItem() {
    final text = _quickAddController.text.trim();
    if (text.isEmpty) return;
    widget.onAddCustomItem(text, 1);
    _quickAddController.clear();
    setState(() => _showAddItemField = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final violet = isDark ? _penitentialVioletDark : _penitentialVioletLight;
    final gold = isDark
        ? const Color(0xFFE8C87A)
        : AppThemeTokens.liturgicalGold;
    final markedItems = ExaminationGuideData.resolveMarkedItems(widget.draft);
    final confessedCount = markedItems.where((i) => i.confessed).length;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('confession_guide_back_button'),
          tooltip: 'Back to Hub',
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onBackToHub,
        ),
        title: const Text('Confession Guide'),
        actions: [
          IconButton(
            key: const Key('confession_guide_edit_questions_button'),
            tooltip: 'Return to examination questions',
            icon: const Icon(Icons.edit_note_rounded),
            onPressed: widget.onEditQuestions,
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
                36,
              ),
              children: [
                _buildStep1Greeting(theme, isDark, violet),
                const SizedBox(height: 16),
                _buildStep2ConfessSins(
                  theme,
                  isDark,
                  violet,
                  markedItems: markedItems,
                  confessedCount: confessedCount,
                ),
                const SizedBox(height: 16),
                _buildStep3CounselAndPenance(theme, isDark, violet),
                const SizedBox(height: 16),
                _buildStep4ActOfContrition(theme, isDark, violet, gold),
                const SizedBox(height: 16),
                _buildStep5Absolution(theme, isDark, violet),
                const SizedBox(height: 16),
                _buildStep6AfterConfession(theme, isDark, violet, gold),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildStepCard(
    ThemeData theme,
    bool isDark,
    Color violet, {
    Key? key,
    required int stepNumber,
    required String title,
    required Widget child,
    Color? borderColor,
    Color? backgroundColor,
  }) {
    return Container(
      key: key,
      decoration: BoxDecoration(
        color: backgroundColor ?? theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color:
              borderColor ??
              theme.colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: violet.withValues(alpha: isDark ? 0.25 : 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'STEP $stepNumber',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: violet,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildSpeakerLine(
    ThemeData theme,
    bool isDark,
    Color accent, {
    required String speaker,
    required String text,
    bool italic = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.14 : 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            speaker,
            style: theme.textTheme.labelSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            text,
            style: theme.textTheme.bodyLarge?.copyWith(
              height: 1.5,
              fontStyle: italic ? FontStyle.italic : FontStyle.normal,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1Greeting(ThemeData theme, bool isDark, Color violet) {
    final greeting = ExaminationGuideData.buildOpeningGreeting(
      widget.draft.timeSinceConfession,
    );
    return _buildStepCard(
      theme,
      isDark,
      violet,
      key: const Key('confession_step_1_greeting'),
      stepNumber: 1,
      title: 'Enter & Greet the Priest',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kneel behind the screen or sit face-to-face. Begin with the Sign of the Cross:',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          _buildSpeakerLine(
            theme,
            isDark,
            violet,
            speaker: 'YOU SAY',
            text:
                'In the name of the Father, and of the Son, and of the Holy Spirit. Amen.\n\n$greeting',
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            key: const Key('confession_toggle_time_picker'),
            onPressed: () => setState(() => _showTimePicker = !_showTimePicker),
            icon: Icon(
              _showTimePicker
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.schedule_outlined,
              size: 18,
            ),
            label: Text(
              widget.draft.timeSinceConfession.isEmpty
                  ? 'Set time since last confession'
                  : 'Change time (${widget.draft.timeSinceConfession})',
            ),
          ),
          if (_showTimePicker) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in ExaminationGuideData.timeSincePresets)
                  ChoiceChip(
                    showCheckmark: false,
                    label: Text(preset),
                    selected: widget.draft.timeSinceConfession == preset,
                    selectedColor: violet.withValues(
                      alpha: isDark ? 0.28 : 0.16,
                    ),
                    onSelected: (selected) {
                      widget.onSelectTimeSince(selected ? preset : '');
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStep2ConfessSins(
    ThemeData theme,
    bool isDark,
    Color violet, {
    required List<ResolvedConfessionItem> markedItems,
    required int confessedCount,
  }) {
    return _buildStepCard(
      theme,
      isDark,
      violet,
      key: const Key('confession_step_2_sins'),
      stepNumber: 2,
      title: 'Confess Your Sins Clearly & Simply',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (markedItems.isEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.5,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No specific items marked from your examination yet.',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Confess all mortal sins in kind and approximate number, along with any venial sins weighing on your conscience. You can also return to the examination questions or add a private reminder below.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            Text(
              'Tap each item to check it off as you speak it aloud ($confessedCount of ${markedItems.length} confessed):',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            for (final item in markedItems) ...[
              _buildConfessionItemTile(theme, isDark, violet, item),
              const SizedBox(height: 8),
            ],
          ],
          const SizedBox(height: 6),
          if (!_showAddItemField)
            TextButton.icon(
              key: const Key('confession_quick_add_toggle'),
              onPressed: () => setState(() => _showAddItemField = true),
              icon: const Icon(Icons.add_circle_outline, size: 18),
              label: const Text('Add another item to confess'),
            )
          else ...[
            LayoutBuilder(
              builder: (ctx, constraints) {
                final scale = MediaQuery.textScalerOf(ctx).scale(1.0);
                final stack = constraints.maxWidth < 290 || scale >= 1.5;
                final field = TextField(
                  key: const Key('confession_quick_add_field'),
                  controller: _quickAddController,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submitQuickItem(),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Add a sin or note…',
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
                final submitBtn = FilledButton(
                  key: const Key('confession_quick_add_submit'),
                  style: FilledButton.styleFrom(
                    backgroundColor: violet,
                    foregroundColor: isDark ? Colors.black : Colors.white,
                  ),
                  onPressed: _submitQuickItem,
                  child: const Text('Add'),
                );
                if (stack) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [field, const SizedBox(height: 8), submitBtn],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: field),
                    const SizedBox(width: 8),
                    submitBtn,
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 10),
          _buildSpeakerLine(
            theme,
            isDark,
            violet,
            speaker: 'WHEN FINISHED, YOU SAY',
            text: ExaminationGuideData.closingConfessionLine,
          ),
        ],
      ),
    );
  }

  Widget _buildConfessionItemTile(
    ThemeData theme,
    bool isDark,
    Color violet,
    ResolvedConfessionItem item,
  ) {
    final textStyle = theme.textTheme.bodyMedium?.copyWith(
      height: 1.4,
      decoration: item.confessed ? TextDecoration.lineThrough : null,
      color: item.confessed
          ? theme.colorScheme.onSurfaceVariant
          : theme.colorScheme.onSurface,
    );

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: Key('confession_item_${item.id}'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => widget.onToggleItemConfessed(item),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: item.confessed
                  ? theme.colorScheme.outlineVariant.withValues(alpha: 0.4)
                  : violet.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  item.confessed
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  size: 20,
                  color: item.confessed
                      ? theme.colorScheme.onSurfaceVariant
                      : violet,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.sectionTitle.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: violet,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(item.statement, style: textStyle),
                    if (item.count > 1) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Approximate count: ${item.count}×',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: violet,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    if (item.note.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Note: ${item.note.trim()}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (item.isCustom)
                IconButton(
                  tooltip: 'Remove custom item',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => widget.onRemoveCustomItem(item.id),
                  icon: const Icon(Icons.close, size: 18),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep3CounselAndPenance(
    ThemeData theme,
    bool isDark,
    Color violet,
  ) {
    return _buildStepCard(
      theme,
      isDark,
      violet,
      key: const Key('confession_step_3_penance'),
      stepNumber: 3,
      title: 'Listen to Counsel & Receive Your Penance',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Listen prayerfully to the priest’s counsel and accept the penance he gives you. If helpful, jot it down below so you remember it afterward (it will be erased with your notes).',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const Key('confession_penance_note_field'),
            controller: _penanceController,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Optional: note your penance (e.g. 3 Hail Marys)…',
              filled: true,
              fillColor: theme.colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: widget.onSetPenanceNote,
          ),
        ],
      ),
    );
  }

  Widget _buildStep4ActOfContrition(
    ThemeData theme,
    bool isDark,
    Color violet,
    Color gold,
  ) {
    final availableLanguages = _availableLanguages();
    final act = _resolvedActOfContrition();

    return _buildStepCard(
      theme,
      isDark,
      violet,
      key: const Key('confession_step_4_contrition'),
      stepNumber: 4,
      title: 'Pray the Act of Contrition',
      backgroundColor: isDark
          ? theme.colorScheme.surfaceContainerLow
          : _parchmentLight,
      borderColor: gold.withValues(alpha: 0.55),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'When the priest invites you, express your sorrow for sin from the heart:',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          if (availableLanguages.length > 1) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final lang in availableLanguages)
                  ChoiceChip(
                    key: Key('contrition_lang_${lang.code}'),
                    showCheckmark: false,
                    label: Text(lang.nativeName),
                    selected: _selectedLanguage == lang,
                    selectedColor: gold.withValues(alpha: isDark ? 0.28 : 0.2),
                    side: BorderSide(
                      color: _selectedLanguage == lang
                          ? gold
                          : theme.colorScheme.outlineVariant,
                    ),
                    onSelected: (_) => setState(() => _selectedLanguage = lang),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(
                alpha: isDark ? 0.65 : 0.92,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: gold.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  act.title.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isDark ? gold : const Color(0xFF7B5608),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  act.text,
                  key: const Key('confession_act_of_contrition_text'),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    height: 1.6,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep5Absolution(ThemeData theme, bool isDark, Color violet) {
    final priestAccent = theme.colorScheme.secondary;
    return _buildStepCard(
      theme,
      isDark,
      violet,
      key: const Key('confession_step_5_absolution'),
      stepNumber: 5,
      title: 'Receive Absolution & Dismissal',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSpeakerLine(
            theme,
            isDark,
            priestAccent,
            speaker: 'PRIEST SAYS (ABSOLUTION)',
            text: ExaminationGuideData.absolutionPrayerText,
            italic: true,
          ),
          const SizedBox(height: 10),
          _buildSpeakerLine(
            theme,
            isDark,
            violet,
            speaker: 'YOU REPLY (MAKING THE SIGN OF THE CROSS)',
            text: 'Amen.',
          ),
          const SizedBox(height: 10),
          _buildSpeakerLine(
            theme,
            isDark,
            priestAccent,
            speaker: 'PRIEST SAYS',
            text: 'Give thanks to the Lord, for He is good.',
            italic: true,
          ),
          const SizedBox(height: 8),
          _buildSpeakerLine(
            theme,
            isDark,
            violet,
            speaker: 'YOU REPLY',
            text: 'His mercy endures forever.',
          ),
          const SizedBox(height: 10),
          _buildSpeakerLine(
            theme,
            isDark,
            priestAccent,
            speaker: 'PRIEST SAYS',
            text: 'The Lord has freed you from your sins. Go in peace.',
            italic: true,
          ),
          const SizedBox(height: 8),
          _buildSpeakerLine(
            theme,
            isDark,
            violet,
            speaker: 'YOU REPLY',
            text: 'Thanks be to God.',
          ),
        ],
      ),
    );
  }

  Widget _buildStep6AfterConfession(
    ThemeData theme,
    bool isDark,
    Color violet,
    Color gold,
  ) {
    final penance = widget.draft.penanceNote.trim();
    return _buildStepCard(
      theme,
      isDark,
      violet,
      key: const Key('confession_step_6_after'),
      stepNumber: 6,
      title: 'Do Your Penance & Rejoice in Mercy',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (penance.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: gold.withValues(alpha: isDark ? 0.14 : 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: gold.withValues(alpha: 0.45)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'YOUR PENANCE REMINDER',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isDark ? gold : const Color(0xFF7B5608),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(penance, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            ExaminationGuideData.thanksgivingPrayerTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            ExaminationGuideData.thanksgivingPrayerText,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontStyle: FontStyle.italic,
              height: 1.5,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('confession_erase_complete_button'),
            style: FilledButton.styleFrom(
              backgroundColor: violet,
              foregroundColor: isDark ? Colors.black : Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            ),
            onPressed: widget.onCompleteAndErase,
            icon: const Icon(Icons.cleaning_services_outlined, size: 18),
            label: const Text('Confession Complete — Erase My Notes'),
          ),
        ],
      ),
    );
  }
}
