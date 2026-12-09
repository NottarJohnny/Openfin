import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single library view entry returned by
/// `GET Users/{userId}/Views`.
@immutable
final class JellyfinLibraryViewDto {
  /// Creates a [JellyfinLibraryViewDto].
  const JellyfinLibraryViewDto({
    required this.id,
    required this.name,
    this.collectionType,
  });

  /// Parses a single library view object, returning `null` if the entry is
  /// malformed or lacks a non-empty `Id` / `Name`.
  static JellyfinLibraryViewDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final Object? rawId = rawJson['Id'];
    final Object? rawName = rawJson['Name'];
    final Object? rawCollectionType = rawJson['CollectionType'];

    if (rawId is! String || rawId.trim().isEmpty) {
      return null;
    }
    if (rawName is! String || rawName.trim().isEmpty) {
      return null;
    }

    return JellyfinLibraryViewDto(
      id: rawId.trim(),
      name: rawName.trim(),
      collectionType: rawCollectionType is String
          ? rawCollectionType.trim().toLowerCase()
          : null,
    );
  }

  /// Jellyfin library identifier (`Id`).
  final String id;

  /// Jellyfin library display name (`Name`).
  final String name;

  /// Normalized lowercase Jellyfin `CollectionType` (for example `'movies'`,
  /// `'tvshows'`, `'music'`, or `null`).
  final String? collectionType;
}
