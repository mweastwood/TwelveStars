import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';

/// Scroll behavior that adds [PointerDeviceKind.mouse] click-and-drag support
/// for scoped horizontal carousels, bookshelves, tournament brackets, and
/// non-selectable `PageView` streams on desktop Web.
///
/// Intentionally NOT applied globally on [MaterialApp], because enabling mouse
/// drag on vertical scrollables containing [SelectableText] or [TextField]
/// causes the vertical drag recognizer to win the gesture arena over text
/// selection on desktop.
class MouseDragScrollBehavior extends MaterialScrollBehavior {
  const MouseDragScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.unknown,
  };
}

/// Scopes [MouseDragScrollBehavior] to a specific carousel, shelf, or swipe
/// surface without affecting mouse text selection elsewhere in the app.
class MouseDragScrollConfiguration extends StatelessWidget {
  final Widget child;

  const MouseDragScrollConfiguration({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: const MouseDragScrollBehavior(),
      child: child,
    );
  }
}
