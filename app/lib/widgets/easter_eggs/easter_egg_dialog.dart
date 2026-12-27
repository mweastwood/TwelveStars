import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_controller.dart';
import 'package:twelve_stars/logic/easter_eggs/easter_egg_models.dart';
import 'package:twelve_stars/logic/saint_database.dart';
import 'package:twelve_stars/logic/saint_models.dart';
import 'package:twelve_stars/logic/user_settings_controller.dart';
import 'package:twelve_stars/widgets/saints/saint_sprite.dart';

/// Gold-accented celebration dialog shown when a user discovers or replays a
/// Catholic Easter egg.
class EasterEggDialog extends StatelessWidget {
  // Deep illuminated bronze-gold: >= 5.5:1 on #FDF8EE and >= 4.9:1 on tinted
  // light pills (passes WCAG 2.1 AA for small text).
  static const Color _kGoldLight = Color(0xFF855900);
  static const Color _kGoldDark = Color(0xFFE8C87A);

  static bool _isPreparing = false;

  final EasterEggDefinition definition;
  final bool isNewDiscovery;
  final int discoveredCount;
  final int totalCount;
  final Saint? saint;
  final String? saintAssetPath;
  final String? titleOverride;
  final String? latinMottoOverride;
  final String? quoteOverride;
  final String? quoteAttributionOverride;
  final String? loreOverride;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EasterEggDialog({
    super.key,
    required this.definition,
    required this.isNewDiscovery,
    required this.discoveredCount,
    required this.totalCount,
    this.saint,
    this.saintAssetPath,
    this.titleOverride,
    this.latinMottoOverride,
    this.quoteOverride,
    this.quoteAttributionOverride,
    this.loreOverride,
    this.actionLabel,
    this.onAction,
  });

  /// Records discovery in [EasterEggController] and presents the celebration
  /// dialog cleanly without stacking duplicate modals.
  static Future<void> trigger(
    BuildContext context,
    EasterEggDefinition definition, {
    Saint? saint,
    String? saintAssetPath,
    LatinMottoMatch? latinMotto,
    String? titleOverride,
    String? latinMottoOverride,
    String? quoteOverride,
    String? quoteAttributionOverride,
    String? loreOverride,
    String? actionLabel,
    VoidCallback? onAction,
    bool replayOnly = false,
    bool? isNewDiscoveryOverride,
  }) async {
    if (_isPreparing) return;
    final initialRoute = ModalRoute.of(context);
    if (initialRoute != null && !initialRoute.isCurrent) return;

    _isPreparing = true;
    final controller = EasterEggController.instance;
    late final bool isNew;
    Saint? resolvedSaint = saint;
    try {
      if (replayOnly) {
        await controller.ensureLoaded();
        isNew = isNewDiscoveryOverride ?? false;
      } else {
        final discoveredNow = await controller.discover(definition.id);
        isNew = isNewDiscoveryOverride ?? discoveredNow;
        if (UserSettingsController.instance.value.hapticsEnabled) {
          await HapticFeedback.mediumImpact();
        }
      }

      if (resolvedSaint == null && definition.saintId != null) {
        try {
          final saints = await SaintDatabase.loadSaints();
          for (final s in saints) {
            if (s.id == definition.saintId) {
              resolvedSaint = s;
              break;
            }
          }
        } catch (_) {
          // Gracefully fall back to the icon badge if saint assets are unavailable.
        }
      }
    } finally {
      _isPreparing = false;
    }

    if (!context.mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => EasterEggDialog(
        definition: definition,
        isNewDiscovery: isNew,
        discoveredCount: controller.discoveredCount,
        totalCount: controller.totalCount,
        saint: resolvedSaint,
        saintAssetPath: saintAssetPath,
        titleOverride: titleOverride ?? latinMotto?.latin,
        latinMottoOverride:
            latinMottoOverride ??
            (latinMotto != null ? definition.title : null),
        quoteOverride:
            quoteOverride ??
            (latinMotto != null ? '“${latinMotto.translation}”' : null),
        quoteAttributionOverride:
            quoteAttributionOverride ?? latinMotto?.attribution,
        loreOverride: loreOverride ?? latinMotto?.lore,
        actionLabel: actionLabel,
        onAction: onAction == null
            ? null
            : () {
                Navigator.of(dialogContext).pop();
                onAction();
              },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final gold = isDark ? _kGoldDark : _kGoldLight;

    final title = titleOverride ?? definition.title;
    final latinMotto = latinMottoOverride ?? definition.latinMotto;
    final quote = quoteOverride ?? definition.quote;
    final attribution = quoteAttributionOverride ?? definition.quoteAttribution;
    final lore = loreOverride ?? definition.lore;

    final badgeText = isNewDiscovery
        ? 'HIDDEN GEM DISCOVERED · $discoveredCount / $totalCount'
        : 'HIDDEN GEM · $discoveredCount / $totalCount';

    return Dialog(
      key: Key('easter_egg_dialog_${definition.id.storageKey}'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: gold.withValues(alpha: 0.45), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Thin gilded accent band along top edge
              Container(
                height: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      gold.withValues(alpha: 0.35),
                      gold,
                      gold.withValues(alpha: 0.35),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Discovery status pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: gold.withValues(alpha: isDark ? 0.16 : 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: gold.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: gold,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              badgeText,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: gold,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Halo emblem or Saint pixel portrait
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: gold.withValues(alpha: isDark ? 0.14 : 0.10),
                        border: Border.all(
                          color: gold.withValues(alpha: 0.55),
                          width: 1.5,
                        ),
                      ),
                      child: saint != null
                          ? SaintSpriteAvatar(
                              saint: saint!,
                              assetPath: saintAssetPath,
                              size: 64,
                              imageSize: 56,
                              borderRadius: 32,
                            )
                          : SizedBox(
                              width: 56,
                              height: 56,
                              child: Icon(
                                definition.icon,
                                size: 32,
                                color: gold,
                              ),
                            ),
                    ),
                    const SizedBox(height: 14),

                    // Title & Latin motto
                    Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (latinMotto.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        latinMotto,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: gold,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 14),

                    // Quote callout
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? scheme.surfaceContainerHigh
                            : const Color(0xFFFDF8EE),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: gold.withValues(alpha: 0.28)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            quote,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontStyle: FontStyle.italic,
                              height: 1.45,
                              color: scheme.onSurface,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (attribution.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              '— $attribution',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Catholic lore
                    Text(
                      lore,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),

                    // Action buttons (Wrap prevents overflow on narrow/2.0x text)
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        if (actionLabel != null && onAction != null)
                          FilledButton.tonal(
                            key: Key(
                              'easter_egg_action_${definition.id.storageKey}',
                            ),
                            onPressed: onAction,
                            child: Text(actionLabel!),
                          ),
                        FilledButton(
                          key: const Key('easter_egg_close_button'),
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Deo Gratias'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact gilded banner shown at the top of [SearchScreen] results when the
/// user enters a search-triggered Catholic Easter egg phrase.
class EasterEggSearchBanner extends StatelessWidget {
  static const Color _kGoldLight = Color(0xFF855900);
  static const Color _kGoldDark = Color(0xFFE8C87A);

  final EasterEggSearchMatch match;
  final bool isNewDiscovery;
  final VoidCallback onOpenDetails;
  final VoidCallback? onOpenSaint;

  const EasterEggSearchBanner({
    super.key,
    required this.match,
    this.isNewDiscovery = false,
    required this.onOpenDetails,
    this.onOpenSaint,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final gold = isDark ? _kGoldDark : _kGoldLight;

    final motto = match.latinMotto;
    final heading = motto != null ? motto.latin : match.definition.title;
    final body = motto != null
        ? '“${motto.translation}” — ${motto.attribution}'
        : match.definition.quote;

    return Card(
      key: Key('easter_egg_search_banner_${match.definition.id.storageKey}'),
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: isDark ? scheme.surfaceContainerHigh : const Color(0xFFFDF8EE),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: gold.withValues(alpha: 0.45), width: 1.25),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenDetails,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 16, color: gold),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      isNewDiscovery ? 'HIDDEN GEM DISCOVERED' : 'HIDDEN GEM',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: gold,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                heading,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: scheme.onSurfaceVariant,
                  height: 1.38,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilledButton.tonalIcon(
                    key: const Key('easter_egg_search_read_more_button'),
                    onPressed: onOpenDetails,
                    icon: const Icon(Icons.auto_awesome_outlined, size: 16),
                    label: const Text('Read Story'),
                  ),
                  if (onOpenSaint != null)
                    OutlinedButton.icon(
                      key: const Key('easter_egg_search_open_saint_button'),
                      onPressed: onOpenSaint,
                      icon: const Icon(Icons.person_outline, size: 16),
                      label: const Text('Meet St. Anthony'),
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
