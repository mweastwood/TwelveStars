import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:twelve_stars/logic/bible_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/widgets/home_language_selector_card.dart';
import 'package:twelve_stars/widgets/collapsible_selector_bar.dart';
import 'package:twelve_stars/widgets/reader/reader_text_options_sheet.dart';
import 'package:twelve_stars/screens/rosary_screen.dart';
import 'package:twelve_stars/screens/bible_tab.dart';
import 'package:twelve_stars/screens/missal_tab.dart';
import 'package:twelve_stars/screens/prayers_tab.dart';
import 'package:twelve_stars/screens/library_tab.dart';
import 'package:twelve_stars/screens/saints_screen.dart';
import 'package:twelve_stars/screens/confirmation_discernment_screen.dart';
import 'package:twelve_stars/screens/bible_notes_screen.dart';
import 'package:twelve_stars/screens/settings_screen.dart';
import 'package:twelve_stars/logic/utils/layout_breakpoints.dart';
import 'package:twelve_stars/logic/utils/app_version.dart';

class HomeScreen extends StatefulWidget {
  final DateTime? initialDate;
  final int? selectedTab;
  final BibleDeepLinkTarget? initialBibleTarget;

  const HomeScreen({
    super.key,
    this.initialDate,
    this.selectedTab,
    this.initialBibleTarget,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, UserSettingsStateMixin<HomeScreen> {
  late int _currentTab;
  PrayerLanguage _primaryLanguage = PrayerLanguage.english;
  PrayerLanguage? _compareLanguage = PrayerLanguage.latin;
  bool _showBibleTranslationSelectors = false;
  List<Prayer>? _prayers;
  bool _loading = true;
  String? _error;
  UserSettings? _settings;
  double _fontSize = kDefaultReaderFontSize;

  bool _isSearching = false;
  String _searchQuery = '';
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;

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
    _searchController.dispose();
    _searchFocusNode.dispose();
    _languageSelectorController.dispose();
    _prayersScrollController.dispose();
    _missalScrollController.dispose();
    super.dispose();
  }

  void _openSearch() {
    setState(() {
      _isSearching = true;
    });
    _searchFocusNode.requestFocus();
  }

  void _closeSearch() {
    setState(() {
      _isSearching = false;
      _searchQuery = '';
      _searchController.clear();
    });
  }

  @override
  void initState() {
    super.initState();
    _currentTab = widget.selectedTab ?? 0;
    _fontSize = sanitizeReaderFontSize(currentSettings.fontSize);
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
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
      _currentTab = nextTab;
      if (nextTab != 1 && _isSearching) {
        _isSearching = false;
        _searchQuery = '';
        _searchController.clear();
      }
    }
    if (widget.initialBibleTarget != null &&
        widget.initialBibleTarget != oldWidget.initialBibleTarget) {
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
    setState(() {
      _currentTab = index;
      if (index != 1 && _isSearching) {
        _closeSearch();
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

    setState(() {
      _currentTab = 2;
      if (_isSearching) {
        _closeSearch();
      }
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

  void _navigateToBibleFavorite(FavoritePassage fav) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(AppRoutes.biblePathForFavorite(fav));
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    if (_isSearching) _closeSearch();
    setState(() => _currentTab = 2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bibleTabKey.currentState?.navigateToFavorite(fav);
    });
  }

  void _navigateToBibleComment(UserComment comment) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(AppRoutes.biblePathForComment(comment));
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
    if (_isSearching) _closeSearch();
    setState(() => _currentTab = 2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bibleTabKey.currentState?.navigateToComment(comment);
    });
  }

  Widget _buildActiveTab(ThemeData theme, {required bool isWide}) {
    switch (_currentTab) {
      case 0:
        return MissalTab(
          primaryLanguage: _primaryLanguage,
          compareLanguage: _compareLanguage,
          initialDate: widget.initialDate,
          languageSelectorAnimation: _languageSelectorController.animation,
          scrollController: _missalScrollController,
          fontSize: _fontSize,
          onOpenReadingInBible: _openReadingInBible,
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
          searchQuery: _searchQuery,
          onClearSearch: () {
            setState(() {
              _searchController.clear();
              _searchQuery = '';
            });
          },
          scrollController: _prayersScrollController,
          languageSelectorAnimation: _languageSelectorController.animation,
          topSpacerHeight: _kLanguageSelectorTopSpacerHeight,
          isWide: isWide,
        );
      case 2:
        return BibleTab(key: _bibleTabKey, fontSize: _fontSize);
      case 3:
        return LibraryTab(
          controller: _libraryTabController,
          onSelectBibleFavorite: _navigateToBibleFavorite,
          onSelectBibleComment: _navigateToBibleComment,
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
      drawer: _buildDrawer(context),
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                style: TextStyle(color: theme.colorScheme.onSurface),
                decoration: const InputDecoration(
                  hintText: 'Search prayers...',
                  border: InputBorder.none,
                ),
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val;
                  });
                },
              )
            : const Text('Twelve Stars'),
        leading: _isSearching
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _closeSearch,
              )
            : null,
        actions: [
          if (_isSearching)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                });
                _searchFocusNode.requestFocus();
              },
            )
          else if (_currentTab == 0 ||
              _currentTab == 1 ||
              _currentTab == 2) ...[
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
            if (_currentTab == 1)
              IconButton(
                icon: const Icon(Icons.search),
                tooltip: 'Search prayers',
                onPressed: _openSearch,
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
              key: const Key('library_saved_appbar_button'),
              icon: const Icon(Icons.edit_note_rounded),
              tooltip: 'Notes & Favorites',
              onPressed: () {
                _libraryTabController.openNotesScreen();
              },
            ),
          ],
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
          ? FloatingActionButton.extended(
              heroTag: 'start_rosary_fab',
              onPressed: () {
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
              icon: const Icon(Icons.grain),
              label: const Text('Start Rosary'),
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

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.slash): () {
          final primaryFocus = FocusManager.instance.primaryFocus;
          final isEditableFocused =
              primaryFocus?.context?.widget is EditableText;
          if (_currentTab == 1 && !_isSearching && !isEditableFocused) {
            _openSearch();
          }
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_isSearching) {
            _closeSearch();
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: PopScope(
          canPop: !_isSearching,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            if (_isSearching) {
              _closeSearch();
            }
          },
          child: scaffold,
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
          DrawerHeader(
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                'Menu',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
          ),
          ListTile(
            key: const Key('drawer_saints_tile'),
            leading: const Icon(Icons.workspace_premium_outlined),
            title: const Text('Saint Database'),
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
          ListTile(
            key: const Key('drawer_bible_notes_tile'),
            leading: const Icon(Icons.edit_note_rounded),
            title: const Text('Notes & Favorites'),
            onTap: () {
              final router = GoRouter.maybeOf(context);
              final initialCorpus = _currentTab == 3
                  ? NotesCorpus.library
                  : NotesCorpus.bible;
              Navigator.pop(context); // Close drawer

              if (router != null) {
                router.push(
                  AppRoutes.notes,
                  extra: BibleNotesRouteExtra(
                    initialCorpus: initialCorpus,
                    onSelectFavorite: _navigateToBibleFavorite,
                    onSelectComment: _navigateToBibleComment,
                  ),
                );
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BibleNotesScreen(
                      initialCorpus: initialCorpus,
                      onSelectFavorite: _navigateToBibleFavorite,
                      onSelectComment: _navigateToBibleComment,
                    ),
                  ),
                );
              }
            },
          ),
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
          const Divider(),
          ListTile(
            key: const Key('drawer_version_tile'),
            leading: const Icon(Icons.info_outline),
            title: Text(AppVersion.display),
            enabled: false,
          ),
        ],
      ),
    );
  }
}
