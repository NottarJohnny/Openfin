import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single genre entry returned by `GET Genres`.
@immutable
final class JellyfinGenreDto {
  /// Creates a [JellyfinGenreDto].
  const JellyfinGenreDto({required this.id, required this.name});

  /// Parses a single genre object, returning `null` if the entry lacks a
  /// non-empty `Id` or `Name`.
  static JellyfinGenreDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final Object? rawId = rawJson['Id'];
    final Object? rawName = rawJson['Name'];

    if (rawId is! String || rawId.trim().isEmpty) {
      return null;
    }
    if (rawName is! String || rawName.trim().isEmpty) {
      return null;
    }

    return JellyfinGenreDto(id: rawId.trim(), name: rawName.trim());
  }

  /// Jellyfin genre identifier (`Id`).
  final String id;

  /// Jellyfin genre display name (`Name`).
  final String name;
}
