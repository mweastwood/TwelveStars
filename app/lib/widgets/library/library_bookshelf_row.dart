import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/widgets/mouse_drag_scroll_configuration.dart';

/// A horizontal wooden bookshelf section hosting either face-out Reading Desk
/// covers or upright book spines resting flush on a tactile wood ledge.
class LibraryBookshelfRow extends StatelessWidget {
  final String title;
  final IconData icon;
  final String countLabel;
  final List<Widget> children;
  final double itemSpacing;
  final bool emphasizeHeader;

  const LibraryBookshelfRow({
    super.key,
    required this.title,
    required this.icon,
    required this.countLabel,
    required this.children,
    this.itemSpacing = 4.0,
    this.emphasizeHeader = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Warm oak/walnut shelf palette adapted to Light & Dark brightness.
    final Color shelfWallTop = isDark
        ? Colors.black.withValues(alpha: 0.14)
        : const Color(0xFF8C6946).withValues(alpha: 0.04);
    final Color shelfWallBottom = isDark
        ? Colors.black.withValues(alpha: 0.34)
        : const Color(0xFF8C6946).withValues(alpha: 0.12);

    final Color ledgeTopLight = isDark
        ? const Color(0xFF6B482B)
        : const Color(0xFFB58354);
    final Color ledgeTopDark = isDark
        ? const Color(0xFF4D321B)
        : const Color(0xFF94643A);
    final Color ledgeFrontLight = isDark
        ? const Color(0xFF3A2312)
        : const Color(0xFF7B4E2A);
    final Color ledgeFrontDark = isDark
        ? const Color(0xFF23140A)
        : const Color(0xFF5A371B);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2.0),
          child: Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: emphasizeHeader
                    ? theme.colorScheme.tertiary
                    : theme.colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                    color: emphasizeHeader
                        ? theme.colorScheme.tertiary
                        : theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                countLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        // Recessed shelf niche
        Container(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [shelfWallTop, shelfWallBottom],
            ),
          ),
          child: MouseDragScrollConfiguration(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) SizedBox(width: itemSpacing),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
        ),
        // Two-tone wooden shelf ledge
        Container(
          height: 12,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(2),
              bottom: Radius.circular(5),
            ),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [ledgeTopLight, ledgeTopDark],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.50 : 0.22),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(5),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [ledgeFrontLight, ledgeFrontDark],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
