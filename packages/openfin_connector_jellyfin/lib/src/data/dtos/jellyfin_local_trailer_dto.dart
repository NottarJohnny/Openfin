import 'package:meta/meta.dart';

/// Raw JSON DTO representing a server-hosted local trailer item returned by
/// `GET Users/{userId}/Items/{itemId}/LocalTrailers`.
@immutable
final class JellyfinLocalTrailerDto {
  /// Creates a [JellyfinLocalTrailerDto].
  const JellyfinLocalTrailerDto({
    required this.id,
    required this.name,
    this.primaryMediaSourceId,
  });

  /// Attempts to parse [rawJson] into a [JellyfinLocalTrailerDto], returning
  /// `null` when [rawJson] is not a JSON object or lacks a non-empty `Id`.
  static JellyfinLocalTrailerDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }
    final Object? rawId = rawJson['Id'];
    if (rawId is! String || rawId.trim().isEmpty) {
      return null;
    }
    final Object? rawName = rawJson['Name'];
    final String resolvedName = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : 'Trailer';

    String? primaryMediaSourceId;
    final Object? rawMediaSources = rawJson['MediaSources'];
    if (rawMediaSources is List<Object?> && rawMediaSources.isNotEmpty) {
      final Object? firstSource = rawMediaSources.first;
      if (firstSource is Map<Object?, Object?>) {
        final Object? rawSourceId = firstSource['Id'];
        if (rawSourceId is String && rawSourceId.trim().isNotEmpty) {
          primaryMediaSourceId = rawSourceId.trim();
        }
      }
    }

    return JellyfinLocalTrailerDto(
      id: rawId.trim(),
      name: resolvedName,
      primaryMediaSourceId: primaryMediaSourceId,
    );
  }

  /// Unique Jellyfin trailer item identifier (`Id`).
  final String id;

  /// Display title of the local trailer (`Name`).
  final String name;

  /// Optional primary `MediaSources[0].Id` used for direct stream resolution.
  final String? primaryMediaSourceId;
}
