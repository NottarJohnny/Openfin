import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinMediaSourceLabelFormatterTest', () {
    // Context: A JellyfinMediaSourceOption has full resolution, HDR, codec, container, bitrate, and file size metadata.
    // Expected result: formatOption returns the trimmed name as title and a complete dot-separated metadata subtitle.
    test('format_fullMetadata_returnsNameAndCompleteSubtitle', () {
      const JellyfinMediaSourceOption option = JellyfinMediaSourceOption(
        id: 'src-4k-remux',
        name: '  4K UHD Remux  ',
        resolutionLabel: '4K',
        dynamicRangeLabel: 'Dolby Vision',
        videoCodecLabel: 'HEVC',
        container: 'mkv',
        bitrate: 64500000,
        sizeBytes: 58411555225, // ~54.4 GB
      );

      final JellyfinMediaSourceFormattedLabel formatted =
          JellyfinMediaSourceLabelFormatter.formatOption(
            option,
            fallbackTitle: 'Version 1',
          );

      expect(formatted.title, '4K UHD Remux');
      expect(
        formatted.subtitle,
        '4K · Dolby Vision · HEVC · MKV · 64.5 Mbps · 54.4 GB',
      );
    });

    // Context: A JellyfinMediaSourceOption has partial or zero/empty metadata fields.
    // Expected result: formatOption omits missing or non-positive fields gracefully without "null" or stray separators.
    test('format_missingMetadata_omitsMissingFieldsGracefully', () {
      const JellyfinMediaSourceOption partialOption = JellyfinMediaSourceOption(
        id: 'src-1080p',
        name: '1080p Web-DL',
        resolutionLabel: '1080p',
        container: '   ',
        bitrate: 0,
        sizeBytes: 2147483648, // 2 GB exact
      );

      final JellyfinMediaSourceFormattedLabel partialFormatted =
          JellyfinMediaSourceLabelFormatter.formatOption(
            partialOption,
            fallbackTitle: 'Version 1',
          );

      expect(partialFormatted.title, '1080p Web-DL');
      expect(partialFormatted.subtitle, '1080p · 2 GB');
      expect(partialFormatted.subtitle, isNot(contains('null')));

      const JellyfinMediaSourceOption minimalOption = JellyfinMediaSourceOption(
        id: 'src-minimal',
        name: 'Director Cut',
      );

      final JellyfinMediaSourceFormattedLabel minimalFormatted =
          JellyfinMediaSourceLabelFormatter.formatOption(
            minimalOption,
            fallbackTitle: 'Version 2',
          );

      expect(minimalFormatted.title, 'Director Cut');
      expect(minimalFormatted.subtitle, isNull);
    });

    // Context: A media source has a blank name or a name identical to its opaque source ID (case-insensitive).
    // Expected result: format and formatPlaybackSource substitute the localized fallbackTitle instead of exposing blank text or raw IDs.
    test('format_blankNameOrIdAsName_usesLocalizedFallbackLabel', () {
      final JellyfinMediaSourceFormattedLabel blankNameResult =
          JellyfinMediaSourceLabelFormatter.format(
            id: 'src-opaque-123',
            name: '   ',
            fallbackTitle: 'Version 1',
          );

      expect(blankNameResult.title, 'Version 1');
      expect(blankNameResult.subtitle, isNull);

      final JellyfinPlaybackSource idAsNameSource = JellyfinPlaybackSource(
        mediaSourceId: 'a1b2c3d4e5f6',
        name: 'A1B2C3D4E5F6',
        resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
        resolvedStreamUrl: 'https://media.example.com/Videos/1/stream',
        directPlayUrl: 'https://media.example.com/Videos/1/stream',
        supportsDirectPlay: true,
        supportsDirectStream: true,
        supportsTranscoding: true,
        resolutionLabel: '720p',
        bitrate: 512000,
        sizeBytes: 524288000, // 500 MB
      );

      final JellyfinMediaSourceFormattedLabel idAsNameResult =
          JellyfinMediaSourceLabelFormatter.formatPlaybackSource(
            idAsNameSource,
            fallbackTitle: 'Version 2',
          );

      expect(idAsNameResult.title, 'Version 2');
      expect(idAsNameResult.subtitle, '720p · 512 Kbps · 500 MB');
    });
  });
}
