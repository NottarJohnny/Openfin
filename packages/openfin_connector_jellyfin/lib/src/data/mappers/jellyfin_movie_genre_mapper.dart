import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_genre_dto.dart';

/// Maps raw Jellyfin genre DTOs from `GET Genres` into [JellyfinMovieGenre]
/// domain entities.
abstract final class JellyfinMovieGenreMapper {
  /// Converts a raw `Items` JSON list from `GET Genres` into an unmodifiable
  /// list of [JellyfinMovieGenre] instances.
  static List<JellyfinMovieGenre> toDomainList(List<Object?> rawItems) {
    final List<JellyfinMovieGenre> genres = <JellyfinMovieGenre>[];
    for (final Object? rawEntry in rawItems) {
      final JellyfinGenreDto? dto = JellyfinGenreDto.tryFromJson(rawEntry);
      if (dto == null) {
        continue;
      }
      genres.add(JellyfinMovieGenre(id: dto.id, name: dto.name));
    }
    return List<JellyfinMovieGenre>.unmodifiable(genres);
  }
}
