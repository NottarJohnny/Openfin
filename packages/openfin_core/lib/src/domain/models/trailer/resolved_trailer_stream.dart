import 'package:meta/meta.dart';

import 'media_trailer_origin.dart';

/// Immutable resolved media stream ready to be opened by an
/// `OpenfinPlayerEngine`.
///
/// For adaptive HD YouTube streams, [videoStreamUrl] points to a video-only
/// elementary stream while [audioStreamUrl] points to the matching audio-only
/// stream (wired to `libmpv`'s `audio-file` property). For muxed streams or
/// Jellyfin local trailers, [audioStreamUrl] is `null`.
@immutable
final class ResolvedTrailerStream {
  /// Creates an immutable [ResolvedTrailerStream].
  ResolvedTrailerStream({
    required this.videoStreamUrl,
    required this.origin,
    this.audioStreamUrl,
    Map<String, String> httpHeaders = const <String, String>{},
    this.externalLaunchUrl,
  }) : httpHeaders = Map<String, String>.unmodifiable(httpHeaders);

  /// Direct HTTPS video stream URL (muxed or video-only).
  final String videoStreamUrl;

  /// Optional external HTTPS audio stream URL paired with [videoStreamUrl]
  /// when adaptive HD playback splits video and audio tracks.
  final String? audioStreamUrl;

  /// Unmodifiable HTTP headers required when opening the stream.
  final Map<String, String> httpHeaders;

  /// Optional HTTPS watch URL for external app/browser fallback.
  final String? externalLaunchUrl;

  /// Origin backend from which this stream was resolved.
  final MediaTrailerOrigin origin;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! ResolvedTrailerStream ||
        other.videoStreamUrl != videoStreamUrl ||
        other.audioStreamUrl != audioStreamUrl ||
        other.externalLaunchUrl != externalLaunchUrl ||
        other.origin != origin ||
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
    videoStreamUrl,
    audioStreamUrl,
    Object.hashAllUnordered(
      httpHeaders.entries.map(
        (MapEntry<String, String> headerEntry) =>
            Object.hash(headerEntry.key, headerEntry.value),
      ),
    ),
    externalLaunchUrl,
    origin,
  );

  @override
  String toString() {
    return 'ResolvedTrailerStream('
        'origin: $origin, '
        'hasExternalAudio: ${audioStreamUrl != null}, '
        'hasExternalLaunchUrl: ${externalLaunchUrl != null}'
        ')';
  }
}
