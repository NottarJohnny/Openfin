import 'package:meta/meta.dart';

/// Immutable match result returned when a Seerr catalogue item resolves to a
/// matching item inside the user's connected Jellyfin library via TMDB or IMDb
/// external identifiers.
@immutable
final class JellyfinCrossLinkMatch {
  /// Creates an immutable [JellyfinCrossLinkMatch].
  const JellyfinCrossLinkMatch({
    required this.jellyfinItemId,
    required this.isSeries,
    required this.title,
  });

  /// Matched Jellyfin item identifier used to deep-link into `feature_library`.
  final String jellyfinItemId;

  /// Whether the matched Jellyfin item is a TV series (`true`) or movie
  /// (`false`).
  final bool isSeries;

  /// Matched Jellyfin item display title.
  final String title;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinCrossLinkMatch &&
        other.jellyfinItemId == jellyfinItemId &&
        other.isSeries == isSeries &&
        other.title == title;
  }

  @override
  int get hashCode => Object.hash(jellyfinItemId, isSeries, title);

  @override
  String toString() {
    return 'JellyfinCrossLinkMatch('
        'jellyfinItemId: $jellyfinItemId, '
        'isSeries: $isSeries, '
        'title: $title'
        ')';
  }
}
