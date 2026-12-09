import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'catalogue_seerr_session_state.dart';

/// Reactive bridge provider supplying the active Seerr session credentials and
/// app locale to `feature_catalogue` without importing `feature_settings` or
/// any connector package.
///
/// Overridden in the app composition root (`OpenfinMobileBootstrap`).
final Provider<CatalogueSeerrSessionState> catalogueSeerrSessionProvider =
    Provider<CatalogueSeerrSessionState>((Ref ref) {
      return CatalogueSeerrSessionState.unconfigured;
    });
