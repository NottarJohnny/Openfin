import 'package:feature_player/src/domain/player_track_continuity_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('PlayerTrackContinuityResolverTest', () {
    final JellyfinPlaybackSource sampleSource = JellyfinPlaybackSource(
      mediaSourceId: 'src-1',
      name: 'Episode 2',
      resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
      resolvedStreamUrl: 'https://media.example.com/stream',
      directPlayUrl: 'https://media.example.com/stream',
      supportsDirectPlay: true,
      supportsDirectStream: true,
      supportsTranscoding: true,
      defaultAudioStreamIndex: 1,
      defaultSubtitleStreamIndex: 3,
      audioTracks: const <JellyfinMediaStreamTrack>[
        JellyfinMediaStreamTrack(
          index: 1,
          isAudio: true,
          isSubtitle: false,
          displayTitle: 'English 5.1',
          languageCode: 'eng',
          isDefault: true,
        ),
        JellyfinMediaStreamTrack(
          index: 2,
          isAudio: true,
          isSubtitle: false,
          displayTitle: 'French 5.1',
          languageCode: 'fre',
        ),
      ],
      subtitleTracks: const <JellyfinMediaStreamTrack>[
        JellyfinMediaStreamTrack(
          index: 3,
          isAudio: false,
          isSubtitle: true,
          displayTitle: 'English',
          languageCode: 'eng',
          isDefault: true,
        ),
        JellyfinMediaStreamTrack(
          index: 4,
          isAudio: false,
          isSubtitle: true,
          displayTitle: 'French (Forced)',
          languageCode: 'fre',
          isForced: true,
        ),
        JellyfinMediaStreamTrack(
          index: 5,
          isAudio: false,
          isSubtitle: true,
          displayTitle: 'French',
          languageCode: 'fre',
        ),
      ],
    );

    // Context: User previously selected French audio and French subtitles during the session.
    // Expected result: Resolves the French audio track and prefers the non-forced French subtitle track on the next episode.
    test(
      'resolveTracks_matchingLanguageCodes_carriesOverAudioAndNonForcedSubtitle',
      () {
        final int? audioIndex =
            PlayerTrackContinuityResolver.resolveAudioStreamIndex(
              source: sampleSource,
              preferredAudioLanguageCode: 'FRE',
            );
        final int? subtitleIndex =
            PlayerTrackContinuityResolver.resolveSubtitleStreamIndex(
              source: sampleSource,
              preferredSubtitleLanguageCode: 'fre',
            );

        expect(audioIndex, 2);
        expect(subtitleIndex, 5);
      },
    );

    // Context: Carried-over language is unavailable in the next episode, or subtitles were explicitly disabled.
    // Expected result: Audio falls back cleanly to defaultAudioStreamIndex, and explicitly disabled subtitles remain null.
    test(
      'resolveTracks_missingLanguageOrExplicitlyDisabled_fallsBackCleanly',
      () {
        final int? audioIndex =
            PlayerTrackContinuityResolver.resolveAudioStreamIndex(
              source: sampleSource,
              preferredAudioLanguageCode: 'jpn',
            );
        final int? disabledSubtitle =
            PlayerTrackContinuityResolver.resolveSubtitleStreamIndex(
              source: sampleSource,
              preferredSubtitleLanguageCode: 'fre',
              explicitlyDisabledSubtitles: true,
            );
        final int? fallbackSubtitle =
            PlayerTrackContinuityResolver.resolveSubtitleStreamIndex(
              source: sampleSource,
              preferredSubtitleLanguageCode: 'spa',
            );

        expect(audioIndex, 1);
        expect(disabledSubtitle, isNull);
        expect(fallbackSubtitle, 3);
      },
    );
  });
}
