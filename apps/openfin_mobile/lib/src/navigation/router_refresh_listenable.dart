import 'package:flutter/foundation.dart';

/// Minimal [ChangeNotifier] bridging Riverpod feature-flag updates to
/// `GoRouter.refreshListenable` so disabling an active module immediately
/// re-evaluates route guards without recreating the `GoRouter` instance.
final class RouterRefreshListenable extends ChangeNotifier {
  /// Triggers `GoRouter` to re-run its `redirect` callback.
  void notifyRouteGuardsChanged() {
    notifyListeners();
  }
}
