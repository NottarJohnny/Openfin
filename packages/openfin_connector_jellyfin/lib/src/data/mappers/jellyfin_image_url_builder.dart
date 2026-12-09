import '../client/jellyfin_api_paths.dart';

/// Builds reverse-proxy-safe, optimized HTTPS Jellyfin primary poster image
/// URLs (`Items/{itemId}/Images/Primary?maxWidth=...&quality=...&tag=...`).
abstract final class JellyfinImageUrlBuilder {
  /// Default maximum poster pixel width (`400px`) balancing crisp retina
  /// rendering with low bandwidth/decode overhead in scrolling grids.
  static const int defaultPosterMaxWidth = 400;

  /// Default JPEG/WebP compression quality (`90`) requested from Jellyfin.
  static const int defaultPosterQuality = 90;

  /// Builds an optimized HTTPS primary poster URL for [itemId] when
  /// [primaryImageTag] is present and non-empty.
  ///
  /// Returns `null` when [primaryImageTag] is absent so UI poster cards render
  /// their clean fallback icon without issuing guaranteed-404 image requests.
  static String? buildPrimaryPosterUrl({
    required String canonicalServerUrl,
    required String itemId,
    required String? primaryImageTag,
    int maxWidth = defaultPosterMaxWidth,
    int quality = defaultPosterQuality,
  }) {
    final String? trimmedTag = primaryImageTag?.trim();
    if (trimmedTag == null || trimmedTag.isEmpty) {
      return null;
    }

    // WHY: Append a trailing `/` to `canonicalServerUrl` before resolving the
    // relative `Items/{id}/Images/Primary` path via RFC 3986 `Uri.resolve` so
    // reverse-proxy subpaths (for example `https://host:8920/jellyfin`) are
    // strictly preserved instead of dropped at the origin root.
    final String baseUrlWithSlash = canonicalServerUrl.endsWith('/')
        ? canonicalServerUrl
        : '$canonicalServerUrl/';
    final Uri baseUri = Uri.parse(baseUrlWithSlash);
    final Uri resolvedUri = baseUri.resolve(
      JellyfinApiPaths.itemPrimaryImage(itemId),
    );

    return resolvedUri
        .replace(
          queryParameters: <String, String>{
            'maxWidth': '$maxWidth',
            'quality': '$quality',
            'tag': trimmedTag,
          },
        )
        .toString();
  }
}
