import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable family key identifying a Seerr Movie or TV Series detail target
/// for `catalogueMediaDetailProvider`.
@immutable
final class CatalogueDetailTarget {
  /// Creates an immutable [CatalogueDetailTarget].
  const CatalogueDetailTarget({required this.tmdbId, required this.mediaType});

  /// Stable numeric TMDB identifier for this title.
  final int tmdbId;

  /// Media type (`SeerrMediaType.movie` or `SeerrMediaType.tv`).
  final SeerrMediaType mediaType;

  /// Returns `true` when [mediaType] is [SeerrMediaType.tv].
  bool get isSeries => mediaType == SeerrMediaType.tv;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CatalogueDetailTarget &&
        other.tmdbId == tmdbId &&
        other.mediaType == mediaType;
  }

  @override
  int get hashCode => Object.hash(tmdbId, mediaType);

  @override
  String toString() =>
      'CatalogueDetailTarget(tmdbId: $tmdbId, mediaType: $mediaType)';
}
