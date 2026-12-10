import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'series_jellyfin_session_state.dart';

/// Reactive bridge provider exposing the active [SeriesJellyfinSessionState]
/// to `feature_series`.
///
/// Overridden in the app composition root (`OpenfinMobileBootstrap`) to read
/// from `jellyfinConnectionProvider` without introducing a horizontal feature
/// dependency on `feature_settings`.
final Provider<SeriesJellyfinSessionState> seriesJellyfinSessionProvider =
    Provider<SeriesJellyfinSessionState>(
      (Ref ref) => SeriesJellyfinSessionState.unconfigured,
    );
