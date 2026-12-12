/// Semantic category of a Jellyfin `MediaSegment` returned by
/// `GET MediaSegments/{itemId}`.
enum JellyfinMediaSegmentType {
  /// Opening title / intro sequence eligible for a Skip Intro pill.
  intro,

  /// End credits / outro sequence eligible for a Skip Outro pill and Up Next
  /// trigger.
  outro,

  /// "Previously on..." recap sequence eligible for a Skip Recap pill.
  recap,

  /// Commercial / ad break segment.
  commercial,

  /// Next-episode preview / teaser segment.
  preview,

  /// Unrecognized or server-specific segment type.
  unknown,
}
