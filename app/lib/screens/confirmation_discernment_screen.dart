import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/confirmation_discernment.dart';
import 'package:twelve_stars/logic/discernment/confirmation_guide_data.dart';
import 'package:twelve_stars/logic/library_database.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/screens/library_reader_screen.dart';
import 'package:twelve_stars/screens/saints_screen.dart';
import 'package:twelve_stars/screens/thematic_quote_browser_screen.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_champion_view.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_hub_view.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_quiz_view.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_tournament_view.dart';
import 'package:twelve_stars/widgets/saint_details_sheet.dart';

enum DiscernmentStage { hub, quiz, tournament, champion }

/// Cohesive 5-part Confirmation Discernment experience combining:
/// 1. What Is Confirmation (catechesis, Mass mechanics, Bible & Library texts)
/// 2. Prayer for Confirmation Discernment
/// 3. Faith & Reason (3-step case: God Exists -> Why Christ -> Why Catholic)
/// 4. The Seven Gifts of Confirmation
/// 5. Selecting a Patron Saint (14-question profile quiz & 16-saint tournament)
class ConfirmationDiscernmentScreen extends StatefulWidget {
  final List<DiscernmentQuestion>? initialQuestions;
  final DiscernmentStage initialStage;
  final void Function(BiblePassageLink link)? onOpenBibleLink;
  final void Function(ConfirmationLibraryLink link)? onOpenLibraryLink;

  const ConfirmationDiscernmentScreen({
    super.key,
    this.initialQuestions,
    this.initialStage = DiscernmentStage.hub,
    this.onOpenBibleLink,
    this.onOpenLibraryLink,
  }) : assert(
         initialStage == DiscernmentStage.hub ||
             initialStage == DiscernmentStage.quiz,
         'initialStage must be hub or quiz because tournament state is created after completing the quiz',
       );

  @override
  State<ConfirmationDiscernmentScreen> createState() =>
      _ConfirmationDiscernmentScreenState();
}

class _ConfirmationDiscernmentScreenState
    extends State<ConfirmationDiscernmentScreen> {
  List<Saint> _allSaints = [];
  bool _loading = true;
  String? _error;

  late DiscernmentStage _stage;
  List<DiscernmentQuestion> _activeQuestions = [];
  TournamentState? _tournament;
  int? _confirmationPatristicCount;
  int? _holySpiritPassageCount;

  @override
  void initState() {
    super.initState();
    _stage =
        (widget.initialStage == DiscernmentStage.hub ||
            widget.initialStage == DiscernmentStage.quiz)
        ? widget.initialStage
        : DiscernmentStage.hub;
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final saints = await SaintDatabase.loadSaints();
      final questions =
          widget.initialQuestions ??
          ConfirmationDiscernmentEngine.selectQuestions(count: 14);
      int? confirmationCount;
      int? spiritCount;
      try {
        final counts = await ThematicHelper.getThemeCounts();
        final c = counts['sacraments.confirmation'] ?? 0;
        final h = counts['theology.holy_spirit_grace'] ?? 0;
        if (c > 0) confirmationCount = c;
        if (h > 0) spiritCount = h;
      } catch (_) {
        // Non-fatal: fallback subtitles render gracefully without counts.
      }
      if (mounted) {
        setState(() {
          _allSaints = saints;
          _activeQuestions = questions;
          _confirmationPatristicCount = confirmationCount;
          _holySpiritPassageCount = spiritCount;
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

  void _startFreshQuiz() {
    setState(() {
      _stage = DiscernmentStage.quiz;
      _activeQuestions =
          widget.initialQuestions ??
          ConfirmationDiscernmentEngine.selectQuestions(count: 14);
      // Preserve any existing _tournament until a new quiz completes so
      // backing out to the Hub never accidentally discards session progress.
    });
  }

  void _returnToHub() {
    setState(() {
      _stage = DiscernmentStage.hub;
    });
  }

  void _resumeTournament() {
    if (_tournament == null) return;
    setState(() {
      _stage = _tournament!.isComplete
          ? DiscernmentStage.champion
          : DiscernmentStage.tournament;
    });
  }

  void _startTournament(Map<String, int> selectedAnswers) {
    if (_allSaints.isEmpty) return;

    final userVector = ConfirmationDiscernmentEngine.calculateUserVector(
      selectedAnswers,
      _activeQuestions,
    );

    final seeds = ConfirmationDiscernmentEngine.generateTournamentSeeds(
      allSaints: _allSaints,
      userVector: userVector,
      noiseMagnitude: 0.08,
    );

    final tournament = ConfirmationDiscernmentEngine.createTournament(seeds);

    setState(() {
      _tournament = tournament;
      _stage = DiscernmentStage.tournament;
    });
  }

  void _selectWinner(TournamentSeed winner) {
    if (_tournament == null) return;

    setState(() {
      _tournament!.recordWinner(winner);
      if (_tournament!.isComplete) {
        _stage = DiscernmentStage.champion;
      }
    });
  }

  void _openBibleLink(BiblePassageLink link) {
    AppRoutes.openBiblePassageLink(
      context,
      link,
      onOpenBibleLink: widget.onOpenBibleLink,
    );
  }

  void _openLibraryLink(ConfirmationLibraryLink link) {
    if (widget.onOpenLibraryLink != null) {
      widget.onOpenLibraryLink!(link);
      return;
    }

    final book = LibraryHelper.findBookById(link.bookId);
    if (book == null) return;

    final resolvedVol = book.resolveVolume(volumeKey: link.volumeKey);
    final effectiveVolumeKey = resolvedVol?.volumeKey ?? link.volumeKey;
    final effectiveAssetPath = resolvedVol?.assetPath ?? book.defaultAssetPath;
    final webTarget = book.resolveWebTarget(
      volumeKey: effectiveVolumeKey,
      assetPath: effectiveAssetPath,
    );
    final router = GoRouter.maybeOf(context);

    final directWebUrl = (link.webUrl != null && link.webUrl!.isNotEmpty)
        ? link.webUrl
        : webTarget?.url;
    if (directWebUrl != null) {
      final webTitle = webTarget?.title ?? book.title;
      if (router != null) {
        router.push(
          AppRoutes.libraryWebPath(
            directWebUrl,
            title: webTitle,
            paragraph: link.webParagraph,
          ),
        );
      } else {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => WebsiteViewerScreen(
              title: webTitle,
              url: directWebUrl,
              scrollToParagraph: link.webParagraph,
            ),
          ),
        );
      }
      return;
    }

    if (effectiveAssetPath == null) return;

    if (router != null) {
      router.push(
        AppRoutes.libraryBookPath(
          book.id,
          volumeKey: effectiveVolumeKey,
          sectionId: link.sectionId,
          itemIndex: link.itemIndex,
        ),
        extra: LibraryReaderRouteExtra(
          bookItem: book,
          initialVolumeKey: effectiveVolumeKey,
          initialAssetPath: effectiveAssetPath,
          initialSectionId: link.sectionId,
          initialItemIndex: link.itemIndex,
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LibraryReaderScreen(
            bookItem: book,
            initialVolumeKey: effectiveVolumeKey,
            initialAssetPath: effectiveAssetPath,
            initialSectionId: link.sectionId,
            initialItemIndex: link.itemIndex,
          ),
        ),
      );
    }
  }

  void _openQuoteReader(ConfirmationQuoteStreamMode mode) {
    final String themeId;
    List<ThematicPassage>? curatedPassages;
    var curatedPassagesOnly = false;
    String? customStreamTitle;

    switch (mode) {
      case ConfirmationQuoteStreamMode.scriptureAndFathers:
        themeId = 'sacraments.confirmation';
        curatedPassages = ConfirmationGuideData.scripturePassages;
        customStreamTitle = 'Confirmation: Scripture & Fathers';
      case ConfirmationQuoteStreamMode.scriptureOnly:
        themeId = 'sacraments.confirmation';
        curatedPassages = ConfirmationGuideData.scripturePassages;
        curatedPassagesOnly = true;
        customStreamTitle = 'Confirmation Scripture';
      case ConfirmationQuoteStreamMode.patristicConfirmation:
        themeId = 'sacraments.confirmation';
      case ConfirmationQuoteStreamMode.holySpiritAndGrace:
        themeId = 'theology.holy_spirit_grace';
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(
        AppRoutes.libraryThemePath(themeId),
        extra: ThematicBrowserRouteExtra(
          curatedPassages: curatedPassages,
          curatedPassagesOnly: curatedPassagesOnly,
          customStreamTitle: customStreamTitle,
          onOpenBibleLink: widget.onOpenBibleLink,
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ThematicQuoteBrowserScreen(
          initialThemeId: themeId,
          curatedPassages: curatedPassages,
          curatedPassagesOnly: curatedPassagesOnly,
          customStreamTitle: customStreamTitle,
          onOpenBibleLink: widget.onOpenBibleLink,
        ),
      ),
    );
  }

  void _openSaintsScreen() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(AppRoutes.saints);
    } else {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SaintsScreen()));
    }
  }

  bool _isOpeningSaint = false;

  Future<void> _openSaintById(String saintId) async {
    if (_isOpeningSaint) return;
    _isOpeningSaint = true;
    try {
      Saint? saint;
      for (final s in _allSaints) {
        if (s.id == saintId) {
          saint = s;
          break;
        }
      }
      saint ??= await SaintDatabase.getSaintById(saintId);
      if (!mounted ||
          saint == null ||
          !(ModalRoute.of(context)?.isCurrent ?? false)) {
        return;
      }
      await SaintDetailsSheet.show(context, saint);
    } catch (_) {
      // Non-fatal: ignore transient asset/DB lookup failures.
    } finally {
      _isOpeningSaint = false;
    }
  }

  Widget _buildHubView() {
    return ConfirmationHubView(
      saintCount: _allSaints.length,
      confirmationPatristicCount: _confirmationPatristicCount,
      holySpiritPassageCount: _holySpiritPassageCount,
      activeTournament: _tournament,
      onStartQuiz: _startFreshQuiz,
      onResumeTournament: _tournament != null && !_tournament!.isComplete
          ? _resumeTournament
          : null,
      onViewChampion: _tournament?.champion != null ? _resumeTournament : null,
      onOpenQuoteReader: _openQuoteReader,
      onOpenBibleLink: _openBibleLink,
      onOpenLibraryLink: _openLibraryLink,
      onOpenSaintById: _openSaintById,
      onBrowseSaints: _openSaintsScreen,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Confirmation Discernment')),
        body: const Center(child: AppProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Confirmation Discernment')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error: $_error'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _loading = true;
                    _error = null;
                  });
                  _initialize();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final backToHubCallback = widget.initialStage == DiscernmentStage.hub
        ? _returnToHub
        : null;

    Widget stageView;
    switch (_stage) {
      case DiscernmentStage.hub:
        stageView = _buildHubView();
      case DiscernmentStage.quiz:
        stageView = ConfirmationQuizView(
          questions: _activeQuestions,
          onRestart: _startFreshQuiz,
          onComplete: _startTournament,
          onBackToHub: backToHubCallback,
        );
      case DiscernmentStage.tournament:
        final tournament = _tournament;
        stageView = tournament == null
            ? _buildHubView()
            : ConfirmationTournamentView(
                tournament: tournament,
                onSelectWinner: _selectWinner,
                onBackToHub: backToHubCallback,
              );
      case DiscernmentStage.champion:
        final tournament = _tournament;
        stageView = tournament == null
            ? _buildHubView()
            : ConfirmationChampionView(
                tournament: tournament,
                onRestart: _startFreshQuiz,
                onBackToHub: backToHubCallback,
              );
    }

    final canPopDirectly =
        _stage == DiscernmentStage.hub ||
        widget.initialStage != DiscernmentStage.hub;

    return PopScope(
      canPop: canPopDirectly,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _stage != DiscernmentStage.hub) {
          _returnToHub();
        }
      },
      child: stageView,
    );
  }
}
