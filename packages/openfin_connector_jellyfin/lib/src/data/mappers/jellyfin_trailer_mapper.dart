import 'package:openfin_core/openfin_core.dart';

import '../client/jellyfin_api_paths.dart';
import '../dtos/jellyfin_local_trailer_dto.dart';
import '../dtos/jellyfin_remote_trailer_dto.dart';

/// Maps Jellyfin Local Trailer DTOs and Remote Trailer DTOs into immutable
/// [MediaTrailerSource] domain entities.
abstract final class JellyfinTrailerMapper {
  /// Canonical HTTPS YouTube watch URL prefix.
  static const String youtubeWatchUrlPrefix =
      'https://www.youtube.com/watch?v=';

  /// Converts server-hosted [localTrailers] into read-only Direct Play
  /// [MediaTrailerSource] instances.
  ///
  /// Builds subpath-safe HTTPS URLs (`Videos/{trailerId}/stream?Static=true`)
  /// carrying [authorizationHeader] so trailers play directly without calling
  /// `PlaybackInfo` or any `Sessions/Playing*` progress endpoints.
  static List<MediaTrailerSource> mapLocalTrailers({
    required List<JellyfinLocalTrailerDto> localTrailers,
    required String canonicalServerUrl,
    required String accessToken,
    required String authorizationHeader,
  }) {
    final List<MediaTrailerSource> mappedTrailers = <MediaTrailerSource>[];
    final String normalizedBaseUrl = canonicalServerUrl.endsWith('/')
        ? canonicalServerUrl
        : '$canonicalServerUrl/';
    final Uri baseUri = Uri.parse(normalizedBaseUrl);

    for (final JellyfinLocalTrailerDto trailerDto in localTrailers) {
      final String sourceId = trailerDto.primaryMediaSourceId ?? trailerDto.id;
      final Uri streamUri = baseUri
          .resolve(JellyfinApiPaths.videoStream(trailerDto.id))
          .replace(
            queryParameters: <String, String>{
              'Static': 'true',
              'MediaSourceId': sourceId,
              'api_key': accessToken,
            },
          );

      mappedTrailers.add(
        MediaTrailerSource(
          id: trailerDto.id,
          origin: MediaTrailerOrigin.jellyfinLocal,
          kind: MediaTrailerKind.trailer,
          name: trailerDto.name,
          isOfficial: true,
          directStreamUrl: streamUri.toString(),
          httpHeaders: <String, String>{'Authorization': authorizationHeader},
        ),
      );
    }

    return List<MediaTrailerSource>.unmodifiable(mappedTrailers);
  }

  /// Converts Jellyfin `RemoteTrailers[]` entries into YouTube
  /// [MediaTrailerSource] candidates, ignoring non-YouTube or malformed URLs.
  static List<MediaTrailerSource> mapRemoteTrailers(
    List<JellyfinRemoteTrailerDto> remoteTrailers,
  ) {
    final List<MediaTrailerSource> mappedTrailers = <MediaTrailerSource>[];
    final Set<String> seenKeys = <String>{};

    for (final JellyfinRemoteTrailerDto remoteDto in remoteTrailers) {
      final String? videoKey = _extractYouTubeVideoKey(remoteDto.url);
      if (videoKey == null || !seenKeys.add(videoKey)) {
        continue;
      }
      mappedTrailers.add(
        MediaTrailerSource(
          id: videoKey,
          origin: MediaTrailerOrigin.youtube,
          kind: MediaTrailerKind.trailer,
          name: remoteDto.name ?? 'Trailer',
          isOfficial: true,
          youtubeVideoKey: videoKey,
          externalLaunchUrl: '$youtubeWatchUrlPrefix$videoKey',
        ),
      );
    }

    return List<MediaTrailerSource>.unmodifiable(mappedTrailers);
  }

  static String? _extractYouTubeVideoKey(String rawUrl) {
    final Uri? parsedUri = Uri.tryParse(rawUrl.trim());
    if (parsedUri == null) {
      return null;
    }

    final String host = parsedUri.host.toLowerCase();
    if (host == 'youtu.be' || host == 'www.youtu.be') {
      return parsedUri.pathSegments.isNotEmpty &&
              parsedUri.pathSegments.first.trim().isNotEmpty
          ? parsedUri.pathSegments.first.trim()
          : null;
    }

    if (host == 'youtube.com' ||
        host == 'www.youtube.com' ||
        host == 'm.youtube.com' ||
        host == 'youtube-nocookie.com' ||
        host == 'www.youtube-nocookie.com') {
      final String? queryVideoId = parsedUri.queryParameters['v']?.trim();
      if (queryVideoId != null && queryVideoId.isNotEmpty) {
        return queryVideoId;
      }

      final List<String> segments = parsedUri.pathSegments;
      if (segments.length >= 2 &&
          (segments.first == 'embed' ||
              segments.first == 'shorts' ||
              segments.first == 'v') &&
          segments[1].trim().isNotEmpty) {
        return segments[1].trim();
      }
    }

    return null;
  }
}
