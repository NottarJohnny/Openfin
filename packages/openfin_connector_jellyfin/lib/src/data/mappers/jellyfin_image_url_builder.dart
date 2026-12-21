import '../client/jellyfin_api_paths.dart';

/// Builds reverse-proxy-safe, optimized HTTPS Jellyfin primary poster image
/// URLs (`Items/{itemId}/Images/Primary?maxWidth=...&quality=...&tag=...`).
abstract final class JellyfinImageUrlBuilder {
  /// Default maximum poster pixel width (`400px`) balancing crisp retina
  /// rendering with low bandwidth/decode overhead in scrolling grids.
  static const int defaultPosterMaxWidth = 400;

  /// Default JPEG/WebP compression quality (`90`) requested from Jellyfin.
  static const int defaultPosterQuality = 90;

  /// Default maximum backdrop pixel width (`1280px`) for ambient backdrops.
  static const int defaultBackdropMaxWidth = 1280;

  /// Default JPEG/WebP compression quality (`85`) requested for backdrops.
  static const int defaultBackdropQuality = 85;

  /// Default maximum episode still pixel width (`640px`) for `16:9` cards.
  static const int defaultEpisodeStillMaxWidth = 640;

  /// Default maximum person portrait pixel width (`300px`) for `2:3` cast
  /// cards.
  static const int defaultPersonPortraitMaxWidth = 300;

  /// Default JPEG/WebP compression quality (`85`) requested for person
  /// portraits.
  static const int defaultPersonPortraitQuality = 85;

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

  /// Builds an optimized HTTPS primary backdrop URL for [itemId] when
  /// [backdropImageTag] is present and non-empty.
  ///
  /// Returns `null` when [backdropImageTag] is absent so detail surfaces skip
  /// guaranteed-404 backdrop fetches.
  static String? buildBackdropUrl({
    required String canonicalServerUrl,
    required String itemId,
    required String? backdropImageTag,
    int maxWidth = defaultBackdropMaxWidth,
    int quality = defaultBackdropQuality,
  }) {
    final String? trimmedTag = backdropImageTag?.trim();
    if (trimmedTag == null || trimmedTag.isEmpty) {
      return null;
    }

    final String baseUrlWithSlash = canonicalServerUrl.endsWith('/')
        ? canonicalServerUrl
        : '$canonicalServerUrl/';
    final Uri baseUri = Uri.parse(baseUrlWithSlash);
    final Uri resolvedUri = baseUri.resolve(
      JellyfinApiPaths.itemBackdropImage(itemId),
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

  /// Builds a reverse-proxy-safe optimized HTTPS person portrait URL for
  /// [personId] when both [personId] and [primaryImageTag] are non-empty.
  ///
  /// Returns `null` whenever either [personId] or [primaryImageTag] is missing
  /// or blank so cast cards render their glass initials/silhouette placeholder
  /// without issuing guaranteed-404 requests.
  static String? buildPersonPortraitUrl({
    required String canonicalServerUrl,
    required String? personId,
    required String? primaryImageTag,
    int maxWidth = defaultPersonPortraitMaxWidth,
    int quality = defaultPersonPortraitQuality,
  }) {
    final String? trimmedPersonId = personId?.trim();
    final String? trimmedTag = primaryImageTag?.trim();
    // WHY: Jellyfin serves person headshots from `Items/{personId}/Images/Primary`
    // and responds with HTTP 404 when either `Id` or `PrimaryImageTag` is
    // absent. Delegating to `buildPrimaryPosterUrl` preserves reverse-proxy
    // subpaths via trailing-slash `Uri.resolve`.
    if (trimmedPersonId == null ||
        trimmedPersonId.isEmpty ||
        trimmedTag == null ||
        trimmedTag.isEmpty) {
      return null;
    }

    return buildPrimaryPosterUrl(
      canonicalServerUrl: canonicalServerUrl,
      itemId: trimmedPersonId,
      primaryImageTag: trimmedTag,
      maxWidth: maxWidth,
      quality: quality,
    );
  }
}
