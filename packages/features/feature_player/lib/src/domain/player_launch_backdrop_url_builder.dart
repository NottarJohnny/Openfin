import 'package:openfin_core/openfin_core.dart';

/// Pure-Dart resolver that builds an ordered, deduplicated list of
/// reverse-proxy-subpath-safe HTTPS horizontal backdrop candidate URLs for the
/// fullscreen player launch overlay.
///
/// ### Priority Order
/// 1. **Warm-cache candidate**: [MediaPlaybackIntent.backdropUrl] when already
///    resolved as a valid `https://` URL (for example from Media Detail), so
///    Flutter's in-memory image cache renders immediately without a blank gap.
/// 2. **Movies**:
///    - `Items/{movieId}/Images/Backdrop/0`
///    - `Items/{movieId}/Images/Thumb`
/// 3. **TV Episodes**:
///    - `Items/{seriesId}/Images/Backdrop/0` (spoiler-free parent series art)
///    - `Items/{seriesId}/Images/Thumb`
///    - `Items/{episodeId}/Images/Primary` (when a valid episode ID is present)
abstract final class PlayerLaunchBackdropUrlBuilder {
  /// Default maximum horizontal backdrop width (`1280px`) balancing crisp
  /// widescreen presentation on mobile/tablet/TV with fast LAN download speed.
  static const int defaultMaxWidth = 1280;

  /// Default JPEG compression quality passed to Jellyfin's image resizer.
  static const int defaultImageQuality = 85;

  /// Builds an unmodifiable, ordered, deduplicated list of HTTPS horizontal
  /// backdrop candidate URLs for [intent].
  ///
  /// Returns an empty list when neither [intent.backdropUrl] nor [serverUrl]
  /// yields a valid `https://` artwork URL.
  static List<String> buildBackdropCandidateUrls({
    required String? serverUrl,
    required MediaPlaybackIntent intent,
    String? accessToken,
  }) {
    final List<String> candidates = <String>[];

    // WHY: Prioritizing the pre-resolved HTTPS backdrop URL passed from Media
    // Detail allows Flutter's warm ImageCache to paint the horizontal artwork
    // on frame 0 before any fresh network request completes.
    final String? warmCacheUrl = _tryNormalizeWireArtworkUrl(
      intent.backdropUrl,
    );
    if (warmCacheUrl != null) {
      candidates.add(warmCacheUrl);
    }

    if (serverUrl == null) {
      return List<String>.unmodifiable(candidates);
    }

    final String? canonicalBase =
        OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(serverUrl);
    if (canonicalBase == null) {
      return List<String>.unmodifiable(candidates);
    }

    // WHY: Ensuring a trailing slash before `Uri.resolve` guarantees that
    // reverse-proxy subpaths (such as `https://media.example.com:8920/jellyfin`)
    // are preserved rather than replaced by the relative `Items/...` path.
    final String baseWithSlash = canonicalBase.endsWith('/')
        ? canonicalBase
        : '$canonicalBase/';
    final Uri baseUri = Uri.parse(baseWithSlash);
    final String? trimmedToken = accessToken?.trim();

    final String? primaryItemId = _trySanitizeItemId(intent.itemId);
    if (primaryItemId != null) {
      final String encodedPrimaryId = Uri.encodeComponent(primaryItemId);
      // WHY: Both movies and TV episodes prioritize `Backdrop/0` and `Thumb`
      // on `intent.itemId` (movieId for movies, parent seriesId for episodes).
      // Using the parent series horizontal art for TV episodes keeps the
      // launch screen spoiler-free and reuses Media Detail's warm image cache.
      _appendIfUnique(
        candidates,
        _buildImageUrl(
          baseUri: baseUri,
          relativeImagePath: 'Items/$encodedPrimaryId/Images/Backdrop/0',
          accessToken: trimmedToken,
        ),
      );
      _appendIfUnique(
        candidates,
        _buildImageUrl(
          baseUri: baseUri,
          relativeImagePath: 'Items/$encodedPrimaryId/Images/Thumb',
          accessToken: trimmedToken,
        ),
      );
    }

    if (intent.isSeries) {
      final String? episodeId = _trySanitizeItemId(intent.episodeId);
      if (episodeId != null) {
        final String encodedEpisodeId = Uri.encodeComponent(episodeId);
        _appendIfUnique(
          candidates,
          _buildImageUrl(
            baseUri: baseUri,
            relativeImagePath: 'Items/$encodedEpisodeId/Images/Primary',
            accessToken: trimmedToken,
          ),
        );
      }
    }

    return List<String>.unmodifiable(candidates);
  }

  static String _buildImageUrl({
    required Uri baseUri,
    required String relativeImagePath,
    required String? accessToken,
  }) {
    final Uri resolvedUri = baseUri.resolve(relativeImagePath);
    return resolvedUri
        .replace(
          queryParameters: <String, String>{
            'maxWidth': '$defaultMaxWidth',
            'quality': '$defaultImageQuality',
            if (accessToken != null && accessToken.isNotEmpty)
              'api_key': accessToken,
          },
        )
        .toString();
  }

  static String? _tryNormalizeWireArtworkUrl(String? rawUrl) {
    if (rawUrl == null) {
      return null;
    }
    final String trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (OpenfinServerUrlValidator.isVerifiedLoopbackBridgeUrl(trimmed)) {
      return trimmed;
    }
    final Uri? parsed = Uri.tryParse(trimmed);
    if (parsed == null ||
        parsed.scheme.toLowerCase() != 'https' ||
        parsed.host.isEmpty) {
      return null;
    }
    return trimmed;
  }

  static String? _trySanitizeItemId(String? rawItemId) {
    if (rawItemId == null) {
      return null;
    }
    final String trimmed = rawItemId.trim();
    if (trimmed.isEmpty || trimmed.contains('/') || trimmed.contains('\\')) {
      return null;
    }
    return trimmed;
  }

  static void _appendIfUnique(List<String> candidates, String candidateUrl) {
    if (!candidates.contains(candidateUrl)) {
      candidates.add(candidateUrl);
    }
  }
}
