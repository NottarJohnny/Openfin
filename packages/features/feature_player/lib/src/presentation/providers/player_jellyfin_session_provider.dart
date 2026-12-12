import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/player_jellyfin_session_state.dart';

/// Overridable Riverpod provider bridging the active Jellyfin credentials into
/// `feature_player` without importing `feature_settings`.
final Provider<PlayerJellyfinSessionState> playerJellyfinSessionProvider =
    Provider<PlayerJellyfinSessionState>(
      (Ref ref) => PlayerJellyfinSessionState.unconfigured,
    );
