import 'package:openfin_core/openfin_core.dart';

import '../dtos/seerr_related_video_dto.dart';

/// Maps Seerr `relatedVideos[]` DTOs into filtered, normalized
/// [MediaTrailerSource] domain entities.
///
/// Only YouTube `Trailer` and `Teaser` entries with a valid video key are
/// retained; unrelated clips (Featurettes, Behind the Scenes, Bloopers) and
/// unsupported hosting sites are discarded cleanly.
abstract final class SeerrRelatedVideoMapper {
  /// Canonical HTTPS YouTube watch URL prefix.
  static const String youtubeWatchUrlPrefix =
      'https://www.youtube.com/watch?v=';

  /// Converts [relatedVideos] into an unmodifiable list of YouTube
  /// [MediaTrailerSource] candidates.
  static List<MediaTrailerSource> toDomainList(
    List<SeerrRelatedVideoDto> relatedVideos,
  ) {
    final List<MediaTrailerSource> mappedTrailers = <MediaTrailerSource>[];
    final Set<String> seenVideoKeys = <String>{};

    for (final SeerrRelatedVideoDto videoDto in relatedVideos) {
      final MediaTrailerKind? kind = _parseTrailerKind(videoDto.type);
      if (kind == null) {
        continue;
      }

      if (!_isYouTubeEntry(videoDto)) {
        continue;
      }

      final String? videoKey = extractYouTubeVideoKey(
        rawKey: videoDto.key,
        rawUrl: videoDto.url,
      );
      if (videoKey == null || !seenVideoKeys.add(videoKey)) {
        continue;
      }

      final String watchUrl = '$youtubeWatchUrlPrefix$videoKey';
      mappedTrailers.add(
        MediaTrailerSource(
          id: videoKey,
          origin: MediaTrailerOrigin.youtube,
          kind: kind,
          name: videoDto.name ?? kind.name,
          isOfficial: videoDto.official,
          languageCode: videoDto.languageCode?.toLowerCase(),
          youtubeVideoKey: videoKey,
          externalLaunchUrl: watchUrl,
        ),
      );
    }

    return List<MediaTrailerSource>.unmodifiable(mappedTrailers);
  }

  /// Extracts a canonical YouTube video key from either a direct [rawKey] or a
  /// standard/short YouTube [rawUrl] (`youtube.com/watch?v=...`,
  /// `youtu.be/...`, `youtube.com/embed/...`, `youtube.com/shorts/...`).
  static String? extractYouTubeVideoKey({String? rawKey, String? rawUrl}) {
    final String? trimmedKey = rawKey?.trim();
    if (trimmedKey != null &&
        trimmedKey.isNotEmpty &&
        !trimmedKey.contains('/') &&
        !trimmedKey.contains(' ')) {
      return trimmedKey;
    }

    final String? trimmedUrl = rawUrl?.trim();
    if (trimmedUrl == null || trimmedUrl.isEmpty) {
      return null;
    }

    final Uri? parsedUri = Uri.tryParse(trimmedUrl);
    if (parsedUri == null) {
      return null;
    }

    final String normalizedHost = parsedUri.host.toLowerCase();
    if (normalizedHost == 'youtu.be' || normalizedHost == 'www.youtu.be') {
      return parsedUri.pathSegments.isNotEmpty &&
              parsedUri.pathSegments.first.trim().isNotEmpty
          ? parsedUri.pathSegments.first.trim()
          : null;
    }

    if (normalizedHost == 'youtube.com' ||
        normalizedHost == 'www.youtube.com' ||
        normalizedHost == 'm.youtube.com' ||
        normalizedHost == 'youtube-nocookie.com' ||
        normalizedHost == 'www.youtube-nocookie.com') {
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

  static MediaTrailerKind? _parseTrailerKind(String? rawType) {
    if (rawType == null) {
      return null;
    }
    return switch (rawType.trim().toLowerCase()) {
      'trailer' => MediaTrailerKind.trailer,
      'teaser' => MediaTrailerKind.teaser,
      _ => null,
    };
  }

  static bool _isYouTubeEntry(SeerrRelatedVideoDto videoDto) {
    final String? site = videoDto.site?.trim().toLowerCase();
    if (site != null && site.isNotEmpty) {
      return site == 'youtube';
    }
    // Some Seerr responses omit `site` when `url` already points to YouTube.
    final String? url = videoDto.url?.toLowerCase();
    return url != null &&
        (url.contains('youtube.com') || url.contains('youtu.be'));
  }
}
