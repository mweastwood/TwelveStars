import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/notification_service.dart';
import 'package:twelve_stars/logic/novenas/novena_calendar.dart';
import 'package:twelve_stars/logic/novenas/novena_database.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/logic/time_helper.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/logic/user_settings_model.dart';
import 'package:twelve_stars/routing/app_router.dart';
import 'package:twelve_stars/screens/novena_detail_screen.dart';
import 'package:twelve_stars/widgets/novenas/novena_avatar.dart';

enum _NovenaBrowseFilter { all, classics, feastsAndMarian, saints }

/// Main Novenas Hub displaying active 9-day trackers, liturgical "Starting Soon"
/// recommendations, and a patronage-aware searchable catalog of classic and
/// Pray More Novenas devotions.
class NovenasScreen extends StatefulWidget {
  final DateTime? referenceDate;

  const NovenasScreen({super.key, this.referenceDate});

  @override
  State<NovenasScreen> createState() => _NovenasScreenState();
}

class _NovenasScreenState extends State<NovenasScreen>
    with UserSettingsStateMixin<NovenasScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Novena> _catalog = const [];
  Map<String, Saint> _saintsById = const {};
  UserSettings? _settings;
  bool _loading = true;
  String? _error;
  _NovenaBrowseFilter _filter = _NovenaBrowseFilter.all;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _settings = currentSettings;
    _loadData();
  }

  @override
  void onUserSettingsChanged(UserSettings settings) {
    setState(() {
      _settings = settings;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait<Object?>([
        NovenaDatabase.loadNovenas(),
        SaintDatabase.loadSaints().catchError((_) => const <Saint>[]),
        NovenaTrackerController.instance.load().catchError(
          (_) => const <String, NovenaProgress>{},
        ),
        ensureUserSettingsLoaded().catchError((_) => currentSettings),
      ]);
      if (!mounted) return;
      final novenas = results[0] as List<Novena>;
      final saints = results[1] as List<Saint>;
      setState(() {
        _catalog = novenas;
        _saintsById = {for (final s in saints) s.id: s};
        _settings = currentSettings;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load novenas.';
      });
    }
  }

  DateTime get _today => widget.referenceDate ?? TimeHelper.now();

  void _openNovena(Novena novena) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(AppRoutes.novenaDetailPath(novena.id), extra: novena);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => NovenaDetailScreen(novena: novena),
        ),
      );
    }
  }

  String _formatReminderTime(int hour, int minute) {
    final period = hour >= 12 ? 'PM' : 'AM';
    final h = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m $period';
  }

  Future<void> _showReminderSheet() async {
    final settings = currentSettings;
    if (!mounted) return;

    bool enabled = settings.novenaReminderEnabled;
    int hour = settings.novenaReminderHour;
    int minute = settings.novenaReminderMinute;

    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final theme = Theme.of(ctx);
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.notifications_active_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Daily Novena Reminder',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      key: const Key('novenas_reminder_sheet_switch'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Remind me daily'),
                      subtitle: const Text(
                        'Sent while you have an active novena',
                      ),
                      value: enabled,
                      onChanged: (val) async {
                        if (ctx.mounted) {
                          setSheetState(() => enabled = val);
                        }
                        final updated = await UserSettingsController.instance
                            .mutate((s) => s.novenaReminderEnabled = val);
                        await NotificationService.syncNovenaNotification(
                          updated,
                        );
                      },
                    ),
                    if (enabled) ...[
                      const Divider(),
                      ListTile(
                        key: const Key('novenas_reminder_sheet_time_tile'),
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.schedule_rounded),
                        title: const Text('Reminder time'),
                        trailing: ActionChip(
                          key: const Key('novenas_reminder_sheet_time_button'),
                          label: Text(_formatReminderTime(hour, minute)),
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay(
                                hour: hour,
                                minute: minute,
                              ),
                            );
                            if (picked == null) return;
                            if (ctx.mounted) {
                              setSheetState(() {
                                hour = picked.hour;
                                minute = picked.minute;
                              });
                            }
                            final updated = await UserSettingsController
                                .instance
                                .mutate((s) {
                                  s.novenaReminderHour = picked.hour;
                                  s.novenaReminderMinute = picked.minute;
                                });
                            await NotificationService.syncNovenaNotification(
                              updated,
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<Novena> _filteredCatalog() {
    final q = _searchQuery.trim().toLowerCase();
    return _catalog
        .where((n) {
          switch (_filter) {
            case _NovenaBrowseFilter.all:
              break;
            case _NovenaBrowseFilter.classics:
              if (!n.isClassic) return false;
              break;
            case _NovenaBrowseFilter.feastsAndMarian:
              if (n.category == NovenaCategory.saints) return false;
              break;
            case _NovenaBrowseFilter.saints:
              if (n.category != NovenaCategory.saints) return false;
              break;
          }
          if (q.isEmpty) return true;
          final saint = n.saintId != null ? _saintsById[n.saintId!] : null;
          final hay = StringBuffer()
            ..write(n.title.toLowerCase())
            ..write(' ')
            ..write(n.subtitle.toLowerCase())
            ..write(' ')
            ..write(n.feastLabel.toLowerCase())
            ..write(' ')
            ..write(n.sourceLabel.toLowerCase());
          if (saint != null) {
            hay
              ..write(' ')
              ..write(saint.name.toLowerCase())
              ..write(' ')
              ..write((saint.patronage ?? '').toLowerCase())
              ..write(' ')
              ..write(saint.profession.toLowerCase());
          }
          return hay.toString().contains(q);
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = _settings;
    final reminderLabel = settings != null && settings.novenaReminderEnabled
        ? _formatReminderTime(
            settings.novenaReminderHour,
            settings.novenaReminderMinute,
          )
        : 'Remind';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Novenas'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              key: const Key('novenas_reminder_chip'),
              avatar: Icon(
                settings != null && settings.novenaReminderEnabled
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_none_rounded,
                size: 16,
              ),
              label: Text(reminderLabel),
              onPressed: _loading ? null : _showReminderSheet,
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!))
          : ValueListenableBuilder<Map<String, NovenaProgress>>(
              valueListenable: NovenaTrackerController.instance.trackers,
              builder: (context, trackersMap, _) {
                final byId = {for (final n in _catalog) n.id: n};
                final activeEntries =
                    trackersMap.values
                        .where(
                          (p) => p.isActive && byId.containsKey(p.novenaId),
                        )
                        .toList()
                      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

                final upcoming = NovenaCalendar.upcomingNovenas(
                  _catalog,
                  _today,
                  lookaheadDays: 21,
                  maxItems: 10,
                );
                final filtered = _filteredCatalog();
                final classicsCount = _catalog.where((n) => n.isClassic).length;
                final saintsCount = _catalog
                    .where((n) => n.category == NovenaCategory.saints)
                    .length;

                return ListView(
                  key: const Key('novenas_hub_list'),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    if (activeEntries.isNotEmpty) ...[
                      _SectionHeader(
                        title: 'ACTIVE NOVENAS (${activeEntries.length})',
                        trailing: 'Flexible pace',
                      ),
                      const SizedBox(height: 8),
                      for (final progress in activeEntries) ...[
                        _ActiveNovenaCard(
                          novena: byId[progress.novenaId]!,
                          progress: progress,
                          onTap: () => _openNovena(byId[progress.novenaId]!),
                        ),
                        const SizedBox(height: 10),
                      ],
                      const SizedBox(height: 10),
                    ],
                    if (upcoming.isNotEmpty) ...[
                      const _SectionHeader(
                        title: 'STARTING SOON · LITURGICAL CALENDAR',
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 92,
                        child: ListView.separated(
                          key: const Key('novenas_upcoming_strip'),
                          scrollDirection: Axis.horizontal,
                          itemCount: upcoming.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final item = upcoming[index];
                            return _UpcomingNovenaCard(
                              item: item,
                              onTap: () => _openNovena(item.novena),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    const _SectionHeader(title: 'BROWSE NOVENAS'),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('novenas_search_field'),
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() => _searchQuery = value);
                      },
                      decoration: InputDecoration(
                        hintText: 'Search saints, feasts, or patronage…',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                key: const Key('novenas_search_clear'),
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        isDense: true,
                        filled: true,
                        fillColor: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.45),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: theme.colorScheme.outlineVariant.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          key: const Key('novenas_filter_all'),
                          label: Text('All (${_catalog.length})'),
                          selected: _filter == _NovenaBrowseFilter.all,
                          onSelected: (_) =>
                              setState(() => _filter = _NovenaBrowseFilter.all),
                        ),
                        ChoiceChip(
                          key: const Key('novenas_filter_classics'),
                          label: Text('Classics ($classicsCount)'),
                          selected: _filter == _NovenaBrowseFilter.classics,
                          onSelected: (_) => setState(
                            () => _filter = _NovenaBrowseFilter.classics,
                          ),
                        ),
                        ChoiceChip(
                          key: const Key('novenas_filter_feasts'),
                          label: const Text('Feasts & Marian'),
                          selected:
                              _filter == _NovenaBrowseFilter.feastsAndMarian,
                          onSelected: (_) => setState(
                            () => _filter = _NovenaBrowseFilter.feastsAndMarian,
                          ),
                        ),
                        ChoiceChip(
                          key: const Key('novenas_filter_saints'),
                          label: Text('Saints ($saintsCount)'),
                          selected: _filter == _NovenaBrowseFilter.saints,
                          onSelected: (_) => setState(
                            () => _filter = _NovenaBrowseFilter.saints,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            _searchQuery.trim().isEmpty
                                ? 'No novenas in this category.'
                                : 'No novenas matching "${_searchQuery.trim()}".',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    else
                      for (final novena in filtered) ...[
                        _NovenaCatalogTile(
                          novena: novena,
                          saint: novena.saintId != null
                              ? _saintsById[novena.saintId!]
                              : null,
                          progress: trackersMap[novena.id],
                          onTap: () => _openNovena(novena),
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                );
              },
            ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;

  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.7,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
      ],
    );
  }
}

class _ActiveNovenaCard extends StatelessWidget {
  final Novena novena;
  final NovenaProgress progress;
  final VoidCallback onTap;

  const _ActiveNovenaCard({
    required this.novena,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goldColor = theme.brightness == Brightness.dark
        ? const Color(0xFFDFB55B)
        : const Color(0xFFA87412);
    final successColor = theme.brightness == Brightness.dark
        ? const Color(0xFF6EC484)
        : const Color(0xFF2E6F40);
    final nextDay = progress.nextIncompleteDay;

    return Card(
      key: Key('active_novena_card_${novena.id}'),
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: novena.isClassic
              ? goldColor.withValues(alpha: 0.75)
              : theme.colorScheme.outlineVariant,
          width: 1.2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (NovenaAvatar.hasSprite(novena)) ...[
                    NovenaAvatar(novena: novena, size: 46, borderRadius: 12),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                novena.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: goldColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Day $nextDay/9',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: goldColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          novena.sourceLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (progress.intention.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            '“${progress.intention}”',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: List.generate(Novena.kTotalDays, (idx) {
                  final dayNum = idx + 1;
                  final done = progress.completedDays.contains(dayNum);
                  final isCurrent = dayNum == nextDay;
                  return Expanded(
                    child: Container(
                      height: 6,
                      margin: EdgeInsets.only(right: idx == 8 ? 0 : 4),
                      decoration: BoxDecoration(
                        color: done
                            ? successColor
                            : isCurrent
                            ? goldColor
                            : theme.colorScheme.outlineVariant.withValues(
                                alpha: 0.45,
                              ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (novena.isWeb)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.public_rounded,
                            size: 12,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Pray More Novenas · ${progress.completedCount}/9',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      '${progress.completedCount} of 9 days prayed',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        novena.isWeb
                            ? 'Open Day $nextDay'
                            : 'Pray Day $nextDay',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.arrow_forward,
                        size: 14,
                        color: theme.colorScheme.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingNovenaCard extends StatelessWidget {
  final UpcomingNovena item;
  final VoidCallback onTap;

  const _UpcomingNovenaCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goldColor = theme.brightness == Brightness.dark
        ? const Color(0xFFDFB55B)
        : const Color(0xFFA87412);
    final badgeColor = item.isInWindowNow
        ? goldColor
        : theme.colorScheme.primary;

    return SizedBox(
      width: 236,
      child: Card(
        key: Key('upcoming_novena_card_${item.novena.id}'),
        margin: EdgeInsets.zero,
        elevation: 0,
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.45,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                if (NovenaAvatar.hasSprite(item.novena)) ...[
                  NovenaAvatar(novena: item.novena, size: 46, borderRadius: 12),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.statusBadge} · ${NovenaCalendar.formatShortDate(item.feastDate)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: badgeColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.novena.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.novena.isWeb
                            ? 'Pray More Novenas'
                            : item.novena.sourceLabel,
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
          ),
        ),
      ),
    );
  }
}

class _NovenaCatalogTile extends StatelessWidget {
  final Novena novena;
  final Saint? saint;
  final NovenaProgress? progress;
  final VoidCallback onTap;

  const _NovenaCatalogTile({
    required this.novena,
    required this.saint,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = progress != null && progress!.isActive;

    return Card(
      key: Key('novena_catalog_tile_${novena.id}'),
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              if (NovenaAvatar.hasSprite(novena)) ...[
                NovenaAvatar(novena: novena, size: 44, borderRadius: 12),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            novena.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (saint?.isDoctor ?? false) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: Colors.amber,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      novena.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Feast: ${novena.feastLabel}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (novena.isWeb)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.public_rounded,
                                  size: 11,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  'Pray More Novenas',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Day ${progress!.nextIncompleteDay}/9',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
