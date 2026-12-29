import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/conscience/examination_draft_controller.dart';
import 'package:twelve_stars/logic/conscience/examination_guide_data.dart';
import 'package:twelve_stars/logic/conscience/examination_models.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/thematic_models.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/theme/app_theme_tokens.dart';
import 'package:twelve_stars/widgets/conscience/confession_guide_view.dart';
import 'package:twelve_stars/widgets/conscience/examination_hub_view.dart';
import 'package:twelve_stars/widgets/conscience/examination_questions_view.dart';

enum ExaminationStage { hub, examine, confess, complete }

/// Cohesive Catholic Examination of Conscience & Guided Confession screen.
///
/// Guides the penitent from preparation ([ExaminationStage.hub]) through
/// interactive questions ([ExaminationStage.examine]) and into a step-by-step
/// confessional walkthrough with the Act of Contrition ([ExaminationStage.confess]),
/// followed by one-tap on-device note erasure ([ExaminationStage.complete]).
class ExaminationOfConscienceScreen extends StatefulWidget {
  final ExaminationStage initialStage;
  final void Function(BiblePassageLink link)? onOpenBibleLink;

  const ExaminationOfConscienceScreen({
    super.key,
    this.initialStage = ExaminationStage.hub,
    this.onOpenBibleLink,
  });

  @override
  State<ExaminationOfConscienceScreen> createState() =>
      _ExaminationOfConscienceScreenState();
}

class _ExaminationOfConscienceScreenState
    extends State<ExaminationOfConscienceScreen> {
  final ExaminationDraftController _controller =
      ExaminationDraftController.instance;

  late ExaminationStage _stage;
  int _activeSectionIndex = 0;
  bool _loading = true;
  Prayer? _actOfContrition;
  PrayerLanguage _primaryLanguage = PrayerLanguage.english;

  @override
  void initState() {
    super.initState();
    _stage = widget.initialStage;
    _initialize();
  }

  @override
  void dispose() {
    _controller.flushPendingWrites();
    super.dispose();
  }

  Future<void> _initialize() async {
    try {
      await _controller.load();
    } catch (_) {}

    Prayer? actPrayer;
    try {
      final prayers = await PrayerDatabase.loadPrayers();
      for (final prayer in prayers) {
        if (prayer.prayerId == 'act_of_contrition') {
          actPrayer = prayer;
          break;
        }
      }
    } catch (_) {
      // Non-fatal: ConfessionGuideView includes a verbatim English fallback.
    }

    PrayerLanguage preferredLang =
        UserSettingsController.instance.value.primaryLanguage;
    try {
      final settings = UserSettingsController.instance.isInitialized
          ? UserSettingsController.instance.value
          : await UserSettingsController.instance.load();
      preferredLang = settings.primaryLanguage;
    } catch (_) {
      // Non-fatal: falls back to current UserSettingsController value.
    }

    if (!mounted) return;
    setState(() {
      _actOfContrition = actPrayer;
      _primaryLanguage = preferredLang;
      _loading = false;
    });
  }

  void _startGuide(ExaminationGuideId guideId) {
    final guideChanged = _controller.draft.value.guideId != guideId;
    _controller.selectGuide(guideId);
    setState(() {
      if (guideChanged) _activeSectionIndex = 0;
      _stage = ExaminationStage.examine;
    });
  }

  void _openConfessionGuide() {
    _controller.flushPendingWrites();
    setState(() => _stage = ExaminationStage.confess);
  }

  void _returnToHub() {
    _controller.flushPendingWrites();
    setState(() => _stage = ExaminationStage.hub);
  }

  void _openBibleLink(BiblePassageLink link) {
    _controller.flushPendingWrites();
    AppRoutes.openBiblePassageLink(
      context,
      link,
      onOpenBibleLink: widget.onOpenBibleLink,
    );
  }

  void _toggleItemConfessed(ResolvedConfessionItem item) {
    if (item.isCustom) {
      _controller.toggleCustomItemConfessed(item.id);
    } else {
      _controller.toggleQuestionConfessed(item.id);
    }
  }

  Future<void> _confirmAndErase({required bool showCompletionScreen}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        scrollable: true,
        title: const Text('Erase Examination Notes?'),
        content: const Text(
          'This permanently deletes all marked responses, personal notes, and '
          'your penance reminder from this device.',
        ),
        actions: [
          TextButton(
            key: const Key('examination_erase_cancel'),
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('examination_erase_confirm'),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Erase All Notes'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _controller.eraseAll();
    } catch (_) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        const SnackBar(
          content: Text(
            'Could not erase notes from device storage. Please try again.',
          ),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    if (!mounted) return;
    _activeSectionIndex = 0;
    if (showCompletionScreen) {
      setState(() => _stage = ExaminationStage.complete);
    } else {
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('All examination notes erased from this device.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildCompleteView(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    final violet = isDark ? const Color(0xFFB99EE0) : const Color(0xFF5B3A7A);
    final gold = isDark
        ? const Color(0xFFE8C87A)
        : AppThemeTokens.liturgicalGold;

    return Scaffold(
      appBar: AppBar(title: const Text('Go in Peace')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 48).clamp(
                  0.0,
                  double.infinity,
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 492),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: gold.withValues(alpha: isDark ? 0.2 : 0.16),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.verified_outlined,
                            size: 38,
                            color: isDark ? gold : const Color(0xFF7B5608),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Go in Peace',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Your examination responses and private notes have been completely erased from this device. Give thanks to the Lord, for He is good — His mercy endures forever.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        key: const Key(
                          'examination_complete_return_hub_button',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: violet,
                          foregroundColor: isDark ? Colors.black : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: _returnToHub,
                        child: const Text('Return to Examination Hub'),
                      ),
                    ],
                  ),
                ),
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
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Examination of Conscience')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return ValueListenableBuilder<ExaminationDraft>(
      valueListenable: _controller.draft,
      builder: (context, draft, _) {
        final guide = ExaminationGuideData.guideById(draft.guideId);
        final Widget stageView;
        switch (_stage) {
          case ExaminationStage.hub:
            stageView = ExaminationHubView(
              draft: draft,
              onStartGuide: _startGuide,
              onSelectTimeSince: _controller.setTimeSinceConfession,
              onOpenConfessionGuide: _openConfessionGuide,
              onRequestErase: () =>
                  _confirmAndErase(showCompletionScreen: false),
            );
          case ExaminationStage.examine:
            stageView = ExaminationQuestionsView(
              guide: guide,
              draft: draft,
              initialSectionIndex: _activeSectionIndex,
              onSectionChanged: (idx) => _activeSectionIndex = idx,
              onBackToHub: _returnToHub,
              onOpenConfessionGuide: _openConfessionGuide,
              onOpenBibleLink: _openBibleLink,
              onSetResponseStatus: _controller.setResponseStatus,
              onAdjustResponseCount: _controller.adjustResponseCount,
              onSetResponseNote: _controller.setResponseNote,
              onAddCustomItem: (text, count) =>
                  _controller.addCustomItem(text, count: count),
              onRemoveCustomItem: _controller.removeCustomItem,
            );
          case ExaminationStage.confess:
            stageView = ConfessionGuideView(
              draft: draft,
              actOfContritionPrayer: _actOfContrition,
              initialLanguage: _primaryLanguage,
              onBackToHub: _returnToHub,
              onEditQuestions: () =>
                  setState(() => _stage = ExaminationStage.examine),
              onSelectTimeSince: _controller.setTimeSinceConfession,
              onToggleItemConfessed: _toggleItemConfessed,
              onAddCustomItem: (text, count) =>
                  _controller.addCustomItem(text, count: count),
              onRemoveCustomItem: _controller.removeCustomItem,
              onSetPenanceNote: _controller.setPenanceNote,
              onCompleteAndErase: () =>
                  _confirmAndErase(showCompletionScreen: true),
            );
          case ExaminationStage.complete:
            stageView = _buildCompleteView(theme);
        }

        final canPopDirectly =
            _stage == ExaminationStage.hub ||
            _stage == ExaminationStage.complete ||
            widget.initialStage != ExaminationStage.hub;

        return PopScope(
          canPop: canPopDirectly,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !canPopDirectly) {
              _returnToHub();
            }
          },
          child: stageView,
        );
      },
    );
  }
}
