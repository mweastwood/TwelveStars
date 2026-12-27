import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/bible_metadata.dart';
import 'package:twelve_stars/logic/confirmation_discernment.dart';
import 'package:twelve_stars/logic/discernment/confirmation_guide_data.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/logic/thematic_database.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/screens/saints_screen.dart';
import 'package:twelve_stars/screens/thematic_quote_browser_screen.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_champion_view.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_hub_view.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_quiz_view.dart';
import 'package:twelve_stars/widgets/discernment/confirmation_tournament_view.dart';

enum DiscernmentStage { hub, quiz, tournament, champion }

/// Cohesive Confirmation Discernment experience combining introductory
/// catechesis, the Seven Gifts of the Holy Spirit, a vertical Scripture &
/// Church Fathers quote reader, preparatory prayer, a 14-question spiritual
/// profile quiz, and a 16-saint head-to-head patron tournament.
class ConfirmationDiscernmentScreen extends StatefulWidget {
  final List<DiscernmentQuestion>? initialQuestions;
  final DiscernmentStage initialStage;
  final void Function(BiblePassageLink link)? onOpenBibleLink;

  const ConfirmationDiscernmentScreen({
    super.key,
    this.initialQuestions,
    this.initialStage = DiscernmentStage.hub,
    this.onOpenBibleLink,
  });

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
    _stage = widget.initialStage;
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
      _tournament = null;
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
    if (widget.onOpenBibleLink != null) {
      widget.onOpenBibleLink!(link);
      return;
    }
    final normalized = link.bookName.trim().toLowerCase();
    BibleBook? matched;
    for (final book in catholicBooks) {
      if (book.bookName.toLowerCase() == normalized) {
        matched = book;
        break;
      }
    }
    if (matched == null) return;
    final router = GoRouter.maybeOf(context);
    final path = AppRoutes.biblePath(
      bookSlug: AppRoutes.bookSlug(matched),
      chapter: link.chapter,
      verse: link.startVerse,
      endVerse: link.endVerse,
    );
    if (router != null) {
      router.go(path);
    }
  }

  void _openQuoteReader(ConfirmationQuoteStreamMode mode) {
    late final Widget reader;
    switch (mode) {
      case ConfirmationQuoteStreamMode.scriptureAndFathers:
        reader = ThematicQuoteBrowserScreen(
          initialThemeId: 'sacraments.confirmation',
          curatedPassages: ConfirmationGuideData.scripturePassages,
          customStreamTitle: 'Confirmation: Scripture & Fathers',
          onOpenBibleLink: _openBibleLink,
        );
      case ConfirmationQuoteStreamMode.scriptureOnly:
        reader = ThematicQuoteBrowserScreen(
          initialThemeId: 'sacraments.confirmation',
          curatedPassages: ConfirmationGuideData.scripturePassages,
          curatedPassagesOnly: true,
          customStreamTitle: 'Confirmation Scripture',
          onOpenBibleLink: _openBibleLink,
        );
      case ConfirmationQuoteStreamMode.patristicConfirmation:
        reader = ThematicQuoteBrowserScreen(
          initialThemeId: 'sacraments.confirmation',
          onOpenBibleLink: _openBibleLink,
        );
      case ConfirmationQuoteStreamMode.holySpiritAndGrace:
        reader = ThematicQuoteBrowserScreen(
          initialThemeId: 'theology.holy_spirit_grace',
          onOpenBibleLink: _openBibleLink,
        );
    }

    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => reader));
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

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Confirmation Discernment')),
        body: const Center(child: CircularProgressIndicator()),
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
        stageView = ConfirmationHubView(
          saintCount: _allSaints.length,
          confirmationPatristicCount: _confirmationPatristicCount,
          holySpiritPassageCount: _holySpiritPassageCount,
          activeTournament: _tournament,
          onStartQuiz: _startFreshQuiz,
          onResumeTournament: _tournament != null && !_tournament!.isComplete
              ? _resumeTournament
              : null,
          onViewChampion: _tournament?.champion != null
              ? _resumeTournament
              : null,
          onOpenQuoteReader: _openQuoteReader,
          onOpenBibleLink: _openBibleLink,
          onBrowseSaints: _openSaintsScreen,
        );
      case DiscernmentStage.quiz:
        stageView = ConfirmationQuizView(
          questions: _activeQuestions,
          onRestart: _startFreshQuiz,
          onComplete: _startTournament,
          onBackToHub: backToHubCallback,
        );
      case DiscernmentStage.tournament:
        final tournament = _tournament;
        if (tournament == null) return const SizedBox.shrink();
        stageView = ConfirmationTournamentView(
          tournament: tournament,
          onSelectWinner: _selectWinner,
          onBackToHub: backToHubCallback,
        );
      case DiscernmentStage.champion:
        final tournament = _tournament;
        if (tournament == null) return const SizedBox.shrink();
        stageView = ConfirmationChampionView(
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
