import 'package:flutter_app_fundamentals/flutter_app_fundamentals.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/novenas/novena_database.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';
import 'package:twelve_stars/widgets/saints/saint_sprite.dart';

/// Style A Expandable Speed-Dial FAB for the Prayers tab, replacing the
/// standalone "Start Rosary" FAB with a compact "Devotions" button that fans up
/// quick actions for Novenas (with live active count badge) and Rosary.
class DevotionsSpeedDialFab extends StatefulWidget {
  final VoidCallback onOpenRosary;
  final VoidCallback onOpenNovenas;
  final bool registerPopScope;
  final ValueChanged<bool>? onExpandedChanged;

  const DevotionsSpeedDialFab({
    super.key,
    required this.onOpenRosary,
    required this.onOpenNovenas,
    this.registerPopScope = true,
    this.onExpandedChanged,
  });

  @override
  State<DevotionsSpeedDialFab> createState() => DevotionsSpeedDialFabState();
}

class DevotionsSpeedDialFabState extends State<DevotionsSpeedDialFab> {
  final GlobalKey<AppSpeedDialFabState> _dialKey =
      GlobalKey<AppSpeedDialFabState>();

  bool get isExpanded => _dialKey.currentState?.isExpanded ?? false;

  /// Collapses the speed dial if expanded; returns `true` when consumed.
  bool collapse() => _dialKey.currentState?.collapse() ?? false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final goldColor = theme.brightness == Brightness.dark
        ? const Color(0xFFDFB55B)
        : const Color(0xFFA87412);

    return ValueListenableBuilder<Map<String, NovenaProgress>>(
      valueListenable: NovenaTrackerController.instance.trackers,
      builder: (context, map, _) {
        final activeCount = map.values.where((p) => p.isActive).length;

        return AppSpeedDialFab(
          key: _dialKey,
          fabKey: const Key('devotions_speed_dial_fab'),
          heroTag: 'devotions_speed_dial_fab',
          icon: Icons.auto_awesome_rounded,
          openIcon: Icons.close_rounded,
          label: 'Devotions',
          openLabel: 'Close',
          tooltip: 'Open devotions menu',
          openTooltip: 'Close devotions menu',
          semanticLabel: activeCount > 0
              ? 'Devotions, $activeCount active novenas'
              : 'Devotions',
          openSemanticLabel: 'Close devotions menu',
          showActiveDot: activeCount > 0,
          activeDotColor: goldColor,
          activeDotKey: const Key('devotions_fab_active_dot'),
          registerPopScope: widget.registerPopScope,
          onExpandedChanged: widget.onExpandedChanged,
          actions: [
            AppSpeedDialAction(
              key: const Key('devotions_fab_novenas_action'),
              label: 'Novenas',
              icon: SaintSpriteImage(
                assetPath: 'assets/saints/joseph.png',
                size: 22,
                fallbackIcon: Icons.auto_awesome_rounded,
                fallbackColor: goldColor,
              ),
              badge: activeCount > 0 ? '$activeCount active' : null,
              badgeColor: goldColor,
              accentColor: activeCount > 0 ? goldColor : null,
              onPressed: widget.onOpenNovenas,
            ),
            AppSpeedDialAction(
              key: const Key('devotions_fab_rosary_action'),
              label: 'Start Rosary',
              icon: Icon(
                Icons.grain,
                size: 20,
                color: theme.colorScheme.primary,
              ),
              onPressed: widget.onOpenRosary,
            ),
          ],
        );
      },
    );
  }
}
