import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Synchronizes in-screen state changes (Bible chapter/verse, Missal date,
/// Library volume/section, Search query/corpus, Thematic stream) with
/// [GoRouter] and the browser address bar using [Router.neglect] so the
/// current history entry is replaced in place (`replaceState`) while
/// preserving GoRouter's encoded `RouteMatchList` stack (`window.history.state`)
/// for clean `push`/`pop` and Browser Back/Forward behavior.
class WebUrlSync {
  WebUrlSync._();

  /// Optional test hook invoked whenever a location sync is dispatched.
  @visibleForTesting
  static void Function(String location)? onSyncForTesting;

  /// Replaces the browser URL for a top-level `ShellRoute` tab (`/missal`,
  /// `/bible/...`) via `Router.neglect(context, () => router.go(location))`.
  ///
  /// Keeps [GoRouter.routeInformationProvider] and `window.history.state` in
  /// sync without pushing redundant browser history entries.
  static void syncTabLocation(BuildContext context, String location) {
    final normalized = location.trim();
    if (normalized.isEmpty || !normalized.startsWith('/')) return;

    final router = GoRouter.maybeOf(context);
    if (router == null) {
      onSyncForTesting?.call(normalized);
      return;
    }

    final current = router.routeInformationProvider.value.uri.toString();
    if (current == normalized) return;

    onSyncForTesting?.call(normalized);
    Router.neglect(context, () => router.go(normalized));
  }

  /// Replaces the top-most pushed or deep-linked route's URL via
  /// `Router.neglect(context, () => router.replace(location, extra: extra))`.
  ///
  /// Because `GoRouter.replace` reuses the top `ImperativeRouteMatch.pageKey`,
  /// the screen's [State] (text focus, scroll controllers, page controllers) is
  /// preserved with zero remount animation while keeping underlying routes
  /// intact in `window.history.state`.
  static void syncRouteLocation(
    BuildContext context,
    String location, {
    Object? extra,
  }) {
    final normalized = location.trim();
    if (normalized.isEmpty || !normalized.startsWith('/')) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;

    final router = GoRouter.maybeOf(context);
    if (router == null) {
      onSyncForTesting?.call(normalized);
      return;
    }

    final current = router.routeInformationProvider.value.uri.toString();
    if (current == normalized) return;

    onSyncForTesting?.call(normalized);
    Router.neglect(context, () => router.replace(normalized, extra: extra));
  }

  @visibleForTesting
  static void resetForTesting() {
    onSyncForTesting = null;
  }
}
