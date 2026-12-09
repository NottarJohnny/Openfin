import 'package:openfin_core/openfin_core.dart';

import '../dtos/seerr_genre_dto.dart';

/// Maps [SeerrGenreDto] payloads into immutable [SeerrGenre] domain models.
abstract final class SeerrGenreMapper {
  /// Maps a single [dto] into a [SeerrGenre].
  static SeerrGenre toDomain(SeerrGenreDto dto) {
    return SeerrGenre(id: dto.id, name: dto.name);
  }

  /// Parses a raw Seerr genre JSON array into an unmodifiable list of
  /// [SeerrGenre] models.
  static List<SeerrGenre> fromJsonList(Object? rawJson) {
    if (rawJson is! List<Object?>) {
      throw const FormatException(
        'Expected a JSON array for Seerr genres response.',
      );
    }

    final List<SeerrGenre> genres = <SeerrGenre>[];
    for (final Object? entry in rawJson) {
      if (entry is Map<Object?, Object?> &&
          entry['id'] is int &&
          entry['name'] is String &&
          (entry['name']! as String).trim().isNotEmpty) {
        genres.add(toDomain(SeerrGenreDto.fromJson(entry)));
      }
    }
    return List<SeerrGenre>.unmodifiable(genres);
  }
}
