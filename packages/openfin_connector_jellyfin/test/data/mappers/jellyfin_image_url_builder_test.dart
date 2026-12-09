import 'package:openfin_connector_jellyfin/src/data/mappers/jellyfin_image_url_builder.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinImageUrlBuilderTest', () {
    // Context: Canonical Jellyfin server URL includes a custom port and reverse-proxy subpath alongside a valid primaryImageTag.
    // Expected result: Preserves the HTTPS origin, port, and subpath, and appends optimized maxWidth, quality, and tag query parameters.
    test(
      'buildPrimaryPosterUrl_withReverseProxySubpathAndTag_buildsOptimizedHttpsUrl',
      () {
        final String? url = JellyfinImageUrlBuilder.buildPrimaryPosterUrl(
          canonicalServerUrl: 'https://media.example.com:8920/jellyfin',
          itemId: 'movie-item-123',
          primaryImageTag: 'tag-abc-999',
        );

        expect(
          url,
          'https://media.example.com:8920/jellyfin/Items/movie-item-123/Images/Primary'
          '?maxWidth=400&quality=90&tag=tag-abc-999',
        );
      },
    );

    // Context: Movie item has no primaryImageTag (null or blank whitespace).
    // Expected result: Returns null so poster cards render their fallback icon without issuing guaranteed-404 image requests.
    test('buildPrimaryPosterUrl_missingTag_returnsNull', () {
      final String? nullTagUrl = JellyfinImageUrlBuilder.buildPrimaryPosterUrl(
        canonicalServerUrl: 'https://jellyfin.example.com',
        itemId: 'movie-item-456',
        primaryImageTag: null,
      );
      final String? blankTagUrl = JellyfinImageUrlBuilder.buildPrimaryPosterUrl(
        canonicalServerUrl: 'https://jellyfin.example.com',
        itemId: 'movie-item-456',
        primaryImageTag: '   ',
      );

      expect(nullTagUrl, isNull);
      expect(blankTagUrl, isNull);
    });
  });
}
