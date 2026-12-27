import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_controller.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_models.dart';
import 'package:twelve_stars/widgets/easter_eggs/easter_egg_dialog.dart';

/// Spoiler-safe "Hidden Gems" discovery tracker and riddle hints section shown
/// at the bottom of [SettingsScreen].
class SettingsHiddenGemsSection extends StatefulWidget {
  const SettingsHiddenGemsSection({super.key});

  @override
  State<SettingsHiddenGemsSection> createState() =>
      _SettingsHiddenGemsSectionState();
}

class _SettingsHiddenGemsSectionState extends State<SettingsHiddenGemsSection> {
  static const Color _kGoldLight = Color(0xFF855900);
  static const Color _kGoldDark = Color(0xFFE8C87A);

  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    EasterEggController.instance.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final gold = isDark ? _kGoldDark : _kGoldLight;

    return ListenableBuilder(
      listenable: EasterEggController.instance,
      builder: (context, _) {
        final controller = EasterEggController.instance;
        final discoveredCount = controller.discoveredCount;
        final totalCount = controller.totalCount;
        final progress = totalCount == 0 ? 0.0 : discoveredCount / totalCount;

        final subtitle = controller.allDiscovered
            ? 'All $totalCount hidden gems discovered! Tap to revisit.'
            : '$discoveredCount of $totalCount discovered · Tap for riddle hints';

        return Column(
          key: const Key('settings_hidden_gems_section'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                'Hidden Gems',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Semantics(
              expanded: _expanded,
              child: ListTile(
                key: const Key('settings_hidden_gems_toggle'),
                leading: Icon(
                  controller.allDiscovered
                      ? Icons.auto_awesome_rounded
                      : Icons.auto_awesome_outlined,
                  color: discoveredCount > 0 ? gold : scheme.onSurfaceVariant,
                ),
                title: const Text('Easter Eggs & Hints'),
                subtitle: Text(subtitle),
                trailing: Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                ),
                onTap: () => setState(() => _expanded = !_expanded),
              ),
            ),
            if (_expanded) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    key: const Key('settings_hidden_gems_progress'),
                    value: progress,
                    minHeight: 6,
                    semanticsLabel:
                        'Hidden gems discovery progress, $discoveredCount of $totalCount discovered',
                    backgroundColor: scheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(gold),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < EasterEggCatalog.all.length; i++) ...[
                      _HiddenGemHintTile(
                        index: i + 1,
                        definition: EasterEggCatalog.all[i],
                        discovered: controller.isDiscovered(
                          EasterEggCatalog.all[i].id,
                        ),
                        gold: gold,
                      ),
                      if (i < EasterEggCatalog.all.length - 1)
                        const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ] else
              const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}

class _HiddenGemHintTile extends StatelessWidget {
  final int index;
  final EasterEggDefinition definition;
  final bool discovered;
  final Color gold;

  const _HiddenGemHintTile({
    required this.index,
    required this.definition,
    required this.discovered,
    required this.gold,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final cardColor = discovered
        ? (isDark ? scheme.surfaceContainerHigh : const Color(0xFFFDF8EE))
        : scheme.surfaceContainerLow;
    final borderColor = discovered
        ? gold.withValues(alpha: 0.45)
        : scheme.outlineVariant.withValues(alpha: 0.45);

    return Material(
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('hidden_gem_tile_${definition.id.storageKey}'),
        onTap: discovered
            ? () =>
                  EasterEggDialog.trigger(context, definition, replayOnly: true)
            : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: discovered
                      ? gold.withValues(alpha: isDark ? 0.20 : 0.14)
                      : scheme.surfaceContainerHighest,
                ),
                child: Icon(
                  discovered ? definition.icon : Icons.star_border_rounded,
                  size: 18,
                  color: discovered ? gold : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          discovered ? definition.title : 'Hidden Gem #$index',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: discovered
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: discovered
                                ? gold.withValues(alpha: isDark ? 0.18 : 0.14)
                                : scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            definition.locationLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: discovered
                                  ? gold
                                  : scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      discovered ? definition.latinMotto : definition.hint,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontStyle: FontStyle.italic,
                        color: discovered ? gold : scheme.onSurfaceVariant,
                        height: 1.38,
                      ),
                    ),
                  ],
                ),
              ),
              if (discovered) ...[
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded, size: 20, color: gold),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
