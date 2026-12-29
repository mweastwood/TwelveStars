import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/novenas/novena_database.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';
import 'package:twelve_stars/logic/prayer_database.dart';
import 'package:twelve_stars/logic/prayers.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/screens/website_viewer_screen.dart';
import 'package:twelve_stars/widgets/novenas/novena_avatar.dart';
import 'package:twelve_stars/widgets/saint_details_sheet.dart';

/// Unified 9-day Novena reader & tracker supporting both built-in classic
/// novenas (with Historical Origin & Context and full daily meditations/prayers)
/// and Pray More Novenas links (with direct Day-N jump and sticky checkoff bar).
class NovenaDetailScreen extends StatefulWidget {
  final Novena? novena;
  final String? novenaId;

  const NovenaDetailScreen({super.key, this.novena, this.novenaId})
    : assert(novena != null || novenaId != null);

  /// Derives the bundled closing prayer IDs that match [novena.closingNote].
  @visibleForTesting
  static List<String> closingPrayerIdsFor(Novena novena) {
    final note = (novena.closingNote ?? '').toLowerCase();
    if (note.isEmpty) return const [];
    final ids = <String>[];
    if (note.contains('angelus')) ids.add('angelus');
    if (note.contains('hail, holy queen') || note.contains('salve regina')) {
      ids.add('hail_holy_queen');
    }
    if (note.contains('our father')) ids.add('our_father');
    if (note.contains('hail mary')) ids.add('hail_mary');
    if (note.contains('glory be')) ids.add('glory_be');
    return ids;
  }

  @override
  State<NovenaDetailScreen> createState() => _NovenaDetailScreenState();
}

class _NovenaDetailScreenState extends State<NovenaDetailScreen> {
  Novena? _novena;
  Saint? _linkedSaint;
  List<Prayer> _closingPrayers = const [];
  PrayerLanguage _prayerLanguage = PrayerLanguage.english;
  double _fontSize = 16.0;
  bool _loading = true;
  int _selectedDay = 1;
  bool _originExpanded = false;
  bool _closingExpanded = false;
  int _initVersion = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(covariant NovenaDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldKey = oldWidget.novena?.id ?? oldWidget.novenaId;
    final newKey = widget.novena?.id ?? widget.novenaId;
    if (oldKey != newKey) {
      setState(() {
        _loading = true;
        _novena = null;
        _linkedSaint = null;
        _closingPrayers = const [];
        _closingExpanded = false;
      });
      _init();
    }
  }

  Future<void> _init() async {
    final version = ++_initVersion;
    Novena? novena = widget.novena;
    if (novena == null && widget.novenaId != null) {
      try {
        novena = await NovenaDatabase.findById(widget.novenaId!);
      } catch (_) {
        novena = null;
      }
    }

    try {
      await NovenaTrackerController.instance.load();
    } catch (_) {
      // Allow reading novena content even if tracker storage is unavailable.
    }

    Saint? saint;
    if (novena?.saintId != null && novena!.saintId!.isNotEmpty) {
      try {
        final saints = await SaintDatabase.loadSaints();
        saint = saints.cast<Saint?>().firstWhere(
          (s) => s?.id == novena!.saintId,
          orElse: () => null,
        );
      } catch (_) {}
    }

    final settings = await UserSettingsController.instance.load().catchError(
      (_) => UserSettings(),
    );

    List<Prayer> closing = const [];
    if (novena != null && novena.isClassic) {
      final wanted = NovenaDetailScreen.closingPrayerIdsFor(novena);
      if (wanted.isNotEmpty) {
        try {
          final all = await PrayerDatabase.loadPrayers();
          closing = wanted
              .map(
                (id) => all.cast<Prayer?>().firstWhere(
                  (p) => p?.prayerId == id,
                  orElse: () => null,
                ),
              )
              .whereType<Prayer>()
              .toList(growable: false);
        } catch (_) {}
      }
    }

    if (!mounted || version != _initVersion) return;
    final progress = novena != null
        ? NovenaTrackerController.instance.progressFor(novena.id)
        : null;
    final initialDay = progress != null ? progress.nextIncompleteDay : 1;

    setState(() {
      _novena = novena;
      _linkedSaint = saint;
      _closingPrayers = closing;
      _prayerLanguage = settings.primaryLanguage;
      _fontSize = settings.fontSize;
      _selectedDay = initialDay;
      // Show Historical Origin expanded by default when starting fresh on Day 1.
      _originExpanded = progress == null && novena?.origin != null;
      _loading = false;
    });
  }

  Future<void> _editIntention(Novena novena, String current) async {
    final saved = await showDialog<String>(
      context: context,
      builder: (_) => _IntentionDialog(initialText: current),
    );
    if (saved == null || !mounted) return;
    await NovenaTrackerController.instance.startOrUpdateIntention(
      novena.id,
      intention: saved,
      initialDay: _selectedDay,
    );
  }

  Future<void> _toggleDayComplete(Novena novena, int day) async {
    final wasDone =
        NovenaTrackerController.instance
            .progressFor(novena.id)
            ?.completedDays
            .contains(day) ??
        false;
    final updated = await NovenaTrackerController.instance.toggleDayComplete(
      novena.id,
      day,
    );
    if (!mounted) return;
    setState(() {
      _selectedDay = updated.currentDay;
    });
    if (!wasDone && updated.isComplete) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'All 9 days of ${novena.title} completed! Deo gratias.',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _openPrayMoreNovenas(
    Novena novena,
    int day,
    NovenaProgress? progress,
  ) async {
    final url = novena.urlForDay(day);
    if (url == null) return;
    // Ensure the novena is tracked once the user begins praying it.
    if (progress == null) {
      await NovenaTrackerController.instance.startOrUpdateIntention(
        novena.id,
        initialDay: day,
      );
    }
    if (!mounted) return;

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push(AppRoutes.novenaDayPath(novena.id, day), extra: novena);
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => NovenaWebDayScreen(novena: novena, day: day),
        ),
      );
    }
    if (!mounted) return;
    final updated = NovenaTrackerController.instance.progressFor(novena.id);
    if (updated != null) {
      setState(() {
        _selectedDay = updated.currentDay;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.novena?.title ?? 'Novena')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final novena = _novena;
    if (novena == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Novena')),
        body: const Center(child: Text('Novena not found.')),
      );
    }

    final goldColor = theme.brightness == Brightness.dark
        ? const Color(0xFFDFB55B)
        : const Color(0xFFA87412);
    final successColor = theme.brightness == Brightness.dark
        ? const Color(0xFF6EC484)
        : const Color(0xFF2E6F40);

    return ValueListenableBuilder<Map<String, NovenaProgress>>(
      valueListenable: NovenaTrackerController.instance.trackers,
      builder: (context, map, _) {
        final progress = map[novena.id];
        final completedDays = progress?.completedDays ?? const <int>{};
        final isDayDone = completedDays.contains(_selectedDay);
        final isAllComplete = progress?.isComplete ?? false;
        final intention = progress?.intention ?? '';
        final dayData = novena.dayContent(_selectedDay);

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 4,
            title: Row(
              children: [
                if (NovenaAvatar.hasSprite(novena)) ...[
                  NovenaAvatar(novena: novena, size: 36, borderRadius: 10),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        novena.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${novena.sourceLabel} · ${novena.feastLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              if (progress != null)
                PopupMenuButton<String>(
                  key: const Key('novena_detail_menu'),
                  onSelected: (value) async {
                    if (value == 'restart') {
                      await NovenaTrackerController.instance.restart(novena.id);
                      if (mounted) setState(() => _selectedDay = 1);
                    } else if (value == 'remove') {
                      await NovenaTrackerController.instance.remove(novena.id);
                      if (mounted) setState(() => _selectedDay = 1);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'restart',
                      child: Row(
                        children: [
                          Icon(Icons.replay_rounded, size: 18),
                          SizedBox(width: 8),
                          Text('Start Over (Day 1)'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'remove',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded, size: 18),
                          SizedBox(width: 8),
                          Text('Remove from Active'),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
          body: Column(
            children: [
              // Interactive Day 1-9 Strip
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(
                    bottom: BorderSide(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: 0.5,
                      ),
                    ),
                  ),
                ),
                child: Row(
                  children: List.generate(novena.totalDays, (idx) {
                    final dayNum = idx + 1;
                    final done = completedDays.contains(dayNum);
                    final selected = dayNum == _selectedDay;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: idx == novena.totalDays - 1 ? 0 : 4,
                        ),
                        child: Material(
                          color: selected
                              ? theme.colorScheme.primary
                              : done
                              ? successColor.withValues(alpha: 0.16)
                              : theme.colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(10),
                          child: InkWell(
                            key: Key('novena_day_pill_$dayNum'),
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setState(() => _selectedDay = dayNum),
                            child: SizedBox(
                              height: 36,
                              child: Center(
                                child: done && !selected
                                    ? Icon(
                                        Icons.check_rounded,
                                        size: 16,
                                        color: successColor,
                                      )
                                    : Text(
                                        '$dayNum',
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: selected
                                                  ? theme.colorScheme.onPrimary
                                                  : theme
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                            ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    if (isAllComplete) ...[
                      Container(
                        key: const Key('novena_completed_banner'),
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: successColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.celebration_rounded,
                              color: successColor,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'All 9 days prayed! Deo gratias.',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: successColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () async {
                                await NovenaTrackerController.instance.restart(
                                  novena.id,
                                );
                                if (mounted) setState(() => _selectedDay = 1);
                              },
                              child: const Text('Pray Again'),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Collapsible Historical Origin & Context Card (Built-in Classics)
                    if (novena.origin != null) ...[
                      _HistoricalOriginCard(
                        origin: novena.origin!,
                        linkedSaint: _linkedSaint,
                        expanded: _originExpanded,
                        onToggle: () =>
                            setState(() => _originExpanded = !_originExpanded),
                        onViewSaint: _linkedSaint != null
                            ? () => SaintDetailsSheet.show(
                                context,
                                _linkedSaint!,
                                excludeNovenaId: novena.id,
                              )
                            : null,
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Private Intention Card
                    _IntentionCard(
                      intention: intention,
                      goldColor: goldColor,
                      onEdit: () => _editIntention(novena, intention),
                    ),
                    const SizedBox(height: 16),

                    if (novena.isClassic && dayData != null)
                      ..._buildClassicDayBody(
                        context,
                        novena,
                        dayData,
                        goldColor,
                      )
                    else
                      _buildPrayMoreNovenasCard(context, novena, progress),
                  ],
                ),
              ),
              // Sticky Bottom Checkoff Bar
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: theme.colorScheme.outlineVariant.withValues(
                          alpha: 0.5,
                        ),
                      ),
                    ),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: isDayDone
                        ? FilledButton.tonalIcon(
                            key: const Key('novena_complete_day_button'),
                            onPressed: () =>
                                _toggleDayComplete(novena, _selectedDay),
                            icon: Icon(
                              Icons.check_circle_rounded,
                              color: successColor,
                            ),
                            label: Text(
                              'Day $_selectedDay Prayed (Tap to Undo)',
                              style: TextStyle(color: successColor),
                            ),
                          )
                        : FilledButton.icon(
                            key: const Key('novena_complete_day_button'),
                            onPressed: () =>
                                _toggleDayComplete(novena, _selectedDay),
                            icon: const Icon(Icons.check_rounded),
                            label: Text('Mark Day $_selectedDay Complete'),
                          ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildClassicDayBody(
    BuildContext context,
    Novena novena,
    NovenaDay dayData,
    Color goldColor,
  ) {
    final theme = Theme.of(context);
    return [
      Text(
        'DAY ${dayData.day} — ${dayData.title.toUpperCase()}',
        key: const Key('novena_day_heading'),
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.6,
        ),
      ),
      const SizedBox(height: 10),
      SelectableText(
        dayData.meditation,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontSize: _fontSize,
          height: 1.65,
        ),
      ),
      if (dayData.practice != null && dayData.practice!.isNotEmpty) ...[
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.45,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PRACTICE',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 6),
              SelectableText(
                dayData.practice!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: (_fontSize - 1).clamp(12, 26),
                  height: 1.55,
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 16),
      Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DAILY PRAYER',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: goldColor,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 8),
              SelectableText(
                dayData.prayer,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: _fontSize,
                  height: 1.65,
                ),
              ),
              if (dayData.aspiration != null &&
                  dayData.aspiration!.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  dayData.aspiration!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      if (novena.closingNote != null && novena.closingNote!.isNotEmpty) ...[
        const SizedBox(height: 14),
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
            ),
          ),
          child: Column(
            children: [
              InkWell(
                key: const Key('novena_closing_prayers_toggle'),
                borderRadius: BorderRadius.circular(14),
                onTap: _closingPrayers.isNotEmpty
                    ? () => setState(() => _closingExpanded = !_closingExpanded)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          novena.closingNote!,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (_closingPrayers.isNotEmpty)
                        Icon(
                          _closingExpanded
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                        ),
                    ],
                  ),
                ),
              ),
              if (_closingExpanded && _closingPrayers.isNotEmpty) ...[
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final p in _closingPrayers) ...[
                        _ClosingPrayerBlock(
                          prayer: p,
                          language: _prayerLanguage,
                        ),
                        if (p != _closingPrayers.last)
                          const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ];
  }

  Widget _buildPrayMoreNovenasCard(
    BuildContext context,
    Novena novena,
    NovenaProgress? progress,
  ) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('novena_pmn_card'),
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            if (NovenaAvatar.hasSprite(novena)) ...[
              NovenaAvatar(novena: novena, size: 68, borderRadius: 18),
              const SizedBox(height: 14),
            ],
            Text(
              'Day $_selectedDay of ${novena.totalDays}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              novena.subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('novena_open_pmn_button'),
                onPressed: () =>
                    _openPrayMoreNovenas(novena, _selectedDay, progress),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text('Pray Day $_selectedDay on Pray More Novenas'),
              ),
            ),
            if (_linkedSaint != null) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                key: const Key('novena_view_saint_button'),
                onPressed: () => SaintDetailsSheet.show(
                  context,
                  _linkedSaint!,
                  excludeNovenaId: novena.id,
                ),
                icon: const Icon(Icons.person_outline_rounded, size: 18),
                label: Text('About ${_linkedSaint!.shortName}'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HistoricalOriginCard extends StatelessWidget {
  final NovenaOrigin origin;
  final Saint? linkedSaint;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback? onViewSaint;

  const _HistoricalOriginCard({
    required this.origin,
    required this.linkedSaint,
    required this.expanded,
    required this.onToggle,
    this.onViewSaint,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('novena_origin_card'),
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: const Key('novena_origin_toggle'),
            onTap: onToggle,
            child: Container(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.55,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  Icon(
                    Icons.history_edu_rounded,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'HISTORICAL ORIGIN & CONTEXT',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.6,
                          ),
                        ),
                        if (!expanded)
                          Text(
                            origin.era,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _OriginMetaRow(label: 'Source', value: origin.author),
                  const SizedBox(height: 4),
                  _OriginMetaRow(label: 'Origin', value: origin.era),
                  const SizedBox(height: 4),
                  _OriginMetaRow(label: 'Timing', value: origin.timing),
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  Text(
                    origin.story,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
                  ),
                  if (linkedSaint != null && onViewSaint != null) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (linkedSaint!.patronage != null &&
                            linkedSaint!.patronage!.isNotEmpty)
                          Expanded(
                            child: Text(
                              'Patronage: ${linkedSaint!.patronage}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        TextButton(
                          key: const Key('novena_origin_view_saint_button'),
                          onPressed: onViewSaint,
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('View Saint'),
                              SizedBox(width: 4),
                              Icon(Icons.arrow_forward, size: 14),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _OriginMetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _OriginMetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          TextSpan(text: value, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _IntentionCard extends StatelessWidget {
  final String intention;
  final Color goldColor;
  final VoidCallback onEdit;

  const _IntentionCard({
    required this.intention,
    required this.goldColor,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const Key('novena_intention_card'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: goldColor.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: goldColor.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'MY INTENTION',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: goldColor,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.7,
                ),
              ),
              InkWell(
                key: const Key('novena_edit_intention_button'),
                onTap: onEdit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Text(
                    intention.isEmpty ? 'Add' : 'Edit',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: goldColor,
                      fontWeight: FontWeight.bold,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            intention.isEmpty
                ? 'Tap Add to record a personal intention for these nine days.'
                : intention,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontStyle: FontStyle.italic,
              color: intention.isEmpty
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClosingPrayerBlock extends StatelessWidget {
  final Prayer prayer;
  final PrayerLanguage language;

  const _ClosingPrayerBlock({required this.prayer, required this.language});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trans =
        prayer.translations[language]?.firstOrNull ??
        prayer.translations[PrayerLanguage.english]?.firstOrNull;
    if (trans == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          trans.title,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          trans.text,
          style: theme.textTheme.bodySmall?.copyWith(height: 1.55),
        ),
      ],
    );
  }
}

class _IntentionDialog extends StatefulWidget {
  final String initialText;

  const _IntentionDialog({required this.initialText});

  @override
  State<_IntentionDialog> createState() => _IntentionDialogState();
}

class _IntentionDialogState extends State<_IntentionDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('My Intention'),
      content: TextField(
        key: const Key('novena_intention_text_field'),
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          hintText: 'Write a personal prayer intention…',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('novena_intention_save_button'),
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Deep-linkable web prayer viewer for a Pray More Novenas day, preserving the
/// sticky intention + day checkoff footer even across browser reloads.
class NovenaWebDayScreen extends StatefulWidget {
  final Novena? novena;
  final String? novenaId;
  final int day;

  const NovenaWebDayScreen({
    super.key,
    this.novena,
    this.novenaId,
    required this.day,
  }) : assert(novena != null || novenaId != null);

  @override
  State<NovenaWebDayScreen> createState() => _NovenaWebDayScreenState();
}

class _NovenaWebDayScreenState extends State<NovenaWebDayScreen> {
  Novena? _novena;
  bool _loading = true;
  bool _submitting = false;
  int _initVersion = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(covariant NovenaWebDayScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldKey = oldWidget.novena?.id ?? oldWidget.novenaId;
    final newKey = widget.novena?.id ?? widget.novenaId;
    if (oldKey != newKey) {
      setState(() {
        _loading = true;
        _novena = null;
        _submitting = false;
      });
      _init();
      return;
    }
    if (oldWidget.day != widget.day && _submitting) {
      setState(() => _submitting = false);
    }
    if (widget.novena != null && !identical(widget.novena, _novena)) {
      setState(() {
        _novena = widget.novena;
        _loading = false;
      });
    }
  }

  Future<void> _init() async {
    final version = ++_initVersion;
    Novena? novena = widget.novena;
    if (novena == null && widget.novenaId != null) {
      try {
        novena = await NovenaDatabase.findById(widget.novenaId!);
      } catch (_) {
        novena = null;
      }
    }
    try {
      await NovenaTrackerController.instance.load();
    } catch (_) {}
    if (!mounted || version != _initVersion) return;
    setState(() {
      _novena = novena;
      _loading = false;
    });
  }

  void _returnToNovena(BuildContext ctx, Novena novena) {
    if (Navigator.of(ctx).canPop()) {
      Navigator.of(ctx).pop();
      return;
    }
    GoRouter.maybeOf(ctx)?.go(AppRoutes.novenaDetailPath(novena.id));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text('Novena · Day ${widget.day}')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final novena = _novena;
    final url = novena?.urlForDay(widget.day);
    if (novena == null || url == null) {
      final hasNovena = novena != null;
      return Scaffold(
        appBar: AppBar(title: Text(novena?.title ?? 'Novena')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  hasNovena
                      ? 'This built-in novena is read directly inside Twelve Stars.'
                      : 'Novena day could not be loaded.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).pop();
                    } else {
                      GoRouter.maybeOf(context)?.go(
                        hasNovena
                            ? AppRoutes.novenaDetailPath(novena.id)
                            : AppRoutes.novenas,
                      );
                    }
                  },
                  child: Text(hasNovena ? 'Back to Novena' : 'Back to Novenas'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final day = widget.day;
    return ValueListenableBuilder<Map<String, NovenaProgress>>(
      valueListenable: NovenaTrackerController.instance.trackers,
      builder: (ctx, map, _) {
        final liveProgress = map[novena.id];
        final isDone = liveProgress?.completedDays.contains(day) ?? false;
        final intention = liveProgress?.intention ?? '';
        final theme = Theme.of(ctx);

        return WebsiteViewerScreen(
          title: '${novena.title} · Day $day',
          url: url,
          backTooltip: 'Back to novena',
          bottomBar: SafeArea(
            top: false,
            child: Container(
              key: const Key('novena_web_sticky_footer'),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(
                  top: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      intention.isNotEmpty
                          ? 'Intention: “$intention”'
                          : 'Day $day of ${novena.totalDays}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontStyle: intention.isNotEmpty
                            ? FontStyle.italic
                            : FontStyle.normal,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (isDone)
                    FilledButton.tonalIcon(
                      key: const Key('novena_web_mark_done_button'),
                      onPressed: _submitting
                          ? null
                          : () => _returnToNovena(ctx, novena),
                      icon: const Icon(Icons.check_circle_rounded, size: 18),
                      label: Text('Day $day Done'),
                    )
                  else
                    FilledButton.icon(
                      key: const Key('novena_web_mark_done_button'),
                      onPressed: _submitting
                          ? null
                          : () async {
                              setState(() => _submitting = true);
                              try {
                                final updated = await NovenaTrackerController
                                    .instance
                                    .toggleDayComplete(novena.id, day);
                                if (!ctx.mounted) return;
                                if (updated.isComplete) {
                                  ScaffoldMessenger.maybeOf(ctx)
                                    ?..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'All 9 days of ${novena.title} completed! Deo gratias.',
                                        ),
                                        duration: const Duration(seconds: 3),
                                      ),
                                    );
                                }
                                _returnToNovena(ctx, novena);
                              } finally {
                                if (mounted) {
                                  setState(() => _submitting = false);
                                }
                              }
                            },
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text('Mark Day $day Done'),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
