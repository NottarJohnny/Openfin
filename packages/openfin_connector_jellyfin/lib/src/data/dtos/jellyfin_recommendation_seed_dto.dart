import 'package:meta/meta.dart';

/// Raw JSON DTO representing a Jellyfin item returned by
/// `GET Users/{userId}/Items` with `Fields=ProviderIds` used as a candidate
/// recommendation seed.
@immutable
final class JellyfinRecommendationSeedDto {
  /// Creates a [JellyfinRecommendationSeedDto].
  const JellyfinRecommendationSeedDto({
    required this.id,
    required this.name,
    required this.type,
    this.tmdbProviderId,
    this.isFavorite = false,
  });

  /// Attempts to parse a single Jellyfin `BaseItemDto` map, returning `null`
  /// when `Id`, `Name`, or `Type` is missing or empty.
  static JellyfinRecommendationSeedDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final String? id = _readOptionalString(rawJson['Id']);
    final String? name = _readOptionalString(rawJson['Name']);
    final String? type = _readOptionalString(rawJson['Type']);
    if (id == null || name == null || type == null) {
      return null;
    }

    String? tmdbProviderId;
    final Object? rawProviderIds = rawJson['ProviderIds'];
    if (rawProviderIds is Map<Object?, Object?>) {
      tmdbProviderId = _readOptionalString(
        rawProviderIds['Tmdb'] ?? rawProviderIds['tmdb'],
      );
    }

    bool isFavorite = false;
    final Object? rawUserData = rawJson['UserData'];
    if (rawUserData is Map<Object?, Object?>) {
      isFavorite = rawUserData['IsFavorite'] == true;
    }

    return JellyfinRecommendationSeedDto(
      id: id,
      name: name,
      type: type,
      tmdbProviderId: tmdbProviderId,
      isFavorite: isFavorite,
    );
  }

  /// Jellyfin item identifier (`Id`).
  final String id;

  /// Localized display title (`Name`).
  final String name;

  /// Raw Jellyfin item type (`Movie` or `Series`).
  final String type;

  /// Optional raw TMDB identifier string (`ProviderIds.Tmdb`).
  final String? tmdbProviderId;

  /// Whether the signed-in Jellyfin user has favorited this item.
  final bool isFavorite;

  static String? _readOptionalString(Object? rawValue) {
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      return rawValue.trim();
    }
    return null;
  }
}
