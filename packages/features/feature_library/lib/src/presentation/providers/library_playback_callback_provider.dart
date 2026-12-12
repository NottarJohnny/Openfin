import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable async playback handoff callback invoked when the user activates
/// Watch, Resume, Restart, or Episode Watch on a Jellyfin media item.
///
/// Returning a [Future] allows `LibraryMediaDetailContainerWidget` to await
/// returning from the fullscreen video player and automatically refresh
/// Media Detail and Library progress/watched indicators.
final Provider<Future<void> Function(MediaPlaybackIntent)?>
libraryPlaybackCallbackProvider =
    Provider<Future<void> Function(MediaPlaybackIntent)?>((Ref ref) {
      return null;
    });
