import 'jellyfin_media_source_dto.dart';

/// Raw DTO parsing Jellyfin's `POST Items/{itemId}/PlaybackInfo` JSON response.
final class JellyfinPlaybackInfoDto {
  /// Creates a [JellyfinPlaybackInfoDto].
  const JellyfinPlaybackInfoDto({
    required this.playSessionId,
    required this.mediaSources,
  });

  /// Parses a [JellyfinPlaybackInfoDto] from decoded JSON [rawJson].
  ///
  /// Throws a [FormatException] when [rawJson] is not a JSON object or lacks
  /// a valid `MediaSources` array.
  factory JellyfinPlaybackInfoDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Jellyfin PlaybackInfo response must be a JSON object.',
      );
    }

    final Object? rawSessionId = rawJson['PlaySessionId'];
    final String parsedSessionId =
        rawSessionId is String && rawSessionId.trim().isNotEmpty
        ? rawSessionId.trim()
        : '';

    final Object? rawSources = rawJson['MediaSources'];
    if (rawSources is! List<Object?>) {
      throw const FormatException(
        'Jellyfin PlaybackInfo response is missing MediaSources array.',
      );
    }

    final List<JellyfinMediaSourceDto> parsedSources = <JellyfinMediaSourceDto>[
      for (final Object? entry in rawSources)
        if (entry is Map<Object?, Object?>)
          JellyfinMediaSourceDto.fromJson(entry),
    ];

    return JellyfinPlaybackInfoDto(
      playSessionId: parsedSessionId,
      mediaSources: List<JellyfinMediaSourceDto>.unmodifiable(parsedSources),
    );
  }

  /// Server-generated session identifier (`PlaySessionId`).
  final String playSessionId;

  /// Parsed `MediaSources` list from `PlaybackInfo`.
  final List<JellyfinMediaSourceDto> mediaSources;
}
