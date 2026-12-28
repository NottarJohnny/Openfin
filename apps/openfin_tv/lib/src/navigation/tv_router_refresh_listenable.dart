import 'package:flutter/foundation.dart';

/// [ChangeNotifier] bridged into `GoRouter.refreshListenable` so live
/// `featureFlagsProvider` mutations immediately re-evaluate TV route guards
/// and redirect away from disabled modules.
final class TvRouterRefreshListenable extends ChangeNotifier {
  /// Triggers `GoRouter`'s redirect evaluation after feature-flag updates.
  void notifyRouteGuardsChanged() {
    notifyListeners();
  }
}
