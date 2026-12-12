import 'package:meta/meta.dart';

import 'media_trailer_kind.dart';
import 'media_trailer_origin.dart';

/// Immutable trailer candidate attached to a Movie or TV Series detail record.
///
/// Represents either a Jellyfin server-hosted Local Trailer ([directStreamUrl]
/// populated) or a remote YouTube trailer ([youtubeVideoKey] and
/// [externalLaunchUrl] populated).
@immutable
final class MediaTrailerSource {
  /// Creates an immutable [MediaTrailerSource].
  MediaTrailerSource({
    required this.id,
    required this.origin,
    required this.kind,
    required this.name,
    this.isOfficial = false,
    this.languageCode,
    this.youtubeVideoKey,
    this.directStreamUrl,
    Map<String, String> httpHeaders = const <String, String>{},
    this.externalLaunchUrl,
  }) : httpHeaders = Map<String, String>.unmodifiable(httpHeaders);

  /// Stable identifier for this trailer candidate (for example a Jellyfin
  /// trailer item ID or canonical YouTube video ID).
  final String id;

  /// Origin backend providing this trailer.
  final MediaTrailerOrigin origin;

  /// Whether this entry is a full [MediaTrailerKind.trailer] or a
  /// [MediaTrailerKind.teaser].
  final MediaTrailerKind kind;

  /// Human-readable trailer title reported by Seerr or Jellyfin.
  final String name;

  /// Whether the upstream metadata marks this trailer as official.
  final bool isOfficial;

  /// Optional normalized ISO 639-1 language code (for example `en`, `fr`).
  final String? languageCode;

  /// Canonical 11-character (or provider-supplied) YouTube video identifier
  /// when [origin] is [MediaTrailerOrigin.youtube].
  final String? youtubeVideoKey;

  /// Direct HTTPS stream URL when [origin] is
  /// [MediaTrailerOrigin.jellyfinLocal].
  final String? directStreamUrl;

  /// Unmodifiable HTTP headers required when streaming [directStreamUrl]
  /// (for example Jellyfin `Authorization` headers).
  final Map<String, String> httpHeaders;

  /// Optional HTTPS external watch URL (for example
  /// `https://www.youtube.com/watch?v=<key>`) offered as a fallback in the
  /// fullscreen trailer player when native stream extraction fails.
  final String? externalLaunchUrl;

  /// Returns `true` when this trailer is served directly by Jellyfin.
  bool get isJellyfinLocal => origin == MediaTrailerOrigin.jellyfinLocal;

  /// Returns `true` when this trailer references a remote YouTube video.
  bool get isYouTube => origin == MediaTrailerOrigin.youtube;

  /// Returns a stable cache/identity key suitable for detecting trailer changes
  /// across rapid Master-Detail item switches.
  String get uniqueKey =>
      '${origin.name}:$id:${youtubeVideoKey ?? directStreamUrl ?? ''}';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! MediaTrailerSource ||
        other.id != id ||
        other.origin != origin ||
        other.kind != kind ||
        other.name != name ||
        other.isOfficial != isOfficial ||
        other.languageCode != languageCode ||
        other.youtubeVideoKey != youtubeVideoKey ||
        other.directStreamUrl != directStreamUrl ||
        other.externalLaunchUrl != externalLaunchUrl ||
        other.httpHeaders.length != httpHeaders.length) {
      return false;
    }
    for (final MapEntry<String, String> headerEntry in httpHeaders.entries) {
      if (other.httpHeaders[headerEntry.key] != headerEntry.value) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    id,
    origin,
    kind,
    name,
    isOfficial,
    languageCode,
    youtubeVideoKey,
    directStreamUrl,
    Object.hashAllUnordered(
      httpHeaders.entries.map(
        (MapEntry<String, String> headerEntry) =>
            Object.hash(headerEntry.key, headerEntry.value),
      ),
    ),
    externalLaunchUrl,
  );

  @override
  String toString() {
    return 'MediaTrailerSource('
        'id: $id, '
        'origin: $origin, '
        'kind: $kind, '
        'isOfficial: $isOfficial, '
        'languageCode: $languageCode'
        ')';
  }
}
