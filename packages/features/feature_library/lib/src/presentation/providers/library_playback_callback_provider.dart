import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable typed playback handoff callback invoked when the user activates
/// Watch, Resume, Restart, or Episode Watch on a Jellyfin media item.
///
/// When `null` (default until `openfin_player` is integrated in #24),
/// `LibraryMediaDetailContainerWidget` displays a localized *"Video player
/// coming soon"* feedback banner instead of throwing.
final Provider<ValueChanged<MediaPlaybackIntent>?>
libraryPlaybackCallbackProvider = Provider<ValueChanged<MediaPlaybackIntent>?>((
  Ref ref,
) {
  return null;
});
