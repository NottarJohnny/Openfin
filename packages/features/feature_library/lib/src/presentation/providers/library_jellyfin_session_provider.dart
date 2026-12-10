import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'library_jellyfin_session_state.dart';

/// Reactive bridge provider exposing the active [LibraryJellyfinSessionState]
/// to `feature_library`.
///
/// Overridden in the app composition root (`OpenfinMobileBootstrap`) to read
/// from `feature_settings`'s Jellyfin integration state so `feature_library`
/// never imports `feature_settings`.
final Provider<LibraryJellyfinSessionState> libraryJellyfinSessionProvider =
    Provider<LibraryJellyfinSessionState>(
      (Ref ref) => LibraryJellyfinSessionState.unconfigured,
    );
