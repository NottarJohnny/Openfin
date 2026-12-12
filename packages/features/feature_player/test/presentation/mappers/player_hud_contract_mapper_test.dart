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
      required FeaturePlayerLocalizations l10n,
      void Function()? onPrev,
      void Function()? onNext,
    }) {
      return PlayerHudContractMapper.map(
        state: state,
        l10n: l10n,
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
  });
}
