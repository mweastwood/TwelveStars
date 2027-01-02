import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/widgets/collapsible_selector_bar.dart';
import 'package:twelve_stars/widgets/home_language_selector_card.dart';
import 'package:twelve_stars/widgets/prayer_card.dart';
import 'package:twelve_stars/widgets/reader/reader_text_options_sheet.dart';

/// Standalone pushable screen displaying a single Catholic prayer so jumping
/// to a prayer from Search preserves the caller on the navigation back stack.
class FocusedPrayerScreen extends StatefulWidget {
  final String prayerId;

  const FocusedPrayerScreen({super.key, required this.prayerId});

  @override
  State<FocusedPrayerScreen> createState() => _FocusedPrayerScreenState();
}

class _FocusedPrayerScreenState extends State<FocusedPrayerScreen>
    with
        SingleTickerProviderStateMixin,
        UserSettingsStateMixin<FocusedPrayerScreen> {
  static const double _kLanguageSelectorTopSpacerHeight = 92.0;

  late final CollapsibleSelectorController _languageSelectorController;
  final ScrollController _scrollController = ScrollController();

  Prayer? _prayer;
  bool _loading = true;
  String? _error;
  int _loadGeneration = 0;
  UserSettings? _settings;
  PrayerLanguage _primaryLanguage = PrayerLanguage.english;
  PrayerLanguage? _compareLanguage = PrayerLanguage.latin;
  double _fontSize = kDefaultReaderFontSize;

  @override
  void initState() {
    super.initState();
    final settings = currentSettings;
    _settings = settings;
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
    _loadData(showLoading: false);
  }

  @override
  void didUpdateWidget(covariant FocusedPrayerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.prayerId != oldWidget.prayerId) {
      _loadData();
    }
  }

  @override
  void dispose() {
    _languageSelectorController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool showLoading = true}) async {
    final generation = ++_loadGeneration;
    if (showLoading && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final prayers = await PrayerDatabase.loadPrayers();
      final settings = await ensureUserSettingsLoaded();
      final matched = prayers
          .where((p) => p.prayerId == widget.prayerId)
          .firstOrNull;
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _prayer = matched;
        _settings = settings;
        _primaryLanguage = settings.primaryLanguage;
        _compareLanguage = settings.compareLanguage;
        _fontSize = sanitizeReaderFontSize(settings.fontSize);
        _loading = false;
      });
    } catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  void onUserSettingsChanged(UserSettings settings) {
    final nextFontSize = sanitizeReaderFontSize(settings.fontSize);
    final changed =
        _primaryLanguage != settings.primaryLanguage ||
        _compareLanguage != settings.compareLanguage ||
        _fontSize != nextFontSize;
    _settings = settings;
    if (changed) {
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

  String _resolvedTitle() {
    final prayer = _prayer;
    if (prayer == null) return 'Prayer';
    final trans = prayer.translations[_primaryLanguage];
    if (trans != null && trans.isNotEmpty && trans.first.title.isNotEmpty) {
      return trans.first.title;
    }
    return prayer.defaultTitle;
  }

  void _handleExit() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (GoRouter.maybeOf(context) != null) {
      context.go(AppRoutes.prayers);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasParentRoute = Navigator.of(context).canPop();
    final hasRouter = GoRouter.maybeOf(context) != null;
    final canPop = hasParentRoute || !hasRouter;

    Widget body;
    if (_loading) {
      body = const AppLoadingState();
    } else if (_error != null) {
      body = AppErrorState(
        message: 'Error loading prayer: $_error',
        onRetry: _loadData,
      );
    } else if (_prayer == null) {
      body = const AppEmptyState(
        icon: Icons.volunteer_activism_outlined,
        title: 'Prayer not found.',
      );
    } else {
      final prayer = _prayer!;
      final initialVersion =
          _settings?.getPrayerVersionIndex(prayer.prayerId, _primaryLanguage) ??
          0;
      body = Stack(
        children: [
          ListView(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            children: [
              SizeTransition(
                sizeFactor: _languageSelectorController.animation,
                alignment: Alignment.topCenter,
                child: const SizedBox(
                  height: _kLanguageSelectorTopSpacerHeight,
                ),
              ),
              PrayerCard(
                key: ValueKey(prayer.prayerId),
                prayer: prayer,
                selectedLanguage: _primaryLanguage,
                compareLanguage: _compareLanguage,
                initialVersionIndex: initialVersion,
                fontSize: _fontSize,
                onVersionChanged: (newIndex) async {
                  await UserSettingsController.instance.savePrayerVersionIndex(
                    prayer.prayerId,
                    _primaryLanguage,
                    newIndex,
                  );
                },
              ),
            ],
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
      );
    }

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleExit();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(AppAdaptiveIcons.back(context)),
            tooltip: 'Back',
            onPressed: _handleExit,
          ),
          title: Text(_resolvedTitle(), overflow: TextOverflow.ellipsis),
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
        body: SafeArea(child: body),
      ),
    );
  }
}
