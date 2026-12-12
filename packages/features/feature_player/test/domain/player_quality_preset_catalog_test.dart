import 'package:feature_player/feature_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('PlayerQualityPresetCatalogTest', () {
    JellyfinPlaybackSource buildSource({
      int? videoWidth,
      int? videoHeight,
      int? bitrate,
    }) {
      return JellyfinPlaybackSource(
        mediaSourceId: 'src-1',
        name: 'Test Source',
        resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
        resolvedStreamUrl: 'https://media.example.com/Videos/1/stream',
        directPlayUrl: 'https://media.example.com/Videos/1/stream',
        supportsDirectPlay: true,
        supportsDirectStream: true,
        supportsTranscoding: true,
        videoWidth: videoWidth,
        videoHeight: videoHeight,
        bitrate: bitrate,
      );
    }

    // Context: A 4K (3840x2160) high-bitrate (125 Mbps) source is evaluated against the preset catalog.
    // Expected result: filterForSource returns all 14 presets across 4K, 1080p, 720p, 480p, and 360p tiers.
    test('filterForSource_4kHighBitrateSource_returnsFullApplicableLadder', () {
      final JellyfinPlaybackSource source = buildSource(
        videoWidth: 3840,
        videoHeight: 2160,
        bitrate: 125000000,
      );

      final List<PlayerQualityPreset> presets =
          PlayerQualityPresetCatalog.filterForSource(source);

      expect(presets, hasLength(PlayerQualityPresetCatalog.allPresets.length));
      expect(presets.first.id, '2160p_120m');
      expect(presets.last.id, '360p_720k');
    });

    // Context: A 1080p source with an 8 Mbps bitrate is evaluated against the preset catalog.
    // Expected result: filterForSource hides all 4K presets and all 1080p presets above 8 Mbps, retaining 1080p 8 Mbps and lower tiers.
    test('filterForSource_1080p8MbpsSource_hides4kAndHigher1080pPresets', () {
      final JellyfinPlaybackSource source = buildSource(
        videoWidth: 1920,
        videoHeight: 1080,
        bitrate: 8000000,
      );

      final List<PlayerQualityPreset> presets =
          PlayerQualityPresetCatalog.filterForSource(source);

      expect(
        presets.any((PlayerQualityPreset p) => p.maxHeight > 1080),
        isFalse,
      );
      expect(
        presets.any((PlayerQualityPreset p) => p.bitrateBps > 8000000),
        isFalse,
      );
      expect(presets.first.id, '1080p_8m');
      expect(presets.last.id, '360p_720k');
      expect(presets, hasLength(7));
    });

    // Context: An ultrawide 2.39:1 cinema 1080p encode has dimensions 1920x800 and 16 Mbps bitrate.
    // Expected result: filterForSource recognizes the 1080p tier via width >= 1900 and retains 1080p presets <= 16 Mbps.
    test('filterForSource_ultrawide1080pSource_retains1080pTierPresets', () {
      final JellyfinPlaybackSource source = buildSource(
        videoWidth: 1920,
        videoHeight: 800,
        bitrate: 16000000,
      );

      final List<PlayerQualityPreset> presets =
          PlayerQualityPresetCatalog.filterForSource(source);

      expect(
        presets.map((PlayerQualityPreset p) => p.id),
        containsAll(<String>['1080p_15m', '1080p_10m', '1080p_8m']),
      );
      expect(
        presets.any((PlayerQualityPreset p) => p.id == '1080p_20m'),
        isFalse,
      );
      expect(
        presets.any((PlayerQualityPreset p) => p.maxHeight > 1080),
        isFalse,
      );
    });

    // Context: Source is null or has neither video dimensions nor bitrate metadata.
    // Expected result: filterForSource returns the full 14-preset ladder so the user is never locked out of manual quality controls.
    test('filterForSource_missingMetadata_returnsFullLadder', () {
      expect(
        PlayerQualityPresetCatalog.filterForSource(null),
        hasLength(PlayerQualityPresetCatalog.allPresets.length),
      );

      final JellyfinPlaybackSource unknownMetadataSource = buildSource();
      expect(
        PlayerQualityPresetCatalog.filterForSource(unknownMetadataSource),
        hasLength(PlayerQualityPresetCatalog.allPresets.length),
      );
    });

    // Context: A 4K 40 Mbps preset is validated against a lower-tier 720p 4 Mbps version.
    // Expected result: isPresetValidForSource returns false for the 4K preset and true for a 720p 4 Mbps preset.
    test('isPresetValidForSource_capExceedsLowerVersion_returnsFalse', () {
      final JellyfinPlaybackSource lowerVersion = buildSource(
        videoWidth: 1280,
        videoHeight: 720,
        bitrate: 4000000,
      );
      final PlayerQualityPreset preset4k40m = PlayerQualityPresetCatalog
          .allPresets
          .firstWhere((PlayerQualityPreset p) => p.id == '2160p_40m');
      final PlayerQualityPreset preset720p4m = PlayerQualityPresetCatalog
          .allPresets
          .firstWhere((PlayerQualityPreset p) => p.id == '720p_4m');

      expect(
        PlayerQualityPresetCatalog.isPresetValidForSource(
          preset4k40m,
          lowerVersion,
        ),
        isFalse,
      );
      expect(
        PlayerQualityPresetCatalog.isPresetValidForSource(
          preset720p4m,
          lowerVersion,
        ),
        isTrue,
      );
    });
  });
}
