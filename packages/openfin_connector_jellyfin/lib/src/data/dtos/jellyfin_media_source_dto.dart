/// Raw DTO parsing a single `MediaSourceInfo` entry inside Jellyfin's
/// `POST Items/{itemId}/PlaybackInfo` JSON response.
final class JellyfinMediaSourceDto {
  /// Creates a [JellyfinMediaSourceDto].
  const JellyfinMediaSourceDto({
    required this.id,
    required this.name,
    required this.supportsDirectPlay,
    required this.supportsDirectStream,
    required this.supportsTranscoding,
    required this.mediaStreams,
    this.container,
    this.bitrate,
    this.sizeBytes,
    this.runTimeTicks,
    this.transcodingUrl,
    this.defaultAudioStreamIndex,
    this.defaultSubtitleStreamIndex,
  });

  /// Parses a [JellyfinMediaSourceDto] from decoded JSON [rawJson].
  ///
  /// Throws a [FormatException] if [rawJson] is not a JSON object or lacks a
  /// non-empty `Id`.
  factory JellyfinMediaSourceDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Jellyfin MediaSource entry must be a JSON object.',
      );
    }

    final Object? rawId = rawJson['Id'];
    if (rawId is! String || rawId.trim().isEmpty) {
      throw const FormatException(
        'Jellyfin MediaSource entry is missing a non-empty Id.',
      );
    }

    final Object? rawName = rawJson['Name'];
    final String parsedName = rawName is String && rawName.trim().isNotEmpty
        ? rawName.trim()
        : rawId.trim();

    final Object? rawStreams = rawJson['MediaStreams'];
    final List<Map<Object?, Object?>> parsedStreams = <Map<Object?, Object?>>[];
    if (rawStreams is List<Object?>) {
      for (final Object? entry in rawStreams) {
        if (entry is Map<Object?, Object?>) {
          parsedStreams.add(entry);
        }
      }
    }

    return JellyfinMediaSourceDto(
      id: rawId.trim(),
      name: parsedName,
      container: _parseOptionalString(rawJson['Container']),
      bitrate: _parseOptionalInt(rawJson['Bitrate']),
      sizeBytes: _parseOptionalInt(rawJson['Size']),
      runTimeTicks: _parseOptionalInt(rawJson['RunTimeTicks']),
      supportsDirectPlay: rawJson['SupportsDirectPlay'] == true,
      supportsDirectStream: rawJson['SupportsDirectStream'] == true,
      supportsTranscoding: rawJson['SupportsTranscoding'] == true,
      transcodingUrl: _parseOptionalString(rawJson['TranscodingUrl']),
      defaultAudioStreamIndex: _parseOptionalInt(
        rawJson['DefaultAudioStreamIndex'],
      ),
      defaultSubtitleStreamIndex: _parseOptionalInt(
        rawJson['DefaultSubtitleStreamIndex'],
      ),
      mediaStreams: List<Map<Object?, Object?>>.unmodifiable(parsedStreams),
    );
  }

  /// Leniently parses a [JellyfinMediaSourceDto] from [rawJson], returning
  /// `null` when malformed or missing a non-empty `Id`.
  ///
  /// Used by detail and episode list DTOs where a single malformed
  /// `MediaSources` entry must not fail the entire item response.
  static JellyfinMediaSourceDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }
    final Object? rawId = rawJson['Id'];
    if (rawId is! String || rawId.trim().isEmpty) {
      return null;
    }
    return JellyfinMediaSourceDto.fromJson(rawJson);
  }

  /// Jellyfin `MediaSourceInfo.Id`.
  final String id;

  /// Human-readable source label.
  final String name;

  /// Optional container format string (for example `mkv`, `mp4`).
  final String? container;

  /// Optional bitrate in bits per second.
  final int? bitrate;

  /// Optional physical file size in bytes (`Size`).
  final int? sizeBytes;

  /// Optional runtime in Jellyfin ticks.
  final int? runTimeTicks;

  /// Whether Jellyfin permits Direct Play for this source.
  final bool supportsDirectPlay;

  /// Whether Jellyfin permits Direct Stream for this source.
  final bool supportsDirectStream;

  /// Whether Jellyfin permits HLS transcoding for this source.
  final bool supportsTranscoding;

  /// Relative or absolute HLS transcoding URL returned by Jellyfin.
  final String? transcodingUrl;

  /// Server-recommended default audio stream index.
  final int? defaultAudioStreamIndex;

  /// Server-recommended default subtitle stream index.
  final int? defaultSubtitleStreamIndex;

  /// Raw `MediaStreams` JSON maps associated with this source.
  final List<Map<Object?, Object?>> mediaStreams;

  static String? _parseOptionalString(Object? rawValue) {
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      return rawValue.trim();
    }
    return null;
  }

  static int? _parseOptionalInt(Object? rawValue) {
    if (rawValue is int) {
      return rawValue;
    }
    if (rawValue is num) {
      return rawValue.toInt();
    }
    return null;
  }
}
