import 'package:feature_player/src/domain/player_active_segment_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('PlayerActiveSegmentResolverTest', () {
    const List<JellyfinMediaSegment> segments = <JellyfinMediaSegment>[
      JellyfinMediaSegment(
        id: 'seg-recap',
        itemId: 'ep-1',
        type: JellyfinMediaSegmentType.recap,
        startTicks: 0,
        endTicks: 300000000, // 0s - 30s
      ),
      JellyfinMediaSegment(
        id: 'seg-intro',
        itemId: 'ep-1',
        type: JellyfinMediaSegmentType.intro,
        startTicks: 600000000, // 60s
        endTicks: 1200000000, // 120s
      ),
      JellyfinMediaSegment(
        id: 'seg-outro',
        itemId: 'ep-1',
        type: JellyfinMediaSegmentType.outro,
        startTicks: 24000000000, // 2400s
        endTicks: 25200000000, // 2520s
      ),
    ];

    // Context: Playback position falls inside Recap, Intro, Outro, or outside all segments, with skip flag ON vs OFF.
    // Expected result: Returns the matching segment when skip is enabled and null outside segments or when skip flag is disabled.
    test(
      'resolveActiveSkippableSegment_positionsAndFlagToggle_detectsActiveSegment',
      () {
        expect(
          PlayerActiveSegmentResolver.resolveActiveSkippableSegment(
            segments: segments,
            position: const Duration(seconds: 15),
            isSkipSegmentsEnabled: true,
          )?.type,
          JellyfinMediaSegmentType.recap,
        );
        expect(
          PlayerActiveSegmentResolver.resolveActiveSkippableSegment(
            segments: segments,
            position: const Duration(seconds: 90),
            isSkipSegmentsEnabled: true,
          )?.type,
          JellyfinMediaSegmentType.intro,
        );
        expect(
          PlayerActiveSegmentResolver.resolveActiveSkippableSegment(
            segments: segments,
            position: const Duration(seconds: 2410),
            isSkipSegmentsEnabled: true,
          )?.type,
          JellyfinMediaSegmentType.outro,
        );
        expect(
          PlayerActiveSegmentResolver.resolveActiveSkippableSegment(
            segments: segments,
            position: const Duration(seconds: 500),
            isSkipSegmentsEnabled: true,
          ),
          isNull,
        );
        expect(
          PlayerActiveSegmentResolver.resolveActiveSkippableSegment(
            segments: segments,
            position: const Duration(seconds: 90),
            isSkipSegmentsEnabled: false,
          ),
          isNull,
        );
      },
    );

    // Context: Playback enters an Outro segment or reaches the final 15 seconds without an Outro segment, and may be cancelled.
    // Expected result: Triggers Up Next at Outro start or final 15s, and suppresses it when cancelled or when autoplay is disabled.
    test('shouldTriggerUpNext_outroFinal15sAndCancelled_behavesAsExpected', () {
      expect(
        PlayerActiveSegmentResolver.shouldTriggerUpNext(
          segments: segments,
          position: const Duration(seconds: 2405),
          duration: const Duration(seconds: 2520),
          isCompleted: false,
          isAutoplayNextEnabled: true,
          hasNextEpisode: true,
          isUpNextCancelled: false,
        ),
        isTrue,
      );

      expect(
        PlayerActiveSegmentResolver.shouldTriggerUpNext(
          segments: const <JellyfinMediaSegment>[],
          position: const Duration(seconds: 1188),
          duration: const Duration(seconds: 1200),
          isCompleted: false,
          isAutoplayNextEnabled: true,
          hasNextEpisode: true,
          isUpNextCancelled: false,
        ),
        isTrue,
      );

      expect(
        PlayerActiveSegmentResolver.shouldTriggerUpNext(
          segments: segments,
          position: const Duration(seconds: 2405),
          duration: const Duration(seconds: 2520),
          isCompleted: false,
          isAutoplayNextEnabled: true,
          hasNextEpisode: true,
          isUpNextCancelled: true,
        ),
        isFalse,
      );

      expect(
        PlayerActiveSegmentResolver.shouldTriggerUpNext(
          segments: segments,
          position: const Duration(seconds: 2405),
          duration: const Duration(seconds: 2520),
          isCompleted: true,
          isAutoplayNextEnabled: false,
          hasNextEpisode: true,
          isUpNextCancelled: false,
        ),
        isFalse,
      );
    });
  });
}
