import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';
import 'package:twelve_stars/widgets/saints/saint_sprite.dart';

/// Displays a [Novena]'s crisp 32x32 pixel-art saint sprite (when available)
/// or a dignified liturgical emblem icon inside a rounded container matching
/// [SaintSpriteAvatar].
class NovenaAvatar extends StatelessWidget {
  final Novena novena;
  final double size;
  final double? imageSize;
  final double borderRadius;

  const NovenaAvatar({
    super.key,
    required this.novena,
    this.size = 44,
    this.imageSize,
    this.borderRadius = 12,
  });

  static IconData emblemIcon(String? emblem, NovenaCategory category) {
    switch (emblem) {
      case 'dove':
        return Icons.air_rounded;
      case 'heart':
        return Icons.favorite_rounded;
      case 'star':
        return Icons.auto_awesome_rounded;
      case 'cross':
        return Icons.add_rounded;
      case 'crown':
        return Icons.workspace_premium_rounded;
      default:
        switch (category) {
          case NovenaCategory.marian:
            return Icons.auto_awesome_rounded;
          case NovenaCategory.saints:
            return Icons.person_rounded;
          case NovenaCategory.feasts:
            return Icons.church_rounded;
        }
    }
  }

  static Color emblemColor(
    ThemeData theme,
    String? emblem,
    NovenaCategory category,
  ) {
    switch (emblem) {
      case 'heart':
        return Colors.red.shade700;
      case 'dove':
        return Colors.deepOrange.shade600;
      case 'star':
      case 'crown':
        return Colors.amber.shade700;
      case 'cross':
        return theme.colorScheme.primary;
      default:
        return category == NovenaCategory.marian
            ? theme.colorScheme.primary
            : theme.colorScheme.secondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = emblemColor(theme, novena.emblem, novena.category);
    final icon = emblemIcon(novena.emblem, novena.category);
    final resolvedImageSize = imageSize ?? (size * 0.84);
    final spritePath = novena.spriteAssetPath;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.65,
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: 1,
        ),
      ),
      alignment: Alignment.center,
      child: spritePath != null && spritePath.isNotEmpty
          ? SaintSpriteImage(
              assetPath: spritePath,
              size: resolvedImageSize,
              fallbackIcon: icon,
              fallbackColor: accent,
              fallbackIconSize: size * 0.52,
            )
          : Icon(icon, color: accent, size: size * 0.52),
    );
  }
}
