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
  bool _expanded = false;

  bool get isExpanded => _expanded;

  void _setExpanded(bool value) {
    if (_expanded == value) return;
    setState(() {
      _expanded = value;
    });
    widget.onExpandedChanged?.call(value);
  }

  /// Collapses the speed dial if expanded; returns `true` when consumed.
  bool collapse() {
    if (!_expanded) return false;
    _setExpanded(false);
    return true;
  }

  void _toggle() => _setExpanded(!_expanded);

  void _collapseAndRun(VoidCallback action) {
    _setExpanded(false);
    action();
  }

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

        final fabColumn = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (_expanded) ...[
              _SpeedDialActionPill(
                key: const Key('devotions_fab_novenas_action'),
                onTap: () => _collapseAndRun(widget.onOpenNovenas),
                borderColor: activeCount > 0
                    ? goldColor
                    : theme.colorScheme.outlineVariant,
                leading: SaintSpriteImage(
                  assetPath: 'assets/saints/joseph.png',
                  size: 22,
                  fallbackIcon: Icons.auto_awesome_rounded,
                  fallbackColor: goldColor,
                ),
                label: 'Novenas',
                badge: activeCount > 0 ? '$activeCount active' : null,
                badgeColor: goldColor,
              ),
              const SizedBox(height: 10),
              _SpeedDialActionPill(
                key: const Key('devotions_fab_rosary_action'),
                onTap: () => _collapseAndRun(widget.onOpenRosary),
                borderColor: theme.colorScheme.outlineVariant,
                leading: Icon(
                  Icons.grain,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                label: 'Start Rosary',
              ),
              const SizedBox(height: 12),
            ],
            Semantics(
              expanded: _expanded,
              label: _expanded
                  ? 'Close devotions menu'
                  : (activeCount > 0
                        ? 'Devotions, $activeCount active novenas'
                        : 'Devotions'),
              child: FloatingActionButton.extended(
                key: const Key('devotions_speed_dial_fab'),
                heroTag: 'devotions_speed_dial_fab',
                tooltip: _expanded
                    ? 'Close devotions menu'
                    : 'Open devotions menu',
                onPressed: _toggle,
                icon: Icon(
                  _expanded ? Icons.close_rounded : Icons.auto_awesome_rounded,
                ),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_expanded ? 'Close' : 'Devotions'),
                    if (!_expanded && activeCount > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        key: const Key('devotions_fab_active_dot'),
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: goldColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );

        if (!widget.registerPopScope) {
          return fabColumn;
        }
        return PopScope(
          canPop: !_expanded,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _expanded) {
              _setExpanded(false);
            }
          },
          child: fabColumn,
        );
      },
    );
  }
}

class _SpeedDialActionPill extends StatelessWidget {
  final VoidCallback onTap;
  final Color borderColor;
  final Widget leading;
  final String label;
  final String? badge;
  final Color? badgeColor;

  const _SpeedDialActionPill({
    super.key,
    required this.onTap,
    required this.borderColor,
    required this.leading,
    required this.label,
    this.badge,
    this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 4,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: borderColor, width: 1.2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              leading,
              const SizedBox(width: 10),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: (badgeColor ?? theme.colorScheme.primary).withValues(
                      alpha: 0.16,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: badgeColor ?? theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
