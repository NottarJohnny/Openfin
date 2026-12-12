import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single entry in Jellyfin's `RemoteTrailers[]`
/// array returned by `GET Users/{userId}/Items/{itemId}?Fields=RemoteTrailers`.
@immutable
final class JellyfinRemoteTrailerDto {
  /// Creates a [JellyfinRemoteTrailerDto].
  const JellyfinRemoteTrailerDto({required this.url, this.name});

  /// Attempts to parse [rawJson] into a [JellyfinRemoteTrailerDto], returning
  /// `null` when [rawJson] is not a JSON object or lacks a non-empty `Url`.
  static JellyfinRemoteTrailerDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }
    final Object? rawUrl = rawJson['Url'];
    if (rawUrl is! String || rawUrl.trim().isEmpty) {
      return null;
    }
    final Object? rawName = rawJson['Name'];
    final String? trimmedName = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : null;
    return JellyfinRemoteTrailerDto(url: rawUrl.trim(), name: trimmedName);
  }

  /// Remote trailer URL (typically a YouTube watch or short URL).
  final String url;

  /// Optional human-readable trailer title.
  final String? name;
}
