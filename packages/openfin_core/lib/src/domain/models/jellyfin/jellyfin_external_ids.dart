import 'package:meta/meta.dart';

/// Immutable external provider identifiers (TMDB and IMDb) extracted from a
/// Jellyfin item's `ProviderIds` map.
///
/// Used for cross-module availability matching between Seerr and Jellyfin.
@immutable
final class JellyfinExternalIds {
  /// Creates an immutable [JellyfinExternalIds].
  const JellyfinExternalIds({this.tmdbId, this.imdbId});

  /// Empty external identifiers instance when neither TMDB nor IMDb is known.
  static const JellyfinExternalIds empty = JellyfinExternalIds();

  /// Optional numeric TMDB identifier (`ProviderIds["Tmdb"]`).
  final int? tmdbId;

  /// Optional IMDb identifier (`ProviderIds["Imdb"]`, for example `tt1375666`).
  final String? imdbId;

  /// Returns `true` when at least one external identifier is present.
  bool get hasAnyId =>
      tmdbId != null || (imdbId != null && imdbId!.trim().isNotEmpty);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinExternalIds &&
        other.tmdbId == tmdbId &&
        other.imdbId == imdbId;
  }

  @override
  int get hashCode => Object.hash(tmdbId, imdbId);

  @override
  String toString() {
    return 'JellyfinExternalIds(tmdbId: $tmdbId, imdbId: $imdbId)';
  }
}
