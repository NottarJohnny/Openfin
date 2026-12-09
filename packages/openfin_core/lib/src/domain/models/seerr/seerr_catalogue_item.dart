import 'package:meta/meta.dart';

import 'seerr_media_availability_status.dart';
import 'seerr_media_type.dart';

/// Immutable domain model representing a single movie or TV series returned by
/// Seerr discovery, trending, or search endpoints.
@immutable
final class SeerrCatalogueItem {
  /// Creates an immutable [SeerrCatalogueItem].
  ///
  /// [genreIds] is defensively wrapped in an unmodifiable list view so callers
  /// cannot mutate cached catalogue items in place.
  SeerrCatalogueItem({
    required this.tmdbId,
    required this.mediaType,
    required this.title,
    this.overview,
    this.posterUrl,
    this.backdropUrl,
    this.voteAverage,
    this.voteCount,
    this.releaseDate,
    this.releaseYear,
    Iterable<int> genreIds = const <int>[],
    this.originalLanguage,
    this.availabilityStatus = SeerrMediaAvailabilityStatus.unknown,
  }) : genreIds = List<int>.unmodifiable(genreIds);

  /// Stable numeric TMDB identifier for this title.
  final int tmdbId;

  /// Whether this item is a [SeerrMediaType.movie] or [SeerrMediaType.tv].
  final SeerrMediaType mediaType;

  /// Localized display title (movie `title` or TV `name`).
  final String title;

  /// Optional synopsis/overview text returned by Seerr/TMDB.
  final String? overview;

  /// Optional absolute HTTPS URL for the 2:3 poster image.
  final String? posterUrl;

  /// Optional absolute HTTPS URL for the 16:9 backdrop image.
  final String? backdropUrl;

  /// Optional average TMDB score on a `0.0`–`10.0` scale.
  final double? voteAverage;

  /// Optional number of TMDB user ratings recorded for this title.
  final int? voteCount;

  /// Optional raw ISO date string (`YYYY-MM-DD`) returned by Seerr/TMDB.
  final String? releaseDate;

  /// Optional parsed 4-digit release or first-air year.
  final int? releaseYear;

  /// Unmodifiable list of TMDB genre identifiers associated with this title.
  final List<int> genreIds;

  /// Optional ISO 639-1 original language code (for example `en`, `fr`, `ja`).
  final String? originalLanguage;

  /// Seerr request/library availability status for this title.
  final SeerrMediaAvailabilityStatus availabilityStatus;

  /// Composite identity key (`movie:123` or `tv:123`) guaranteed unique across
  /// mixed movie + series feeds.
  String get compositeKey => '${mediaType.name}:$tmdbId';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! SeerrCatalogueItem ||
        other.tmdbId != tmdbId ||
        other.mediaType != mediaType ||
        other.title != title ||
        other.overview != overview ||
        other.posterUrl != posterUrl ||
        other.backdropUrl != backdropUrl ||
        other.voteAverage != voteAverage ||
        other.voteCount != voteCount ||
        other.releaseDate != releaseDate ||
        other.releaseYear != releaseYear ||
        other.originalLanguage != originalLanguage ||
        other.availabilityStatus != availabilityStatus ||
        other.genreIds.length != genreIds.length) {
      return false;
    }
    for (int genreIndex = 0; genreIndex < genreIds.length; genreIndex++) {
      if (other.genreIds[genreIndex] != genreIds[genreIndex]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    tmdbId,
    mediaType,
    title,
    overview,
    posterUrl,
    backdropUrl,
    voteAverage,
    voteCount,
    releaseDate,
    releaseYear,
    Object.hashAll(genreIds),
    originalLanguage,
    availabilityStatus,
  );

  @override
  String toString() {
    return 'SeerrCatalogueItem('
        'tmdbId: $tmdbId, '
        'mediaType: $mediaType, '
        'title: $title, '
        'releaseYear: $releaseYear, '
        'voteAverage: $voteAverage, '
        'availabilityStatus: $availabilityStatus'
        ')';
  }
}
