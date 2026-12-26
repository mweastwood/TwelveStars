import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/novenas/novena_models.dart';
import 'package:twelve_stars/widgets/saints/saint_sprite.dart';

/// Displays a [Novena]'s crisp 32x32 pixel-art saint sprite inside a rounded
/// container matching [SaintSpriteAvatar], or renders nothing when the novena
/// has no pixel-art sprite.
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

  /// Returns true when [novena] has a pixel-art sprite asset to display.
  static bool hasSprite(Novena novena) {
    final path = novena.spriteAssetPath;
    return path != null && path.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final spritePath = novena.spriteAssetPath;
    if (spritePath == null || spritePath.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final resolvedImageSize = imageSize ?? (size * 0.84);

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
      child: SaintSpriteImage(
        assetPath: spritePath,
        size: resolvedImageSize,
        fallbackIcon: Icons.circle,
        fallbackColor: Colors.transparent,
        fallbackIconSize: 0,
      ),
    );
  }
}
