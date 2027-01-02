import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/screens/bible_passage_screen.dart';
import 'package:twelve_stars/screens/missal_tab.dart';
import 'package:twelve_stars/widgets/collapsible_selector_bar.dart';
import 'package:twelve_stars/widgets/home_language_selector_card.dart';
import 'package:twelve_stars/widgets/reader/reader_text_options_sheet.dart';

/// Standalone pushable Missal screen used when jumping to a liturgical date
/// from a pushed route (such as a verse's lectionary modal inside
/// [BiblePassageScreen]) so pressing Back returns cleanly to the caller.
class MissalDayScreen extends StatefulWidget {
  final DateTime date;

  const MissalDayScreen({super.key, required this.date});

  @override
  State<MissalDayScreen> createState() => _MissalDayScreenState();
}

class _MissalDayScreenState extends State<MissalDayScreen>
    with
        SingleTickerProviderStateMixin,
        UserSettingsStateMixin<MissalDayScreen> {
  static const double _kLanguageSelectorTopSpacerHeight = 92.0;

  late final CollapsibleSelectorController _languageSelectorController;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<MissalTabState> _missalTabKey = GlobalKey<MissalTabState>();

  PrayerLanguage _primaryLanguage = PrayerLanguage.english;
  PrayerLanguage? _compareLanguage = PrayerLanguage.latin;
  double _fontSize = kDefaultReaderFontSize;

  @override
  void initState() {
    super.initState();
    final settings = currentSettings;
    _primaryLanguage = settings.primaryLanguage;
    _compareLanguage = settings.compareLanguage;
    _fontSize = sanitizeReaderFontSize(settings.fontSize);
    _languageSelectorController = CollapsibleSelectorController(
      vsync: this,
      topSpacerHeight: _kLanguageSelectorTopSpacerHeight,
      activeScrollController: () => _scrollController,
      onStatusSettled: () {
        if (mounted) setState(() {});
      },
    );
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await ensureUserSettingsLoaded();
      if (!mounted) return;
      setState(() {
        _primaryLanguage = settings.primaryLanguage;
        _compareLanguage = settings.compareLanguage;
        _fontSize = sanitizeReaderFontSize(settings.fontSize);
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _languageSelectorController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void onUserSettingsChanged(UserSettings settings) {
    final nextFontSize = sanitizeReaderFontSize(settings.fontSize);
    if (_primaryLanguage != settings.primaryLanguage ||
        _compareLanguage != settings.compareLanguage ||
        _fontSize != nextFontSize) {
      setState(() {
        _primaryLanguage = settings.primaryLanguage;
        _compareLanguage = settings.compareLanguage;
        _fontSize = nextFontSize;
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

  void _openReadingInBible(LectionaryReading reading) {
    final target = AppRoutes.bibleTargetForReading(reading);
    if (target == null) return;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        AppRoutes.bibleReadPath(
          bookSlug: AppRoutes.bookSlug(target.book),
          chapter: target.chapter,
          verse: target.verse,
          endVerse: target.endVerse,
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => BiblePassageScreen(target: target),
        ),
      );
    }
  }

  Widget _buildLanguageSelectors() {
    return HomeLanguageSelectorCard(
      primaryLanguage: _primaryLanguage,
      compareLanguage: _compareLanguage,
      onPrimaryChanged: (lang) {
        final nextCompare = _compareLanguage == lang ? null : _compareLanguage;
        setState(() {
          _primaryLanguage = lang;
          _compareLanguage = nextCompare;
        });
        UserSettingsController.instance.mutate((s) {
          s.primaryLanguageCode = lang.code;
          s.compareLanguageCode = nextCompare?.code ?? 'none';
        });
      },
      onSecondaryChanged: (lang) {
        final nextPrimary = (lang != null && _primaryLanguage == lang)
            ? PrayerLanguage.values.firstWhere((l) => l != lang)
            : _primaryLanguage;
        setState(() {
          _compareLanguage = lang;
          _primaryLanguage = nextPrimary;
        });
        UserSettingsController.instance.mutate((s) {
          s.compareLanguageCode = lang?.code ?? 'none';
          s.primaryLanguageCode = nextPrimary.code;
        });
      },
      onSwap: () {
        if (_compareLanguage == null) return;
        final nextPrimary = _compareLanguage!;
        final nextCompare = _primaryLanguage;
        setState(() {
          _primaryLanguage = nextPrimary;
          _compareLanguage = nextCompare;
        });
        UserSettingsController.instance.mutate((s) {
          s.primaryLanguageCode = nextPrimary.code;
          s.compareLanguageCode = nextCompare.code;
        });
      },
      onClearSecondary: () {
        setState(() => _compareLanguage = null);
        UserSettingsController.instance.mutate((s) {
          s.compareLanguageCode = 'none';
        });
      },
    );
  }

  void _handleExit() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (GoRouter.maybeOf(context) != null) {
      context.go(AppRoutes.missal);
    }
  }

  @override
  Widget build(BuildContext context) {
    final missalCanHandleBack =
        _missalTabKey.currentState?.canHandleBackPress ?? false;
    final hasParentRoute = Navigator.of(context).canPop();
    final hasRouter = GoRouter.maybeOf(context) != null;
    final canPop = !missalCanHandleBack && (hasParentRoute || !hasRouter);

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_missalTabKey.currentState?.handleBackPress() == true) {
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
          title: const Text('Missal'),
          actions: [
            IconButton(
              icon: const Icon(Icons.text_fields),
              tooltip: 'Text Options',
              onPressed: () => _openFontDialog(context),
            ),
            IconButton(
              icon: Icon(
                _languageSelectorController.isExpanded
                    ? Icons.translate
                    : Icons.translate_outlined,
              ),
              tooltip: _languageSelectorController.isExpanded
                  ? 'Hide language options'
                  : 'Select languages',
              onPressed: () {
                _languageSelectorController.toggle();
                setState(() {});
              },
            ),
          ],
        ),
        body: SafeArea(
          child: Stack(
            children: [
              MissalTab(
                key: _missalTabKey,
                primaryLanguage: _primaryLanguage,
                compareLanguage: _compareLanguage,
                initialDate: widget.date,
                languageSelectorAnimation:
                    _languageSelectorController.animation,
                scrollController: _scrollController,
                fontSize: _fontSize,
                onOpenReadingInBible: _openReadingInBible,
                onBackStateChanged: () {
                  if (mounted) setState(() {});
                },
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: CollapsibleSelectorBar(
                  animation: _languageSelectorController.animation,
                  padding: EdgeInsets.zero,
                  child: _languageSelectorController.isVisibleOrAnimating
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 12.0,
                          ),
                          color: Colors.transparent,
                          child: _buildLanguageSelectors(),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
