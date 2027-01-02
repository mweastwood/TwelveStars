import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/search/search_models.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/widgets/home_language_selector_card.dart';
import 'package:twelve_stars/widgets/collapsible_selector_bar.dart';
import 'package:twelve_stars/widgets/reader/reader_text_options_sheet.dart';
import 'package:twelve_stars/logic/novenas/novena_database.dart';
import 'package:twelve_stars/screens/novenas_screen.dart';
import 'package:twelve_stars/screens/rosary_screen.dart';
import 'package:twelve_stars/widgets/prayers/devotions_speed_dial_fab.dart';
import 'package:twelve_stars/screens/bible_tab.dart';
import 'package:twelve_stars/screens/missal_tab.dart';
import 'package:twelve_stars/screens/prayers_tab.dart';
import 'package:twelve_stars/screens/library_tab.dart';
import 'package:twelve_stars/screens/saints_screen.dart';
import 'package:twelve_stars/screens/confirmation_discernment_screen.dart';
import 'package:twelve_stars/screens/examination_of_conscience_screen.dart';
import 'package:twelve_stars/screens/bible_notes_screen.dart';
import 'package:twelve_stars/screens/search_screen.dart';
import 'package:twelve_stars/screens/settings_screen.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_models.dart';
import 'package:twelve_stars/logic/utils/layout_breakpoints.dart';
import 'package:twelve_stars/logic/utils/app_version.dart';
import 'package:twelve_stars/widgets/easter_eggs/easter_egg_dialog.dart';

class HomeScreen extends StatefulWidget {
  final DateTime? initialDate;
  final int? selectedTab;
  final BibleDeepLinkTarget? initialBibleTarget;
  final String? initialPrayerId;

  /// Test-only override to simulate Web browser tab-history delegation in VM tests.
  @visibleForTesting
  static bool? useWebHistoryOverrideForTesting;

  const HomeScreen({
    super.key,
    this.initialDate,
    this.selectedTab,
    this.initialBibleTarget,
    this.initialPrayerId,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, UserSettingsStateMixin<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<MissalTabState> _missalTabKey = GlobalKey<MissalTabState>();
  final GlobalKey<DevotionsSpeedDialFabState> _devotionsFabKey =
      GlobalKey<DevotionsSpeedDialFabState>();
  final List<int> _tabHistory = <int>[];
  bool _isDrawerOpen = false;
  late int _currentTab;
  PrayerLanguage _primaryLanguage = PrayerLanguage.english;
  PrayerLanguage? _compareLanguage = PrayerLanguage.latin;
  bool _showBibleTranslationSelectors = false;
  List<Prayer>? _prayers;
  bool _loading = true;
  String? _error;
  UserSettings? _settings;
  double _fontSize = kDefaultReaderFontSize;

  String? _focusedPrayerId;
  int _versionTapCount = 0;
  DateTime? _lastVersionTapAt;

  void _recordTabTransition(int previousTab, int nextTab) {
    if (previousTab == nextTab) return;
    _tabHistory.remove(previousTab);
    _tabHistory.add(previousTab);
    _tabHistory.remove(nextTab);
  }

  bool get _canHandleHomeBack {
    if (_isDrawerOpen || (_scaffoldKey.currentState?.isDrawerOpen ?? false)) {
      return true;
    }
    if (_currentTab == 0 &&
        (_missalTabKey.currentState?.canHandleBackPress ?? false)) {
      return true;
    }
    if (_currentTab == 1 &&
        (_devotionsFabKey.currentState?.isExpanded ?? false)) {
      return true;
    }
    if (_currentTab == 2 &&
        (_bibleTabKey.currentState?.canHandleBackPress ?? false)) {
      return true;
    }
    if (_currentTab == 1 &&
        _focusedPrayerId != null &&
        _focusedPrayerId!.isNotEmpty) {
      return true;
    }
    // On Web, let the browser's own Back/Forward history stack govern tab
    // navigation instead of intercepting and pushing a new `router.go` entry.
    if (HomeScreen.useWebHistoryOverrideForTesting ?? kIsWeb) {
      return false;
    }
    return _tabHistory.any((t) => t != _currentTab) || _currentTab != 0;
  }

  void _handleHomeBackPress() {
    // 1. Close open navigation drawer first.
    if (_isDrawerOpen || (_scaffoldKey.currentState?.isDrawerOpen ?? false)) {
      _scaffoldKey.currentState?.closeDrawer();
      return;
    }

    // 2. Clear active verse selection in Missal readings.
    if (_currentTab == 0 &&
        (_missalTabKey.currentState?.handleBackPress() ?? false)) {
      return;
    }

    // 3. Collapse expanded Devotions speed-dial FAB on Prayers tab.
    if (_currentTab == 1 &&
        (_devotionsFabKey.currentState?.collapse() ?? false)) {
      return;
    }

    // 4. Collapse Bible picker or clear Bible verse selection.
    if (_currentTab == 2 &&
        (_bibleTabKey.currentState?.handleBackPress() ?? false)) {
      return;
    }

    // 5. Exit focused single-prayer view on Prayers tab.
    if (_currentTab == 1 &&
        _focusedPrayerId != null &&
        _focusedPrayerId!.isNotEmpty) {
      setState(() => _focusedPrayerId = null);
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.go(AppRoutes.prayers);
      }
      return;
    }

    // 6. Step back through tab history, or return to Missal (tab 0).
    int? targetTab;
    while (_tabHistory.isNotEmpty) {
      final candidate = _tabHistory.removeLast();
      if (candidate != _currentTab) {
        targetTab = candidate;
        break;
      }
    }
    targetTab ??= (_currentTab != 0 ? 0 : null);
    if (targetTab != null) {
      if (_languageSelectorController.animationController.isAnimating) {
        _languageSelectorController.syncExpanded(
          _languageSelectorController.isExpanded,
        );
      }
      final nextTab = targetTab;
      setState(() {
        _currentTab = nextTab;
        if (nextTab != 1) {
          _focusedPrayerId = null;
        }
      });
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.go(AppRoutes.tabPath(nextTab));
      }
    }
  }

  void _onVersionTileTap() {
    final now = DateTime.now();
    if (_lastVersionTapAt != null &&
        now.difference(_lastVersionTapAt!) > const Duration(seconds: 5)) {
      _versionTapCount = 0;
    }
    _lastVersionTapAt = now;
    _versionTapCount++;

    final hapticsEnabled =
        _settings?.hapticsEnabled ??
        UserSettingsController.instance.value.hapticsEnabled;
    if (_versionTapCount < 12) {
      if (_versionTapCount >= 8 && hapticsEnabled) {
        HapticFeedback.selectionClick();
      }
      return;
    }

    _versionTapCount = 0;
    _lastVersionTapAt = null;
    final egg = EasterEggCatalog.byId(EasterEggId.twelveStarsCrown);
    final target = egg.bibleTarget;
    final revelation = target != null
        ? catholicBooksByAbbrev[target.bookAbbrev]
        : null;
    EasterEggDialog.trigger(
      context,
      egg,
      actionLabel: revelation != null ? target!.label : null,
      onAction: revelation != null
          ? () {
              _scaffoldKey.currentState?.closeDrawer();
              _navigateToBibleTabPassage(
                revelation,
                target!.chapter,
                verse: target.verse,
                endVerse: target.endVerse,
              );
            }
          : null,
    );
  }

  late final CollapsibleSelectorController _languageSelectorController;
  final ScrollController _prayersScrollController = ScrollController();
  final ScrollController _missalScrollController = ScrollController();
  final GlobalKey<BibleTabState> _bibleTabKey = GlobalKey<BibleTabState>();
  final LibraryTabController _libraryTabController = LibraryTabController();

  static const double _kLanguageSelectorTopSpacerHeight = 92.0;

  ScrollController? get _activeScrollController {
    if (_currentTab == 0) return _missalScrollController;
    if (_currentTab == 1) return _prayersScrollController;
    return null;
  }

  @override
  void dispose() {
    _languageSelectorController.dispose();
    _prayersScrollController.dispose();
    _missalScrollController.dispose();
    super.dispose();
  }

  SearchCorpus? get _defaultSearchCorpusForActiveTab {
    switch (_currentTab) {
      case 1:
        return SearchCorpus.prayer;
      case 2:
        return SearchCorpus.bible;
      case 3:
        return SearchCorpus.library;
      default:
        return null; // Missal opens merged All view
    }
  }

  void _openUnifiedSearch({SearchCorpus? initialCorpus}) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        AppRoutes.searchPath(corpus: initialCorpus),
        extra: SearchRouteExtra(initialCorpus: initialCorpus),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SearchScreen(initialCorpus: initialCorpus),
        ),
      );
    }
  }

  void _navigateToBibleTabPassage(
    BibleBook book,
    int chapter, {
    int? verse,
    int? endVerse,
    String? matchedTranslation,
  }) {
    _recordTabTransition(_currentTab, 2);
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(
        AppRoutes.biblePath(
          bookSlug: AppRoutes.bookSlug(book),
          chapter: chapter,
          verse: verse,
          endVerse: endVerse,
        ),
      );
    }
    setState(() {
      _currentTab = 2;
      _focusedPrayerId = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bibleTabKey.currentState?.navigateToChapter(
        book,
        chapter,
        verse: verse,
        endVerse: endVerse,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _currentTab = widget.selectedTab ?? 0;
    _focusedPrayerId = widget.initialPrayerId;
    _fontSize = sanitizeReaderFontSize(currentSettings.fontSize);
    _languageSelectorController = CollapsibleSelectorController(
      vsync: this,
      topSpacerHeight: _kLanguageSelectorTopSpacerHeight,
      activeScrollController: () => _activeScrollController,
      onStatusSettled: () {
        if (mounted) setState(() {});
      },
    );
    if (widget.initialBibleTarget != null) {
      final target = widget.initialBibleTarget!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _bibleTabKey.currentState?.navigateToChapter(
          target.book,
          target.chapter,
          verse: target.verse,
          endVerse: target.endVerse,
        );
      });
    }
    _loadData();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextTab = widget.selectedTab;
    if (nextTab != null &&
        nextTab != oldWidget.selectedTab &&
        nextTab != _currentTab) {
      if (_languageSelectorController.animationController.isAnimating) {
        _languageSelectorController.syncExpanded(
          _languageSelectorController.isExpanded,
        );
      }
      _recordTabTransition(_currentTab, nextTab);
      _currentTab = nextTab;
      if (nextTab != 1) {
        _focusedPrayerId = null;
      }
    }
    if (widget.initialPrayerId != oldWidget.initialPrayerId) {
      _focusedPrayerId = widget.initialPrayerId;
    }
    if (widget.initialBibleTarget != null &&
        widget.initialBibleTarget != oldWidget.initialBibleTarget) {
      final target = widget.initialBibleTarget!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.initialBibleTarget != target) return;
        _bibleTabKey.currentState?.navigateToChapter(
          target.book,
          target.chapter,
          verse: target.verse,
          endVerse: target.endVerse,
          fromRouterEcho: true,
        );
      });
    }
  }

  @override
  void onUserSettingsChanged(UserSettings settings) {
    final languageChanged =
        _primaryLanguage != settings.primaryLanguage ||
        _compareLanguage != settings.compareLanguage;
    final bibleSelectorsChanged =
        _showBibleTranslationSelectors !=
        settings.showBibleTranslationSelectors;
    final nextFontSize = sanitizeReaderFontSize(settings.fontSize);
    final fontSizeChanged = _fontSize != nextFontSize;
    _settings = settings;
    if (languageChanged || bibleSelectorsChanged || fontSizeChanged) {
      setState(() {
        _primaryLanguage = settings.primaryLanguage;
        _compareLanguage = settings.compareLanguage;
        _showBibleTranslationSelectors = settings.showBibleTranslationSelectors;
        _fontSize = nextFontSize;
      });
    }
  }

  void _toggleLanguageSelectors() {
    _languageSelectorController.toggle();
    setState(() {});
  }

  Future<void> _loadData() async {
    try {
      final prayers = await PrayerDatabase.loadPrayers();
      final settings = await ensureUserSettingsLoaded();
      // Best-effort warm of active novena trackers for the Devotions FAB badge.
      NovenaTrackerController.instance.load().ignore();
      if (mounted) {
        setState(() {
          _prayers = prayers;
          _settings = settings;
          _primaryLanguage = settings.primaryLanguage;
          _compareLanguage = settings.compareLanguage;
          _showBibleTranslationSelectors =
              settings.showBibleTranslationSelectors;
          _fontSize = sanitizeReaderFontSize(settings.fontSize);
          _error = null;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  Widget _buildGlobalLanguageSelectors(ThemeData theme) {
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
        setState(() {
          _compareLanguage = null;
        });
        UserSettingsController.instance.mutate((s) {
          s.compareLanguageCode = 'none';
        });
      },
    );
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
        setState(() {
          _fontSize = clamped;
        });
        UserSettingsController.instance.mutate((s) {
          s.fontSize = clamped;
        });
      },
    );
  }

  void _onTabSelected(int index) {
    if (_currentTab != index &&
        _languageSelectorController.animationController.isAnimating) {
      _languageSelectorController.syncExpanded(
        _languageSelectorController.isExpanded,
      );
    }
    _recordTabTransition(_currentTab, index);
    setState(() {
      _currentTab = index;
      if (index != 1) {
        _focusedPrayerId = null;
      }
    });
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(AppRoutes.tabPath(index));
    }
  }

  void _openReadingInBible(LectionaryReading reading) {
    final target = AppRoutes.bibleTargetForReading(reading);
    if (target == null) return;

    if (_currentTab != 2 &&
        _languageSelectorController.animationController.isAnimating) {
      _languageSelectorController.syncExpanded(
        _languageSelectorController.isExpanded,
      );
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(
        AppRoutes.biblePath(
          bookSlug: AppRoutes.bookSlug(target.book),
          chapter: target.chapter,
          verse: target.verse,
          endVerse: target.endVerse,
        ),
      );
      return;
    }

    _recordTabTransition(_currentTab, 2);
    setState(() {
      _currentTab = 2;
      _focusedPrayerId = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bibleTabKey.currentState?.navigateToChapter(
        target.book,
        target.chapter,
        verse: target.verse,
        endVerse: target.endVerse,
      );
    });
  }

  Widget _buildActiveTab(ThemeData theme, {required bool isWide}) {
    switch (_currentTab) {
      case 0:
        return MissalTab(
          key: _missalTabKey,
          primaryLanguage: _primaryLanguage,
          compareLanguage: _compareLanguage,
          initialDate: widget.initialDate,
          languageSelectorAnimation: _languageSelectorController.animation,
          scrollController: _missalScrollController,
          fontSize: _fontSize,
          onOpenReadingInBible: _openReadingInBible,
          onBackStateChanged: () {
            if (mounted) setState(() {});
          },
        );
      case 1:
        if (_loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (_error != null) {
          return Center(child: Text('Error loading prayers: $_error'));
        }
        return PrayersTab(
          prayers: _prayers,
          primaryLanguage: _primaryLanguage,
          compareLanguage: _compareLanguage,
          settings: _settings,
          fontSize: _fontSize,
          searchQuery: '',
          onClearSearch: () {
            setState(() => _focusedPrayerId = null);
          },
          focusedPrayerId: _focusedPrayerId,
          onClearFocusedPrayer: () {
            setState(() => _focusedPrayerId = null);
            final router = GoRouter.maybeOf(context);
            if (router != null) {
              router.go(AppRoutes.prayers);
            }
          },
          scrollController: _prayersScrollController,
          languageSelectorAnimation: _languageSelectorController.animation,
          topSpacerHeight: _kLanguageSelectorTopSpacerHeight,
          isWide: isWide,
        );
      case 2:
        return BibleTab(
          key: _bibleTabKey,
          fontSize: _fontSize,
          onBackStateChanged: () {
            if (mounted) setState(() {});
          },
        );
      case 3:
        return LibraryTab(
          controller: _libraryTabController,
          onNavigateToBible: _navigateToBibleTabPassage,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isWide = isWideScreen(context);

    final content = Stack(
      children: [
        _buildActiveTab(theme, isWide: isWide),
        if (_currentTab == 0 || _currentTab == 1)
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
                      child: _buildGlobalLanguageSelectors(theme),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
      ],
    );

    final scaffold = Scaffold(
      key: _scaffoldKey,
      drawer: _buildDrawer(context),
      onDrawerChanged: (isOpened) {
        if (_isDrawerOpen != isOpened && mounted) {
          setState(() => _isDrawerOpen = isOpened);
        }
      },
      appBar: AppBar(
        title: const Text('Twelve Stars'),
        actions: [
          if (_currentTab == 0 || _currentTab == 1 || _currentTab == 2) ...[
            IconButton(
              icon: const Icon(Icons.text_fields),
              tooltip: 'Text Options',
              onPressed: () => _openFontDialog(context),
            ),
            IconButton(
              icon: Icon(
                _currentTab == 2
                    ? ((_bibleTabKey.currentState?.showTranslationSelectors ??
                              _settings?.showBibleTranslationSelectors ??
                              false)
                          ? Icons.translate
                          : Icons.translate_outlined)
                    : (_languageSelectorController.isExpanded
                          ? Icons.translate
                          : Icons.translate_outlined),
              ),
              tooltip: _currentTab == 2
                  ? ((_bibleTabKey.currentState?.showTranslationSelectors ??
                            _settings?.showBibleTranslationSelectors ??
                            false)
                        ? 'Hide translation options'
                        : 'Select translations')
                  : (_languageSelectorController.isExpanded
                        ? 'Hide language options'
                        : 'Select languages'),
              onPressed: () {
                if (_currentTab == 2) {
                  _bibleTabKey.currentState?.toggleTranslationSelectors();
                  setState(() {});
                } else {
                  _toggleLanguageSelectors();
                }
              },
            ),
            if (_currentTab == 2)
              IconButton(
                key: const Key('bible_notes_appbar_button'),
                icon: const Icon(Icons.edit_note_rounded),
                tooltip: 'Notes & Favorites',
                onPressed: () {
                  _bibleTabKey.currentState?.openNotesScreen();
                },
              ),
          ] else if (_currentTab == 3) ...[
            IconButton(
              key: const Key('library_passages_appbar_button'),
              icon: const Icon(Icons.auto_awesome_outlined),
              tooltip: 'Swipe Passages',
              onPressed: () {
                _libraryTabController.openPassagesScreen();
              },
            ),
            IconButton(
              key: const Key('library_saved_appbar_button'),
              icon: const Icon(Icons.edit_note_rounded),
              tooltip: 'Notes & Favorites',
              onPressed: () {
                _libraryTabController.openNotesScreen();
              },
            ),
          ],
          IconButton(
            key: const Key('global_search_appbar_button'),
            icon: const Icon(Icons.search),
            tooltip: 'Search',
            onPressed: () => _openUnifiedSearch(
              initialCorpus: _defaultSearchCorpusForActiveTab,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: isWide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: _currentTab,
                    onDestinationSelected: _onTabSelected,
                    labelType: NavigationRailLabelType.all,
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.church_outlined),
                        selectedIcon: Icon(Icons.church),
                        label: Text('Missal'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.volunteer_activism_outlined),
                        selectedIcon: Icon(Icons.volunteer_activism),
                        label: Text('Prayers'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.menu_book_outlined),
                        selectedIcon: Icon(Icons.menu_book),
                        label: Text('Bible'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.library_books_outlined),
                        selectedIcon: Icon(Icons.library_books),
                        label: Text('Library'),
                      ),
                    ],
                  ),
                  const VerticalDivider(thickness: 1, width: 1),
                  Expanded(child: content),
                ],
              )
            : content,
      ),
      floatingActionButton: _currentTab == 1
          ? DevotionsSpeedDialFab(
              key: _devotionsFabKey,
              registerPopScope: false,
              onExpandedChanged: (_) {
                if (mounted) setState(() {});
              },
              onOpenRosary: () {
                final router = GoRouter.maybeOf(context);
                if (router != null) {
                  router.push(
                    AppRoutes.rosary,
                    extra: RosaryRouteExtra(
                      prayers: _prayers,
                      primaryLanguage: _primaryLanguage,
                      compareLanguage: _compareLanguage,
                      initialDate: widget.initialDate,
                      fontSize: _fontSize,
                    ),
                  );
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RosaryScreen(
                        prayers: _prayers,
                        primaryLanguage: _primaryLanguage,
                        compareLanguage: _compareLanguage,
                        initialDate: widget.initialDate,
                        fontSize: _fontSize,
                      ),
                    ),
                  );
                }
              },
              onOpenNovenas: () {
                final router = GoRouter.maybeOf(context);
                if (router != null) {
                  router.push(AppRoutes.novenas);
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          NovenasScreen(referenceDate: widget.initialDate),
                    ),
                  );
                }
              },
            )
          : null,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _currentTab,
              onDestinationSelected: _onTabSelected,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.church_outlined),
                  selectedIcon: Icon(Icons.church),
                  label: 'Missal',
                ),
                NavigationDestination(
                  icon: Icon(Icons.volunteer_activism_outlined),
                  selectedIcon: Icon(Icons.volunteer_activism),
                  label: 'Prayers',
                ),
                NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book),
                  label: 'Bible',
                ),
                NavigationDestination(
                  icon: Icon(Icons.library_books_outlined),
                  selectedIcon: Icon(Icons.library_books),
                  label: 'Library',
                ),
              ],
            ),
    );

    return PopScope(
      canPop: !_canHandleHomeBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleHomeBackPress();
        }
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.slash): () {
            final primaryFocus = FocusManager.instance.primaryFocus;
            final isEditableFocused =
                primaryFocus?.context?.widget is EditableText;
            if (!isEditableFocused) {
              _openUnifiedSearch(
                initialCorpus: _defaultSearchCorpusForActiveTab,
              );
            }
          },
        },
        child: Focus(autofocus: true, child: scaffold),
      ),
    );
  }

  Widget _buildDrawerSectionHeader(BuildContext context, String label) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          SafeArea(
            bottom: false,
            child: Container(
              height: 160.0,
              margin: const EdgeInsets.only(bottom: 8.0),
              padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
              alignment: AlignmentDirectional.bottomStart,
              child: Text(
                'Menu',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
          ),
          ListTile(
            key: const Key('drawer_search_tile'),
            leading: const Icon(Icons.search),
            title: const Text('Search'),
            onTap: () {
              Navigator.pop(context); // Close drawer
              _openUnifiedSearch(initialCorpus: null);
            },
          ),
          const Divider(height: 1),
          _buildDrawerSectionHeader(context, 'SACRAMENTS'),
          ListTile(
            key: const Key('drawer_examination_tile'),
            leading: const Icon(Icons.fact_check_outlined),
            title: const Text('Examination of Conscience'),
            onTap: () {
              final router = GoRouter.maybeOf(context);
              Navigator.pop(context); // Close drawer
              if (router != null) {
                router.push(AppRoutes.examination);
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ExaminationOfConscienceScreen(),
                  ),
                );
              }
            },
          ),
          ListTile(
            key: const Key('drawer_confirmation_tile'),
            leading: const Icon(Icons.psychology_alt_outlined),
            title: const Text('Confirmation Discernment'),
            onTap: () {
              final router = GoRouter.maybeOf(context);
              Navigator.pop(context); // Close drawer
              if (router != null) {
                router.push(AppRoutes.discernment);
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ConfirmationDiscernmentScreen(),
                  ),
                );
              }
            },
          ),
          const Divider(height: 1),
          _buildDrawerSectionHeader(context, 'DATABASES'),
          ListTile(
            key: const Key('drawer_saints_tile'),
            leading: const Icon(Icons.groups_rounded),
            title: const Text('Communion of Saints'),
            onTap: () {
              final router = GoRouter.maybeOf(context);
              Navigator.pop(context); // Close drawer
              if (router != null) {
                router.push(AppRoutes.saints);
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SaintsScreen()),
                );
              }
            },
          ),
          ListTile(
            key: const Key('drawer_bible_notes_tile'),
            leading: const Icon(Icons.edit_note_rounded),
            title: const Text('Notes and Favorites'),
            onTap: () {
              final router = GoRouter.maybeOf(context);
              Navigator.pop(context); // Close drawer

              if (router != null) {
                router.push(AppRoutes.notes);
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BibleNotesScreen(),
                  ),
                );
              }
            },
          ),
          const Divider(height: 1),
          ListTile(
            key: const Key('drawer_settings_tile'),
            leading: const Icon(Icons.settings),
            title: const Text('Settings'),
            onTap: () {
              final router = GoRouter.maybeOf(context);
              Navigator.pop(context); // Close drawer
              if (router != null) {
                router.push(AppRoutes.settings).then((_) {
                  _loadData();
                });
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SettingsScreen(),
                  ),
                ).then((_) {
                  _loadData();
                });
              }
            },
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _onVersionTileTap,
            child: ListTile(
              key: const Key('drawer_version_tile'),
              leading: const Icon(Icons.info_outline),
              title: Text(AppVersion.display),
              enabled: false,
            ),
          ),
        ],
      ),
    );
  }
}
