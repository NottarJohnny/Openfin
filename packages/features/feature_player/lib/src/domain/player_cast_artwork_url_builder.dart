import 'package:openfin_core/openfin_core.dart';

/// Builds reverse-proxy-subpath-safe HTTPS Jellyfin backdrop/poster artwork
/// URLs for the player Cast ambient canvas and Chromecast/AirPlay receiver
/// metadata overlays.
abstract final class PlayerCastArtworkUrlBuilder {
  /// Default maximum backdrop width (`1280px`) balancing crisp receiver
  /// presentation with fast LAN download speed.
  static const int defaultMaxWidth = 1280;

  /// Default JPEG quality passed to Jellyfin's image resizer.
  static const int defaultImageQuality = 88;

  /// Builds an authenticated Jellyfin image URL for [intent] from either a
  /// canonical Web `https://` URL or a verified WireGuard loopback capability
  /// bridge URL (`http://127.0.0.1:<port>/t/<64-hex-token>/jellyfin[...]`),
  /// returning `null` when [serverUrl] fails wire validation.
  ///
  /// Uses `Backdrop/0` for movies and `Primary` for TV series/episodes while
  /// strictly preserving reverse-proxy subpaths (for example
  /// `https://media.example.com:8920/jellyfin`).
  static String? buildArtworkUrl({
    required String? serverUrl,
    required MediaPlaybackIntent intent,
    String? accessToken,
  }) {
    if (serverUrl == null) {
      return null;
    }
    final String? canonicalBase =
        OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(serverUrl);
    if (canonicalBase == null) {
      return null;
    }

    final String targetItemId = intent.itemId.trim();
    if (targetItemId.isEmpty ||
        targetItemId.contains('/') ||
        targetItemId.contains('\\')) {
      return null;
    }

    final String baseWithSlash = canonicalBase.endsWith('/')
        ? canonicalBase
        : '$canonicalBase/';
    final Uri baseUri = Uri.parse(baseWithSlash);
    final String? trimmedEpisodeId = intent.episodeId?.trim();
    final bool hasValidEpisodeId =
        intent.isSeries &&
        trimmedEpisodeId != null &&
        trimmedEpisodeId.isNotEmpty &&
        !trimmedEpisodeId.contains('/') &&
        !trimmedEpisodeId.contains('\\');
    final String relativeImagePath = hasValidEpisodeId
        ? 'Items/$trimmedEpisodeId/Images/Primary'
        : 'Items/$targetItemId/Images/Backdrop/0';
    final Uri resolvedUri = baseUri.resolve(relativeImagePath);
    final String? trimmedToken = accessToken?.trim();

    return resolvedUri
        .replace(
          queryParameters: <String, String>{
            'maxWidth': '$defaultMaxWidth',
            'quality': '$defaultImageQuality',
            if (trimmedToken != null && trimmedToken.isNotEmpty)
              'api_key': trimmedToken,
          },
        )
        .toString();
  }
}
