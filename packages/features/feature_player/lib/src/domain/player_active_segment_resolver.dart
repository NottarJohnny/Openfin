import 'package:openfin_core/openfin_core.dart';

/// Pure-Dart resolver determining which skippable Jellyfin `MediaSegment`
/// (`Intro`, `Outro`, or `Recap`) is currently active at a playback timestamp
/// and whether the **Up Next** auto-play countdown should trigger.
abstract final class PlayerActiveSegmentResolver {
  /// Final remaining playback window (`15 seconds`) triggering the Up Next card
  /// when no `Outro` segment is provided by the Jellyfin server.
  static const Duration upNextFinalWindow = Duration(seconds: 15);

  /// Segment types eligible for floating Skip pills.
  static const Set<JellyfinMediaSegmentType> skippableTypes =
      <JellyfinMediaSegmentType>{
        JellyfinMediaSegmentType.intro,
        JellyfinMediaSegmentType.outro,
        JellyfinMediaSegmentType.recap,
      };

  /// Returns the currently active skippable segment at [position], or `null`
  /// when Skip Segments are disabled or no skippable segment contains
  /// [position].
  static JellyfinMediaSegment? resolveActiveSkippableSegment({
    required List<JellyfinMediaSegment> segments,
    required Duration position,
    required bool isSkipSegmentsEnabled,
  }) {
    if (!isSkipSegmentsEnabled || segments.isEmpty) {
      return null;
    }
    for (final JellyfinMediaSegment segment in segments) {
      if (skippableTypes.contains(segment.type) &&
          segment.containsPosition(position)) {
        return segment;
      }
    }
    return null;
  }

  /// Determines whether the **Up Next** countdown card should trigger at the
  /// current playback position.
  ///
  /// Returns `true` when ALL conditions hold:
  /// - `isAutoplayNextEnabled` is `true`,
  /// - `hasNextEpisode` is `true`,
  /// - `isUpNextCancelled` is `false` (user has not dismissed it for this
  ///   episode), AND
  /// - Either playback is inside an `Outro` segment, OR playback reached
  ///   completion (`isCompleted`), OR remaining duration is `<= 15 seconds`
  ///   (for media longer than 15 seconds).
  static bool shouldTriggerUpNext({
    required List<JellyfinMediaSegment> segments,
    required Duration position,
    required Duration duration,
    required bool isCompleted,
    required bool isAutoplayNextEnabled,
    required bool hasNextEpisode,
    required bool isUpNextCancelled,
  }) {
    if (!isAutoplayNextEnabled || !hasNextEpisode || isUpNextCancelled) {
      return false;
    }
    if (isCompleted) {
      return true;
    }
    for (final JellyfinMediaSegment segment in segments) {
      if (segment.type == JellyfinMediaSegmentType.outro &&
          segment.containsPosition(position)) {
        return true;
      }
    }
    if (duration > upNextFinalWindow) {
      final Duration remaining = duration - position;
      if (remaining <= upNextFinalWindow && remaining >= Duration.zero) {
        return true;
      }
    }
    return false;
  }
}
