import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_genre_dto.dart';

/// Maps raw Jellyfin genre DTOs from `GET Genres` into [JellyfinSeriesGenre]
/// domain entities.
abstract final class JellyfinSeriesGenreMapper {
  /// Converts a raw `Items` JSON list from `GET Genres` into an unmodifiable
  /// list of [JellyfinSeriesGenre] instances.
  static List<JellyfinSeriesGenre> toDomainList(List<Object?> rawItems) {
    final List<JellyfinSeriesGenre> genres = <JellyfinSeriesGenre>[];
    for (final Object? rawEntry in rawItems) {
      final JellyfinGenreDto? dto = JellyfinGenreDto.tryFromJson(rawEntry);
      if (dto == null) {
        continue;
      }
      genres.add(JellyfinSeriesGenre(id: dto.id, name: dto.name));
    }
    return List<JellyfinSeriesGenre>.unmodifiable(genres);
  }
}
