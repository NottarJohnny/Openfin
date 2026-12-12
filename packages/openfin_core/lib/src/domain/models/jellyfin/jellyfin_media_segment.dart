import 'package:meta/meta.dart';

import 'jellyfin_media_segment_type.dart';

/// Immutable time-bounded media segment returned by Jellyfin's
/// `GET MediaSegments/{itemId}` API (for example Intro, Outro, or Recap).
@immutable
final class JellyfinMediaSegment {
  /// Creates an immutable [JellyfinMediaSegment].
  const JellyfinMediaSegment({
    required this.id,
    required this.itemId,
    required this.type,
    required this.startTicks,
    required this.endTicks,
  });

  /// Jellyfin tick conversion factor (`10,000,000` ticks = 1 second, or
  /// `10` ticks = 1 microsecond).
  static const int ticksPerMicrosecond = 10;

  /// Unique segment identifier returned by Jellyfin.
  final String id;

  /// Jellyfin media item identifier to which this segment belongs.
  final String itemId;

  /// Semantic category of this segment.
  final JellyfinMediaSegmentType type;

  /// Segment start timestamp in Jellyfin ticks.
  final int startTicks;

  /// Segment end timestamp in Jellyfin ticks.
  final int endTicks;

  /// Segment start position converted to a Dart [Duration].
  Duration get startDuration =>
      Duration(microseconds: startTicks ~/ ticksPerMicrosecond);

  /// Segment end position converted to a Dart [Duration].
  Duration get endDuration =>
      Duration(microseconds: endTicks ~/ ticksPerMicrosecond);

  /// Returns `true` when [position] lies within `[startDuration, endDuration)`.
  bool containsPosition(Duration position) {
    return position >= startDuration && position < endDuration;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinMediaSegment &&
        other.id == id &&
        other.itemId == itemId &&
        other.type == type &&
        other.startTicks == startTicks &&
        other.endTicks == endTicks;
  }

  @override
  int get hashCode => Object.hash(id, itemId, type, startTicks, endTicks);

  @override
  String toString() {
    return 'JellyfinMediaSegment('
        'id: $id, '
        'itemId: $itemId, '
        'type: $type, '
        'startTicks: $startTicks, '
        'endTicks: $endTicks'
        ')';
  }
}
