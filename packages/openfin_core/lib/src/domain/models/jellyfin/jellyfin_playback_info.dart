import 'package:meta/meta.dart';

import 'jellyfin_playback_source.dart';

/// Top-level negotiated playback payload returned by Jellyfin's
/// `POST Items/{itemId}/PlaybackInfo` endpoint.
@immutable
final class JellyfinPlaybackInfo {
  /// Creates an immutable [JellyfinPlaybackInfo].
  JellyfinPlaybackInfo({
    required this.playSessionId,
    required Iterable<JellyfinPlaybackSource> sources,
  }) : sources = List<JellyfinPlaybackSource>.unmodifiable(sources);

  /// Server-generated session identifier echoed back in all `Sessions/Playing`
  /// lifecycle requests.
  final String playSessionId;

  /// Unmodifiable list of playable media sources returned by Jellyfin.
  final List<JellyfinPlaybackSource> sources;

  /// Primary media source selected for playback, or `null` when [sources] is
  /// empty.
  JellyfinPlaybackSource? get primarySource =>
      sources.isEmpty ? null : sources.first;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! JellyfinPlaybackInfo ||
        other.playSessionId != playSessionId ||
        other.sources.length != sources.length) {
      return false;
    }
    for (int index = 0; index < sources.length; index++) {
      if (other.sources[index] != sources[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(playSessionId, Object.hashAll(sources));

  @override
  String toString() {
    return 'JellyfinPlaybackInfo('
        'playSessionId: $playSessionId, '
        'sourcesCount: ${sources.length}'
        ')';
  }
}
