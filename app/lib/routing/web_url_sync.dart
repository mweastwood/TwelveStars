import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Synchronizes the browser address bar on Web without triggering a full
/// GoRouter route rebuild or adding duplicate browser history entries.
///
/// Uses `replace: true` (`window.history.replaceState`) so in-screen changes
/// (turning a Bible chapter, switching Missal dates, turning Library sections,
/// updating Search filters, or changing quote themes) stay bookmarkable and
/// survive page reload without breaking Browser Back/Forward.
class WebUrlSync {
  const WebUrlSync._();

  static String? _lastSyncedLocation;

  /// Test-only hook to observe URL sync calls in non-web widget tests.
  @visibleForTesting
  static void Function(String location)? onSyncForTesting;

  @visibleForTesting
  static void resetForTesting() {
    _lastSyncedLocation = null;
    onSyncForTesting = null;
  }

  static void replaceLocation(String location) {
    final normalized = location.trim();
    if (normalized.isEmpty || !normalized.startsWith('/')) return;
    if (_lastSyncedLocation == normalized) return;
    _lastSyncedLocation = normalized;

    final testHook = onSyncForTesting;
    if (testHook != null) {
      testHook(normalized);
      return;
    }

    if (!kIsWeb) return;
    final uri = Uri.tryParse(normalized);
    if (uri == null) return;
    SystemNavigator.routeInformationUpdated(uri: uri, replace: true);
  }

  /// Clears cached last-synced location (e.g. when switching tabs via GoRouter)
  /// so returning to a previously visited in-screen location can re-sync.
  static void clearLastSynced() {
    _lastSyncedLocation = null;
  }
}
