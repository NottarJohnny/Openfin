import 'package:openfin_core/openfin_core.dart';

/// Concrete [TrailerStreamResolverService] resolving server-hosted Jellyfin
/// Local Trailers (validated HTTPS Direct Play pass-through) and remote YouTube
/// trailers into official YouTube IFrame embed URLs.
///
/// ### Why Official YouTube Embed URLs Instead of Direct Stream Scraping
/// Unauthenticated third-party YouTube stream extractors (`youtube_explode_dart`)
/// are routinely blocked by YouTube's PO-Token / `403` / `429` anti-bot checks.
/// Resolving remote trailers directly to validated
/// `https://www.youtube.com/embed/<videoKey>` URLs paired with
/// `YoutubeIframePlayerEngine` (`webview_flutter`) provides instant (`< 1 ms`),
/// ToS-compliant playback while keeping Jellyfin `LocalTrailers` on native
/// `media_kit` (`libmpv`).
final class DirectTrailerStreamResolverService
    implements TrailerStreamResolverService {
  /// Creates a [DirectTrailerStreamResolverService].
  const DirectTrailerStreamResolverService();

  /// Strict allowlist for canonical YouTube video IDs preventing HTML/JS
  /// injection inside the embedded IFrame player document.
  static final RegExp _youtubeVideoKeyPattern = RegExp(
    r'^[a-zA-Z0-9_-]{6,20}$',
  );

  /// Canonical HTTPS YouTube embed URL prefix.
  static const String youtubeEmbedUrlPrefix = 'https://www.youtube.com/embed/';

  /// Canonical HTTPS YouTube watch URL prefix used for external launch
  /// fallbacks (`url_launcher`).
  static const String youtubeWatchUrlPrefix =
      'https://www.youtube.com/watch?v=';

  @override
  Future<ObjectResult<ResolvedTrailerStream>> resolveTrailerStream(
    ResolveTrailerStreamRequest request,
  ) async {
    final MediaTrailerSource trailer = request.trailer;

    if (trailer.isJellyfinLocal) {
      final String? directUrl = trailer.directStreamUrl?.trim();
      final Uri? parsedUri = directUrl != null ? Uri.tryParse(directUrl) : null;
      final bool isAllowedWireStreamUrl =
          directUrl != null &&
          directUrl.isNotEmpty &&
          parsedUri != null &&
          (parsedUri.scheme.toLowerCase() == 'https' ||
              OpenfinServerUrlValidator.isVerifiedLoopbackBridgeUrl(directUrl));
      if (!isAllowedWireStreamUrl) {
        return ObjectResult<ResolvedTrailerStream>.failure(
          actionType: request.actionType,
          status: ResultStatus.validationError,
          error: const OpenfinError(
            code: OpenfinErrorCodes.trailerStreamResolutionFailed,
            localizationKey:
                OpenfinErrorLocalizationKeys.trailerStreamResolutionFailed,
            technicalMessage:
                'Jellyfin local trailer is missing a valid HTTPS or verified '
                'loopback capability-bridge stream URL.',
          ),
        );
      }

      return ObjectResult<ResolvedTrailerStream>.success(
        actionType: request.actionType,
        data: ResolvedTrailerStream(
          videoStreamUrl: directUrl,
          httpHeaders: trailer.httpHeaders,
          origin: MediaTrailerOrigin.jellyfinLocal,
        ),
      );
    }

    final String? videoKey = trailer.youtubeVideoKey?.trim();
    if (videoKey == null || !_youtubeVideoKeyPattern.hasMatch(videoKey)) {
      return ObjectResult<ResolvedTrailerStream>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.trailerStreamResolutionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.trailerStreamResolutionFailed,
          technicalMessage: 'YouTube trailer is missing a valid video key.',
        ),
      );
    }

    final String? normalizedExternalUrl = trailer.externalLaunchUrl?.trim();
    final String fallbackWatchUrl =
        normalizedExternalUrl != null && normalizedExternalUrl.isNotEmpty
        ? normalizedExternalUrl
        : '$youtubeWatchUrlPrefix$videoKey';

    return ObjectResult<ResolvedTrailerStream>.success(
      actionType: request.actionType,
      data: ResolvedTrailerStream(
        videoStreamUrl: '$youtubeEmbedUrlPrefix$videoKey',
        externalLaunchUrl: fallbackWatchUrl,
        origin: MediaTrailerOrigin.youtube,
      ),
    );
  }
}
