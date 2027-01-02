import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/logic/user_settings_model.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/screens/bible_tab.dart';
import 'package:twelve_stars/screens/missal_day_screen.dart';
import 'package:twelve_stars/widgets/reader/reader_text_options_sheet.dart';

/// Standalone pushable Bible reader screen used when jumping to a Scripture
/// passage from a pushed route (Search, Notes & Favorites, Confirmation Hub,
/// Examination of Conscience, Quote Browser, or MissalDayScreen) so pressing
/// Back returns cleanly to the calling screen.
class BiblePassageScreen extends StatefulWidget {
  final BibleDeepLinkTarget target;

  const BiblePassageScreen({super.key, required this.target});

  @override
  State<BiblePassageScreen> createState() => _BiblePassageScreenState();
}

class _BiblePassageScreenState extends State<BiblePassageScreen>
    with UserSettingsStateMixin<BiblePassageScreen> {
  final GlobalKey<BibleTabState> _bibleTabKey = GlobalKey<BibleTabState>();
  late double _fontSize;
  late bool _showTranslationSelectors;

  @override
  void initState() {
    super.initState();
    final settings = currentSettings;
    _fontSize = sanitizeReaderFontSize(settings.fontSize);
    _showTranslationSelectors = settings.showBibleTranslationSelectors;
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await ensureUserSettingsLoaded();
      if (!mounted) return;
      setState(() {
        _fontSize = sanitizeReaderFontSize(settings.fontSize);
        _showTranslationSelectors = settings.showBibleTranslationSelectors;
      });
    } catch (_) {}
  }

  @override
  void didUpdateWidget(covariant BiblePassageScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.target != oldWidget.target) {
      _jumpToTarget(widget.target);
    }
  }

  void _jumpToTarget(BibleDeepLinkTarget target) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _bibleTabKey.currentState?.navigateToChapter(
        target.book,
        target.chapter,
        verse: target.verse,
        endVerse: target.endVerse,
      );
    });
  }

  @override
  void onUserSettingsChanged(UserSettings settings) {
    final nextFontSize = sanitizeReaderFontSize(settings.fontSize);
    final nextShowSelectors = settings.showBibleTranslationSelectors;
    if (_fontSize != nextFontSize ||
        _showTranslationSelectors != nextShowSelectors) {
      setState(() {
        _fontSize = nextFontSize;
        _showTranslationSelectors = nextShowSelectors;
      });
    }
  }

  void _openFontDialog(BuildContext context) {
    ReaderTextOptionsSheet.show(
      context,
      fontSize: _fontSize,
      minFontSize: kMinReaderFontSize,
      maxFontSize: kMaxReaderFontSize,
      divisions: kReaderFontSizeDivisions,
      onFontSizeChanged: (val) {
        final clamped = sanitizeReaderFontSize(val);
        setState(() => _fontSize = clamped);
        UserSettingsController.instance.mutate((s) {
          s.fontSize = clamped;
        });
      },
    );
  }

  void _openMissalDate(DateTime date) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(AppRoutes.missalViewPath(date));
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => MissalDayScreen(date: date)),
      );
    }
  }

  void _handleExit() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (GoRouter.maybeOf(context) != null) {
      context.go(AppRoutes.bible);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bibleCanHandleBack =
        _bibleTabKey.currentState?.canHandleBackPress ?? false;
    final hasParentRoute = Navigator.of(context).canPop();
    final hasRouter = GoRouter.maybeOf(context) != null;
    final canPop = !bibleCanHandleBack && (hasParentRoute || !hasRouter);
    final selectorsVisible =
        _bibleTabKey.currentState?.showTranslationSelectors ??
        _showTranslationSelectors;

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_bibleTabKey.currentState?.handleBackPress() == true) {
          return;
        }
        _handleExit();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(AppAdaptiveIcons.back(context)),
            tooltip: 'Back',
            onPressed: _handleExit,
          ),
          title: const Text('Bible'),
          actions: [
            IconButton(
              icon: const Icon(Icons.text_fields),
              tooltip: 'Text Options',
              onPressed: () => _openFontDialog(context),
            ),
            IconButton(
              icon: Icon(
                selectorsVisible ? Icons.translate : Icons.translate_outlined,
              ),
              tooltip: selectorsVisible
                  ? 'Hide translation options'
                  : 'Select translations',
              onPressed: () {
                _bibleTabKey.currentState?.toggleTranslationSelectors();
                setState(() {});
              },
            ),
            IconButton(
              key: const Key('bible_passage_notes_appbar_button'),
              icon: const Icon(Icons.edit_note_rounded),
              tooltip: 'Notes & Favorites',
              onPressed: () {
                _bibleTabKey.currentState?.openNotesScreen();
              },
            ),
          ],
        ),
        body: SafeArea(
          child: BibleTab(
            key: _bibleTabKey,
            fontSize: _fontSize,
            initialTarget: widget.target,
            persistReadingPosition: false,
            onBackStateChanged: () {
              if (mounted) setState(() {});
            },
            onOpenMissalDate: _openMissalDate,
          ),
        ),
      ),
    );
  }
}
