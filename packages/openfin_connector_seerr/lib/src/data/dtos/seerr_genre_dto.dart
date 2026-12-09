import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single TMDB/Seerr genre entry returned by
/// `/api/v1/genres/movie` or `/api/v1/genres/tv`.
@immutable
final class SeerrGenreDto {
  /// Creates a [SeerrGenreDto].
  const SeerrGenreDto({required this.id, required this.name});

  /// Parses a JSON object into a [SeerrGenreDto].
  factory SeerrGenreDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException('Expected a JSON object for Seerr genre.');
    }

    final Object? rawId = rawJson['id'];
    final Object? rawName = rawJson['name'];
    if (rawId is! int || rawName is! String || rawName.trim().isEmpty) {
      throw const FormatException(
        'Seerr genre entry requires an integer id and non-empty name.',
      );
    }

    return SeerrGenreDto(id: rawId, name: rawName.trim());
  }

  /// Numeric TMDB genre identifier.
  final int id;

  /// Localized genre display label.
  final String name;
}
