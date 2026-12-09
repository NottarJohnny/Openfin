import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'movies_jellyfin_session_state.dart';

/// Reactive bridge provider exposing the active [MoviesJellyfinSessionState]
/// to `feature_movies`.
///
/// Overridden in the app composition root (`OpenfinMobileBootstrap`) to read
/// from `jellyfinConnectionProvider` without introducing a horizontal feature
/// dependency on `feature_settings`.
final Provider<MoviesJellyfinSessionState> moviesJellyfinSessionProvider =
    Provider<MoviesJellyfinSessionState>(
      (Ref ref) => MoviesJellyfinSessionState.unconfigured,
    );
