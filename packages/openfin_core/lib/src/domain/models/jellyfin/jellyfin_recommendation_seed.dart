import 'package:meta/meta.dart';

import '../seerr/seerr_media_type.dart';

/// Immutable recommendation seed extracted from the user's Jellyfin watch
/// history or favorites to power contextualized Seerr recommendations
/// ("Because you watched {title}").
@immutable
final class JellyfinRecommendationSeed {
  /// Creates an immutable [JellyfinRecommendationSeed].
  const JellyfinRecommendationSeed({
    required this.tmdbId,
    required this.mediaType,
    required this.title,
    required this.jellyfinItemId,
    this.isFavorite = false,
  });

  /// Positive numeric TMDB identifier used to query Seerr recommendations.
  final int tmdbId;

  /// Whether this Jellyfin seed corresponds to a movie or TV series.
  final SeerrMediaType mediaType;

  /// Localized display title rendered in the recommendation rail heading.
  final String title;

  /// Source Jellyfin item identifier (`Id`).
  final String jellyfinItemId;

  /// Whether this seed originated from or is marked as a Jellyfin favorite.
  final bool isFavorite;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinRecommendationSeed &&
        other.tmdbId == tmdbId &&
        other.mediaType == mediaType &&
        other.title == title &&
        other.jellyfinItemId == jellyfinItemId &&
        other.isFavorite == isFavorite;
  }

  @override
  int get hashCode =>
      Object.hash(tmdbId, mediaType, title, jellyfinItemId, isFavorite);

  @override
  String toString() {
    return 'JellyfinRecommendationSeed('
        'tmdbId: $tmdbId, '
        'mediaType: $mediaType, '
        'title: $title, '
        'jellyfinItemId: $jellyfinItemId, '
        'isFavorite: $isFavorite'
        ')';
  }
}
