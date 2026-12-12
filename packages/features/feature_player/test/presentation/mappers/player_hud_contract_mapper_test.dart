import 'package:feature_player/feature_player.dart';
import 'package:feature_player/src/l10n/generated/feature_player_localizations_en.dart';
import 'package:feature_player/src/l10n/generated/feature_player_localizations_fr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('PlayerHudContractMapperTest', () {
    final FeaturePlayerLocalizations en = FeaturePlayerLocalizationsEn();
    final FeaturePlayerLocalizations fr = FeaturePlayerLocalizationsFr();

    PlayerHudContract mapState(
      PlayerSessionViewState state, {
      FeaturePlayerLocalizations? l10n,
      void Function()? onPrev,
      void Function()? onNext,
      void Function(PlayerQualityPreset?)? onSelectQualityPreset,
      void Function(String)? onSelectMediaSource,
    }) {
      return PlayerHudContractMapper.map(
        state: state,
        l10n: l10n ?? en,
        onBack: () {},
        onTogglePlayPause: () {},
        onRewind10: () {},
        onForward10: () {},
        onToggleLock: () {},
        onTapLockedScreen: () {},
        onScrubStart: () {},
        onScrubUpdate: (_) {},
        onScrubEnd: (_) {},
        onSelectPopover: (_) {},
        onDismissPopover: () {},
        onSelectAudioTrack: (_) {},
        onSelectSubtitleTrack: (_) {},
        onSelectVideoFitMode: (_) {},
        onSelectPlaybackSpeed: (_) {},
        onSkipSegment: () {},
        onPlayNextEpisodeNow: onNext ?? () {},
        onPlayPreviousEpisodeNow: onPrev ?? () {},
        onCancelUpNext: () {},
        onSelectQualityPreset: onSelectQualityPreset,
        onSelectMediaSource: onSelectMediaSource,
      );
    }

    // Context: Active playback intent is a movie (isSeries == false).
    // Expected result: Sets showEpisodeNavigation to false and both onPreviousEpisode / onNextEpisode to null.
    test('map_movieIntent_omitsEpisodeNavigationAndCallbacks', () {
      final PlayerSessionViewState state = PlayerSessionViewState(
        activeIntent: const MediaPlaybackIntent(
          itemId: 'movie-1',
          title: 'Dune',
          isSeries: false,
        ),
      );

      final PlayerHudContract contract = mapState(state, l10n: en);

      expect(contract.showEpisodeNavigation, isFalse);
      expect(contract.onPreviousEpisode, isNull);
      expect(contract.onNextEpisode, isNull);
    });

    // Context: Active playback intent is a TV series episode at first-episode boundary (S01E01) and at middle episode in EN & FR.
    // Expected result: Enables only available directions, disables missing boundary direction, and populates localized EN/FR tooltips.
    test(
      'map_seriesEpisodeBoundaries_wiresAvailableCallbacksAndLocalizedTooltips',
      () {
        const JellyfinNextEpisodeTarget prevTarget = JellyfinNextEpisodeTarget(
          episodeId: 'ep-101',
          seriesId: 'series-1',
          title: 'Ep 1',
          seasonNumber: 1,
          episodeNumber: 1,
        );
        const JellyfinNextEpisodeTarget nextTarget = JellyfinNextEpisodeTarget(
          episodeId: 'ep-103',
          seriesId: 'series-1',
          title: 'Ep 3',
          seasonNumber: 1,
          episodeNumber: 3,
        );

        // First episode boundary: previousEpisode == null, nextEpisode != null.
        final PlayerSessionViewState firstEpisodeState = PlayerSessionViewState(
          activeIntent: const MediaPlaybackIntent(
            itemId: 'series-1',
            episodeId: 'ep-101',
            title: 'Ep 1',
            isSeries: true,
            seasonNumber: 1,
            episodeNumber: 1,
          ),
          nextEpisode: nextTarget,
        );
        final PlayerHudContract firstContract = mapState(
          firstEpisodeState,
          l10n: en,
        );

        expect(firstContract.showEpisodeNavigation, isTrue);
        expect(firstContract.onPreviousEpisode, isNull);
        expect(firstContract.onNextEpisode, isNotNull);
        expect(
          firstContract.previousEpisodeTooltip,
          en.playerTooltipPreviousEpisode,
        );
        expect(firstContract.nextEpisodeTooltip, en.playerTooltipNextEpisode);

        // Middle episode in French: both callbacks enabled with FR tooltips.
        bool prevInvoked = false;
        bool nextInvoked = false;
        final PlayerSessionViewState middleEpisodeState =
            PlayerSessionViewState(
              activeIntent: const MediaPlaybackIntent(
                itemId: 'series-1',
                episodeId: 'ep-102',
                title: 'Ep 2',
                isSeries: true,
                seasonNumber: 1,
                episodeNumber: 2,
              ),
              previousEpisode: prevTarget,
              nextEpisode: nextTarget,
            );
        final PlayerHudContract middleFrContract = mapState(
          middleEpisodeState,
          l10n: fr,
          onPrev: () => prevInvoked = true,
          onNext: () => nextInvoked = true,
        );

        expect(middleFrContract.showEpisodeNavigation, isTrue);
        expect(middleFrContract.onPreviousEpisode, isNotNull);
        expect(middleFrContract.onNextEpisode, isNotNull);
        expect(
          middleFrContract.previousEpisodeTooltip,
          fr.playerTooltipPreviousEpisode,
        );
        expect(
          middleFrContract.nextEpisodeTooltip,
          fr.playerTooltipNextEpisode,
        );

        middleFrContract.onPreviousEpisode!();
        middleFrContract.onNextEpisode!();
        expect(prevInvoked, isTrue);
        expect(nextInvoked, isTrue);
      },
    );

    // Context: Quality popover is open for an item with only a single MediaSource.
    // Expected result: Popover options include Quality section (Auto + filtered presets) and omit any Version section or version_* options.
    test('map_singleVersionItem_omitsVersionSectionInQualityPopover', () {
      final JellyfinPlaybackSource singleSource = JellyfinPlaybackSource(
        mediaSourceId: 'src-1080p',
        name: '1080p Web-DL',
        resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
        resolvedStreamUrl: 'https://media.example.com/Videos/1/stream',
        directPlayUrl: 'https://media.example.com/Videos/1/stream',
        supportsDirectPlay: true,
        supportsDirectStream: true,
        supportsTranscoding: true,
        videoWidth: 1920,
        videoHeight: 1080,
        bitrate: 10000000,
      );
      final PlayerSessionViewState state = PlayerSessionViewState(
        activeIntent: const MediaPlaybackIntent(
          itemId: 'movie-1',
          title: 'Dune',
          isSeries: false,
        ),
        activePopover: PlayerHudPopoverType.quality,
        playbackInfo: JellyfinPlaybackInfo(
          playSessionId: 'session-1',
          sources: <JellyfinPlaybackSource>[singleSource],
        ),
        activeSource: singleSource,
      );

      final PlayerHudContract contract = mapState(state);

      expect(contract.activePopover, PlayerHudPopoverType.quality);
      expect(contract.activePopoverOptions, isNotEmpty);
      expect(contract.activePopoverOptions.first.id, 'quality_auto');
      expect(
        contract.activePopoverOptions.first.sectionHeader,
        en.playerQualitySectionTitle,
      );
      expect(contract.activePopoverOptions.first.isSelected, isTrue);
      expect(
        contract.activePopoverOptions.first.subtitle,
        en.playerQualityModeDirectPlay,
      );
      expect(
        contract.activePopoverOptions.any(
          (PlayerHudPopoverOptionData o) => o.id.startsWith('version_'),
        ),
        isFalse,
      );
      expect(
        contract.activePopoverOptions.any(
          (PlayerHudPopoverOptionData o) =>
              o.sectionHeader == en.playerVersionSectionTitle,
        ),
        isFalse,
      );
    });

    // Context: Quality popover is open for a multi-version item with an active manual quality preset (1080p · 10 Mbps) and the second version selected.
    // Expected result: Popover renders both Quality and Version sections, marks the active quality preset and active version as selected, and wires selection callbacks.
    test(
      'map_multiVersionItem_rendersQualityAndVersionSectionsWithCheckmarks',
      () {
        final JellyfinPlaybackSource source4k = JellyfinPlaybackSource(
          mediaSourceId: 'src-4k',
          name: '4K Remux',
          resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
          resolvedStreamUrl: 'https://media.example.com/Videos/1/stream-4k',
          directPlayUrl: 'https://media.example.com/Videos/1/stream-4k',
          supportsDirectPlay: true,
          supportsDirectStream: true,
          supportsTranscoding: true,
          videoWidth: 3840,
          videoHeight: 2160,
          resolutionLabel: '4K',
          dynamicRangeLabel: 'HDR10',
          videoCodecLabel: 'HEVC',
          container: 'mkv',
          bitrate: 60000000,
        );
        final JellyfinPlaybackSource source1080p = JellyfinPlaybackSource(
          mediaSourceId: 'src-1080p',
          name: '1080p Encode',
          resolvedPlayMethod: JellyfinPlaybackMethod.transcode,
          resolvedStreamUrl: 'https://media.example.com/videos/1/master.m3u8',
          directPlayUrl: 'https://media.example.com/Videos/1/stream-1080p',
          transcodingUrl: 'https://media.example.com/videos/1/master.m3u8',
          supportsDirectPlay: true,
          supportsDirectStream: true,
          supportsTranscoding: true,
          videoWidth: 1920,
          videoHeight: 1080,
          resolutionLabel: '1080p',
          videoCodecLabel: 'H.264',
          container: 'mp4',
          bitrate: 12000000,
        );
        final PlayerQualityPreset preset1080p10m = PlayerQualityPresetCatalog
            .allPresets
            .firstWhere((PlayerQualityPreset p) => p.id == '1080p_10m');

        final PlayerSessionViewState state = PlayerSessionViewState(
          activeIntent: const MediaPlaybackIntent(
            itemId: 'movie-multi',
            title: 'Blade Runner 2049',
            isSeries: false,
          ),
          activePopover: PlayerHudPopoverType.quality,
          playbackInfo: JellyfinPlaybackInfo(
            playSessionId: 'session-multi',
            sources: <JellyfinPlaybackSource>[source4k, source1080p],
          ),
          activeSource: source1080p,
          selectedQualityPreset: preset1080p10m,
        );

        PlayerQualityPreset? pickedPreset;
        String? pickedSourceId;
        final PlayerHudContract contract = mapState(
          state,
          onSelectQualityPreset: (PlayerQualityPreset? preset) {
            pickedPreset = preset;
          },
          onSelectMediaSource: (String sourceId) {
            pickedSourceId = sourceId;
          },
        );

        final List<PlayerHudPopoverOptionData> options =
            contract.activePopoverOptions;

        final PlayerHudPopoverOptionData autoOption = options.firstWhere(
          (PlayerHudPopoverOptionData o) => o.id == 'quality_auto',
        );
        final PlayerHudPopoverOptionData selectedQualityOption = options
            .firstWhere(
              (PlayerHudPopoverOptionData o) => o.id == 'quality_1080p_10m',
            );
        final PlayerHudPopoverOptionData version4kOption = options.firstWhere(
          (PlayerHudPopoverOptionData o) => o.id == 'version_src-4k',
        );
        final PlayerHudPopoverOptionData version1080pOption = options
            .firstWhere(
              (PlayerHudPopoverOptionData o) => o.id == 'version_src-1080p',
            );

        expect(autoOption.isSelected, isFalse);
        expect(selectedQualityOption.isSelected, isTrue);
        expect(
          selectedQualityOption.subtitle,
          en.playerQualityModeHlsTranscode,
        );

        expect(version4kOption.sectionHeader, en.playerVersionSectionTitle);
        expect(version4kOption.label, '4K Remux');
        expect(version4kOption.subtitle, contains('4K · HDR10 · HEVC · MKV'));
        expect(version4kOption.isSelected, isFalse);

        expect(version1080pOption.sectionHeader, isNull);
        expect(version1080pOption.label, '1080p Encode');
        expect(version1080pOption.isSelected, isTrue);

        selectedQualityOption.onSelected?.call();
        expect(pickedPreset, preset1080p10m);

        version4kOption.onSelected?.call();
        expect(pickedSourceId, 'src-4k');
      },
    );
  });
}
