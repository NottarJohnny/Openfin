/// Classification of a media trailer candidate.
///
/// Only [trailer] and [teaser] entries are retained by Openfin; unrelated clips
/// (behind-the-scenes, featurettes, bloopers) are filtered out at the mapper
/// boundary.
enum MediaTrailerKind {
  /// Full promotional trailer prioritized ahead of teasers.
  trailer,

  /// Short teaser preview used only when no [trailer] candidate exists.
  teaser,
}
