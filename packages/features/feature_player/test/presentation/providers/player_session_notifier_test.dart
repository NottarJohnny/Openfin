import 'dart:async';

import 'package:feature_player/feature_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../support/fake_jellyfin_playback_service.dart';
import '../../support/fake_openfin_player_engine.dart';
import '../../support/fake_openfin_player_engine_factory.dart';
import '../../support/fake_player_cast_service.dart';
import '../../support/fake_player_device_control_service.dart';

void main() {
  group('PlayerSessionNotifierTest', () {
    const PlayerJellyfinSessionState validSession = PlayerJellyfinSessionState(
      isConfigured: true,
      serverUrl: 'https://media.example.com/jellyfin',
      userId: 'user-1',
      deviceId: 'device-1',
      accessToken: 'token-123',
    );

    ProviderContainer createContainer({
      required FakeOpenfinPlayerEngine engine,
      required FakeJellyfinPlaybackService playbackService,
      required FakePlayerDeviceControlService deviceControls,
      FakePlayerCastService? castService,
      PlayerJellyfinSessionState session = validSession,
      PlayerFeatureFlagsState flags = const PlayerFeatureFlagsState(),
    }) {
      return ProviderContainer(
        overrides: [
          playerEngineFactoryProvider.overrideWithValue(
            FakeOpenfinPlayerEngineFactory(engine),
          ),
          jellyfinPlaybackServiceProvider.overrideWithValue(playbackService),
          playerDeviceControlServiceProvider.overrideWithValue(deviceControls),
          if (castService != null)
            playerCastServiceProvider.overrideWithValue(castService),
          playerJellyfinSessionProvider.overrideWithValue(session),
          playerFeatureFlagsProvider.overrideWithValue(flags),
        ],
      );
    }

    // Context: Launching a movie with resumePositionTicks set versus restartFromBeginning=true.
    // Expected result: Resume passes startTimeTicks > 0 and opens at the resume timestamp; Restart resets startTimeTicks and startPosition to zero.
    testWidgets('initializeSession_resumeVsRestart_passesExpectedStartTicks', (
      WidgetTester tester,
    ) async {
      final FakeOpenfinPlayerEngine resumeEngine = FakeOpenfinPlayerEngine();
      final FakeJellyfinPlaybackService resumePlayback =
          FakeJellyfinPlaybackService();
      final FakePlayerDeviceControlService resumeDevice =
          FakePlayerDeviceControlService();
      final ProviderContainer resumeContainer = createContainer(
        engine: resumeEngine,
        playbackService: resumePlayback,
        deviceControls: resumeDevice,
      );
      addTearDown(() async {
        resumeContainer.dispose();
        await resumeDevice.dispose();
      });

      const MediaPlaybackIntent resumeIntent = MediaPlaybackIntent(
        itemId: 'movie-1',
        title: 'Dune',
        isSeries: false,
        resumePositionTicks: 6000000000, // 10 minutes
      );
      final ProviderSubscription<PlayerSessionViewState> sub1 = resumeContainer
          .listen(playerSessionProvider(resumeIntent), (_, _) {});
      addTearDown(sub1.close);

      await tester.pump();
      await tester.pump();

      expect(resumePlayback.playbackInfoRequests, hasLength(1));
      expect(
        resumePlayback.playbackInfoRequests.first.startTimeTicks,
        6000000000,
      );
      expect(
        resumeEngine.openMediaRequests.first.startPosition,
        const Duration(minutes: 10),
      );

      final FakeOpenfinPlayerEngine restartEngine = FakeOpenfinPlayerEngine();
      final FakeJellyfinPlaybackService restartPlayback =
          FakeJellyfinPlaybackService();
      final FakePlayerDeviceControlService restartDevice =
          FakePlayerDeviceControlService();
      final ProviderContainer restartContainer = createContainer(
        engine: restartEngine,
        playbackService: restartPlayback,
        deviceControls: restartDevice,
      );
      addTearDown(() async {
        restartContainer.dispose();
        await restartDevice.dispose();
      });

      const MediaPlaybackIntent restartIntent = MediaPlaybackIntent(
        itemId: 'movie-1',
        title: 'Dune',
        isSeries: false,
        resumePositionTicks: 6000000000,
        restartFromBeginning: true,
      );
      final ProviderSubscription<PlayerSessionViewState> sub2 = restartContainer
          .listen(playerSessionProvider(restartIntent), (_, _) {});
      addTearDown(sub2.close);

      await tester.pump();
      await tester.pump();

      expect(restartPlayback.playbackInfoRequests.first.startTimeTicks, 0);
      expect(
        restartEngine.openMediaRequests.first.startPosition,
        Duration.zero,
      );
    });

    // Context: Initial Direct Play openMedia fails on the engine.
    // Expected result: Notifier automatically re-negotiates PlaybackInfo with forceTranscoding=true and opens the HLS stream once.
    testWidgets(
      'loadIntent_directPlayFails_automaticallyFallsBackToHlsTranscoding',
      (WidgetTester tester) async {
        int openAttempt = 0;
        late final FakeOpenfinPlayerEngine engine;
        engine = FakeOpenfinPlayerEngine(
          openMediaHandler: (OpenPlayerMediaRequest request) async {
            openAttempt += 1;
            if (openAttempt == 1) {
              return ActionResult.failure(
                actionType: request.actionType,
                error: const OpenfinError(
                  code: OpenfinErrorCodes.playerPlaybackFailed,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.playerPlaybackFailed,
                  technicalMessage: 'Direct play codec unsupported',
                ),
              );
            }
            engine.emitState(
              PlayerEngineState(
                status: PlayerEngineStatus.playing,
                position: request.startPosition,
                duration: const Duration(minutes: 40),
              ),
            );
            return ActionResult.success(actionType: request.actionType);
          },
        );
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-fallback',
          title: 'Fallback Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        expect(playbackService.playbackInfoRequests, hasLength(2));
        expect(
          playbackService.playbackInfoRequests[0].forceTranscoding,
          isFalse,
        );
        expect(
          playbackService.playbackInfoRequests[1].forceTranscoding,
          isTrue,
        );
        expect(
          container
              .read(playerSessionProvider(intent))
              .activeSource
              ?.resolvedPlayMethod,
          JellyfinPlaybackMethod.transcode,
        );
        expect(container.read(playerSessionProvider(intent)).errorKind, isNull);
      },
    );

    // Context: Active stream is transcoded HLS and user switches audio and server-encoded subtitle tracks at 05:00.
    // Expected result: Renegotiates PlaybackInfo with forceTranscoding=true and the exact current timestamp ticks for both track switches.
    testWidgets('selectTracks_hlsTranscode_renegotiatesAtCurrentTimestamp', (
      WidgetTester tester,
    ) async {
      final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
      final FakeJellyfinPlaybackService
      playbackService = FakeJellyfinPlaybackService(
        playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async {
          return ObjectResult<JellyfinPlaybackInfo>.success(
            actionType: request.actionType,
            data: JellyfinPlaybackInfo(
              playSessionId: 'hls-session',
              sources: <JellyfinPlaybackSource>[
                JellyfinPlaybackSource(
                  mediaSourceId: 'src-hls',
                  name: 'HLS Source',
                  resolvedPlayMethod: JellyfinPlaybackMethod.transcode,
                  resolvedStreamUrl:
                      'https://media.example.com/videos/movie-1/master.m3u8',
                  directPlayUrl:
                      'https://media.example.com/Videos/movie-1/stream',
                  transcodingUrl:
                      'https://media.example.com/videos/movie-1/master.m3u8',
                  supportsTranscoding: true,
                  defaultAudioStreamIndex: 1,
                  audioTracks: const <JellyfinMediaStreamTrack>[
                    JellyfinMediaStreamTrack(
                      index: 1,
                      isAudio: true,
                      isSubtitle: false,
                      displayTitle: 'English',
                      languageCode: 'eng',
                    ),
                    JellyfinMediaStreamTrack(
                      index: 2,
                      isAudio: true,
                      isSubtitle: false,
                      displayTitle: 'French',
                      languageCode: 'fre',
                    ),
                  ],
                  subtitleTracks: const <JellyfinMediaStreamTrack>[
                    JellyfinMediaStreamTrack(
                      index: 3,
                      isAudio: false,
                      isSubtitle: true,
                      displayTitle: 'French Burned',
                      languageCode: 'fre',
                      deliveryMethod: 'Encode',
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
      final FakePlayerDeviceControlService deviceControls =
          FakePlayerDeviceControlService();
      final ProviderContainer container = createContainer(
        engine: engine,
        playbackService: playbackService,
        deviceControls: deviceControls,
      );
      addTearDown(() async {
        container.dispose();
        await deviceControls.dispose();
      });

      const MediaPlaybackIntent intent = MediaPlaybackIntent(
        itemId: 'movie-hls',
        title: 'HLS Movie',
        isSeries: false,
      );
      final ProviderSubscription<PlayerSessionViewState> sub = container.listen(
        playerSessionProvider(intent),
        (_, _) {},
      );
      addTearDown(sub.close);

      await tester.pump();
      await tester.pump();

      engine.emitState(
        PlayerEngineState(
          status: PlayerEngineStatus.playing,
          position: const Duration(minutes: 5),
          duration: const Duration(minutes: 60),
        ),
      );
      await tester.pump();

      final PlayerSessionNotifier notifier = container.read(
        playerSessionProvider(intent).notifier,
      );
      await notifier.selectAudioTrack(2);
      await notifier.selectSubtitleTrack(3);

      expect(playbackService.playbackInfoRequests, hasLength(3));
      expect(playbackService.playbackInfoRequests[1].audioStreamIndex, 2);
      expect(
        playbackService.playbackInfoRequests[1].startTimeTicks,
        const Duration(minutes: 5).inMicroseconds * 10,
      );
      expect(playbackService.playbackInfoRequests[2].subtitleStreamIndex, 3);
      expect(
        playbackService.playbackInfoRequests[2].startTimeTicks,
        const Duration(minutes: 5).inMicroseconds * 10,
      );
      expect(
        playbackService.progressRequests.map((r) => r.eventName).toList(),
        containsAllInOrder(<JellyfinPlaybackProgressEvent>[
          JellyfinPlaybackProgressEvent.audioTrackChange,
          JellyfinPlaybackProgressEvent.subtitleTrackChange,
        ]),
      );
    });

    // Context: Active playback runs for 30 seconds and receives pause, resume, seek, track switch, and close actions.
    // Expected result: Reports Start once, emits 30s throttled timeupdate, immediate pause/unpause/seek/track events, and Stopped on close.
    testWidgets(
      'progressSync_30sHeartbeatAndImmediateEvents_reportsFullJellyfinLifecycle',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-sync',
          title: 'Sync Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        expect(playbackService.startRequests, hasLength(1));

        // Advance 30 seconds for periodic timeupdate heartbeat.
        await tester.pump(const Duration(seconds: 30));
        expect(
          playbackService.progressRequests.where(
            (r) => r.eventName == JellyfinPlaybackProgressEvent.timeUpdate,
          ),
          hasLength(1),
        );

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(intent).notifier,
        );
        await notifier.togglePlayPause(); // pause
        await tester.pump();
        await notifier.togglePlayPause(); // unpause
        await tester.pump();
        await notifier.seekRelativeSeconds(10); // seek
        await tester.pump();
        await notifier.selectAudioTrack(2); // audioTrackChange
        await tester.pump();
        await notifier.closeSession(); // stopped
        await tester.pump();

        final List<JellyfinPlaybackProgressEvent> events = playbackService
            .progressRequests
            .map((r) => r.eventName)
            .toList();
        expect(events, contains(JellyfinPlaybackProgressEvent.pause));
        expect(events, contains(JellyfinPlaybackProgressEvent.unpause));
        expect(events, contains(JellyfinPlaybackProgressEvent.seek));
        expect(
          events,
          contains(JellyfinPlaybackProgressEvent.audioTrackChange),
        );
        expect(playbackService.stoppedRequests, hasLength(1));
      },
    );

    // Context: Control Lock is toggled ON, then playback controls are attempted.
    // Expected result: Locks HUD, ignores play/pause and seek until unlocked, and restores HUD on unlock.
    testWidgets('toggleControlsLock_blocksPlaybackActionsUntilUnlocked', (
      WidgetTester tester,
    ) async {
      final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
      final FakeJellyfinPlaybackService playbackService =
          FakeJellyfinPlaybackService();
      final FakePlayerDeviceControlService deviceControls =
          FakePlayerDeviceControlService();
      final ProviderContainer container = createContainer(
        engine: engine,
        playbackService: playbackService,
        deviceControls: deviceControls,
      );
      addTearDown(() async {
        container.dispose();
        await deviceControls.dispose();
      });

      const MediaPlaybackIntent intent = MediaPlaybackIntent(
        itemId: 'movie-lock',
        title: 'Lock Movie',
        isSeries: false,
      );
      final ProviderSubscription<PlayerSessionViewState> sub = container.listen(
        playerSessionProvider(intent),
        (_, _) {},
      );
      addTearDown(sub.close);

      await tester.pump();
      await tester.pump();

      final PlayerSessionNotifier notifier = container.read(
        playerSessionProvider(intent).notifier,
      );
      notifier.toggleControlsLock();
      expect(
        container.read(playerSessionProvider(intent)).isControlsLocked,
        isTrue,
      );

      await notifier.togglePlayPause();
      await notifier.seekRelativeSeconds(10);
      expect(engine.pauseCount, 0);
      expect(engine.seekRequests, isEmpty);

      notifier.toggleControlsLock();
      expect(
        container.read(playerSessionProvider(intent)).isControlsLocked,
        isFalse,
      );
      await notifier.togglePlayPause();
      expect(engine.pauseCount, 1);
    });

    // Context: An episode has an Intro segment, an Outro segment, and a prefetched next episode.
    // Expected result: Skip Segment jumps to Intro end; entering Outro triggers Up Next 10s countdown and transitions in-place to S01E02 (and Cancel suppresses it when requested).
    testWidgets(
      'smartContinuity_skipSegmentAndUpNextCountdown_jumpsAndTransitionsInPlace',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService(
              segments: const <JellyfinMediaSegment>[
                JellyfinMediaSegment(
                  id: 'intro-1',
                  itemId: 'ep-101',
                  type: JellyfinMediaSegmentType.intro,
                  startTicks: 100000000, // 10s
                  endTicks: 450000000, // 45s
                ),
                JellyfinMediaSegment(
                  id: 'outro-1',
                  itemId: 'ep-101',
                  type: JellyfinMediaSegmentType.outro,
                  startTicks: 17000000000, // 1700s
                  endTicks: 18000000000, // 1800s
                ),
              ],
              nextEpisode: const JellyfinNextEpisodeTarget(
                episodeId: 'ep-102',
                seriesId: 'series-1',
                title: 'Episode Two',
                seasonNumber: 1,
                episodeNumber: 2,
              ),
            );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent ep1Intent = MediaPlaybackIntent(
          itemId: 'series-1',
          episodeId: 'ep-101',
          title: 'Episode One',
          isSeries: true,
          seasonNumber: 1,
          episodeNumber: 1,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(ep1Intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        // Enter Intro segment and trigger Skip.
        engine.emitState(
          PlayerEngineState(
            status: PlayerEngineStatus.playing,
            position: const Duration(seconds: 20),
            duration: const Duration(seconds: 1800),
          ),
        );
        await tester.pump();

        expect(
          container
              .read(playerSessionProvider(ep1Intent))
              .activeSkipSegment
              ?.id,
          'intro-1',
        );
        await container
            .read(playerSessionProvider(ep1Intent).notifier)
            .skipActiveSegment();
        expect(
          engine.seekRequests.last.targetPosition,
          const Duration(seconds: 45),
        );

        // Enter Outro segment -> Up Next 10s countdown starts.
        engine.emitState(
          PlayerEngineState(
            status: PlayerEngineStatus.playing,
            position: const Duration(seconds: 1710),
            duration: const Duration(seconds: 1800),
          ),
        );
        await tester.pump();

        expect(
          container.read(playerSessionProvider(ep1Intent)).isUpNextVisible,
          isTrue,
        );
        expect(
          container
              .read(playerSessionProvider(ep1Intent))
              .upNextCountdownSeconds,
          10,
        );

        // Advance 10 seconds -> transitions in-place to ep-102.
        await tester.pump(const Duration(seconds: 10));
        await tester.pump();

        expect(
          container
              .read(playerSessionProvider(ep1Intent))
              .activeIntent
              .episodeId,
          'ep-102',
        );

        // Verify Cancel suppresses Up Next for the episode.
        engine.emitState(
          PlayerEngineState(
            status: PlayerEngineStatus.playing,
            position: const Duration(seconds: 1710),
            duration: const Duration(seconds: 1800),
          ),
        );
        await tester.pump();
        container
            .read(playerSessionProvider(ep1Intent).notifier)
            .cancelUpNext();
        expect(
          container.read(playerSessionProvider(ep1Intent)).isUpNextVisible,
          isFalse,
        );
        expect(
          container.read(playerSessionProvider(ep1Intent)).isUpNextCancelled,
          isTrue,
        );
      },
    );

    // Context: Both player.feature.skip_segments and player.feature.autoplay_next_episode feature flags are OFF.
    // Expected result: Zero MediaSegments or Next Episode requests are issued and neither Skip nor Up Next surfaces.
    testWidgets(
      'featureFlags_skipSegmentsAndAutoplayOff_suppressesFetchesAndOverlays',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          flags: const PlayerFeatureFlagsState(
            isSkipSegmentsEnabled: false,
            isAutoplayNextEnabled: false,
          ),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'series-1',
          episodeId: 'ep-101',
          title: 'Episode One',
          isSeries: true,
          seasonNumber: 1,
          episodeNumber: 1,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        expect(playbackService.mediaSegmentsRequests, isEmpty);
        expect(playbackService.nextEpisodeRequests, isEmpty);
      },
    );

    // Context: App is backgrounded while NOT in PiP versus while IN PiP mode.
    // Expected result: Pauses engine and releases wakelock when backgrounded without PiP, but continues playing uninterrupted when in PiP mode.
    testWidgets(
      'handleAppLifecycleChanged_backgroundWithoutPipPauses_inPipContinues',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-pip',
          title: 'PiP Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(intent).notifier,
        );

        // Enter PiP -> backgrounding should NOT pause.
        deviceControls.emitPipMode(true);
        await tester.pump();
        await notifier.handleAppLifecycleChanged(AppLifecycleState.paused);
        expect(engine.pauseCount, 0);

        // Exit PiP -> backgrounding MUST pause after the Auto-PiP grace window.
        deviceControls.emitPipMode(false);
        await tester.pump();
        await notifier.handleAppLifecycleChanged(AppLifecycleState.paused);
        await tester.pump(PlayerSessionNotifier.autoPipPauseGraceDuration);
        await tester.pump();
        expect(engine.pauseCount, 1);
      },
    );

    // Context: User selects French audio and external French subtitles during S01E01, then Auto-Play transitions in-place to S01E02 where French tracks appear at different indices.
    // Expected result: Carried-over French audio and subtitle tracks are dispatched directly to FakeOpenfinPlayerEngine on S01E02 open.
    testWidgets('playNextEpisodeNow_carriedOverTracks_dispatchesTracksToEngine', (
      WidgetTester tester,
    ) async {
      final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
      final FakeJellyfinPlaybackService
      playbackService = FakeJellyfinPlaybackService(
        playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async {
          final bool isSecondEpisode = request.itemId == 'ep-202';
          return ObjectResult<JellyfinPlaybackInfo>.success(
            actionType: request.actionType,
            data: JellyfinPlaybackInfo(
              playSessionId: 'session-${request.itemId}',
              sources: <JellyfinPlaybackSource>[
                JellyfinPlaybackSource(
                  mediaSourceId: 'src-${request.itemId}',
                  name: 'Direct Play',
                  resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
                  resolvedStreamUrl:
                      'https://media.example.com/Videos/${request.itemId}/stream?static=true',
                  supportsDirectPlay: true,
                  defaultAudioStreamIndex: 1,
                  audioTracks: isSecondEpisode
                      ? const <JellyfinMediaStreamTrack>[
                          JellyfinMediaStreamTrack(
                            index: 1,
                            isAudio: true,
                            isSubtitle: false,
                            displayTitle: 'English',
                            languageCode: 'eng',
                          ),
                          JellyfinMediaStreamTrack(
                            index: 5,
                            isAudio: true,
                            isSubtitle: false,
                            displayTitle: 'French',
                            languageCode: 'fre',
                          ),
                        ]
                      : const <JellyfinMediaStreamTrack>[
                          JellyfinMediaStreamTrack(
                            index: 1,
                            isAudio: true,
                            isSubtitle: false,
                            displayTitle: 'English',
                            languageCode: 'eng',
                          ),
                          JellyfinMediaStreamTrack(
                            index: 2,
                            isAudio: true,
                            isSubtitle: false,
                            displayTitle: 'French',
                            languageCode: 'fre',
                          ),
                        ],
                  subtitleTracks: isSecondEpisode
                      ? const <JellyfinMediaStreamTrack>[
                          JellyfinMediaStreamTrack(
                            index: 7,
                            isAudio: false,
                            isSubtitle: true,
                            displayTitle: 'French SRT',
                            languageCode: 'fre',
                            isExternal: true,
                            isTextSubtitle: true,
                            externalDeliveryUrl:
                                'https://media.example.com/subtitles/ep-202-fre.srt',
                          ),
                        ]
                      : const <JellyfinMediaStreamTrack>[
                          JellyfinMediaStreamTrack(
                            index: 3,
                            isAudio: false,
                            isSubtitle: true,
                            displayTitle: 'French SRT',
                            languageCode: 'fre',
                            isExternal: true,
                            isTextSubtitle: true,
                            externalDeliveryUrl:
                                'https://media.example.com/subtitles/ep-201-fre.srt',
                          ),
                        ],
                ),
              ],
            ),
          );
        },
        nextEpisode: const JellyfinNextEpisodeTarget(
          episodeId: 'ep-202',
          seriesId: 'series-2',
          title: 'Episode Two',
          seasonNumber: 1,
          episodeNumber: 2,
        ),
      );
      final FakePlayerDeviceControlService deviceControls =
          FakePlayerDeviceControlService();
      final ProviderContainer container = createContainer(
        engine: engine,
        playbackService: playbackService,
        deviceControls: deviceControls,
      );
      addTearDown(() async {
        container.dispose();
        await deviceControls.dispose();
      });

      const MediaPlaybackIntent ep1Intent = MediaPlaybackIntent(
        itemId: 'series-2',
        episodeId: 'ep-201',
        title: 'Episode One',
        isSeries: true,
        seasonNumber: 1,
        episodeNumber: 1,
      );
      final ProviderSubscription<PlayerSessionViewState> sub = container.listen(
        playerSessionProvider(ep1Intent),
        (_, _) {},
      );
      addTearDown(sub.close);

      await tester.pump();
      await tester.pump();

      final PlayerSessionNotifier notifier = container.read(
        playerSessionProvider(ep1Intent).notifier,
      );
      await notifier.selectAudioTrack(2);
      await notifier.selectSubtitleTrack(3);
      await tester.pump();

      engine.audioTrackRequests.clear();
      engine.subtitleTrackRequests.clear();

      await notifier.playNextEpisodeNow();
      await tester.pump();
      await tester.pump();

      engine.emitState(
        engine.currentState.copyWith(
          audioTracks: const <PlayerEngineTrack>[
            PlayerEngineTrack(id: '1', languageCode: 'eng'),
            PlayerEngineTrack(id: '2', languageCode: 'jpn'),
          ],
        ),
      );
      await tester.pump();

      expect(
        container.read(playerSessionProvider(ep1Intent)).activeAudioStreamIndex,
        5,
      );
      expect(
        container
            .read(playerSessionProvider(ep1Intent))
            .activeSubtitleStreamIndex,
        7,
      );
      expect(engine.audioTrackRequests, isNotEmpty);
      expect(engine.audioTrackRequests.last.trackId, '2');
      expect(engine.subtitleTrackRequests, isNotEmpty);
      expect(
        engine.subtitleTrackRequests.last.externalSubtitleUrl,
        'https://media.example.com/subtitles/ep-202-fre.srt',
      );
    });

    // Context: Pinch-to-zoom on a real touchscreen can trigger a brief
    // single-finger scale start followed by `endVerticalSwipeGesture()` right
    // after `setVideoFitMode(..., isPinchGesture: true)`.
    // Expected result: Ending the vertical swipe does not cancel the zoom
    // feedback timer; `zoomFeedbackFitMode` still clears automatically after
    // `PlayerSessionNotifier.gestureFeedbackDuration`.
    testWidgets(
      'setVideoFitMode_pinchGestureFollowedByVerticalSwipeEnd_clearsZoomFeedbackPill',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent movieIntent = MediaPlaybackIntent(
          itemId: 'movie-zoom',
          title: 'Zoom Test Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(movieIntent).notifier,
        );
        await notifier.setVideoFitMode(
          PlayerVideoFitMode.cover,
          isPinchGesture: true,
        );
        notifier.endVerticalSwipeGesture();

        expect(
          container
              .read(playerSessionProvider(movieIntent))
              .zoomFeedbackFitMode,
          PlayerVideoFitMode.cover,
        );

        await tester.pump(PlayerSessionNotifier.gestureFeedbackDuration);

        expect(
          container
              .read(playerSessionProvider(movieIntent))
              .zoomFeedbackFitMode,
          isNull,
        );
      },
    );

    // Context: Engine emits playing status before reporting discovered audio
    // tracks, and Jellyfin's audio stream index is 2 while libmpv's 1-based
    // track ID is '1'.
    // Expected result: Does not dispatch a raw Jellyfin stream index while
    // engine tracks are empty; dispatches '1' once engine tracks arrive.
    testWidgets(
      'initialTrackDispatch_playingBeforeTracksArrive_waitsForEngineTracks',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService
        playbackService = FakeJellyfinPlaybackService(
          playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async =>
              ObjectResult<JellyfinPlaybackInfo>.success(
                actionType: request.actionType,
                data: JellyfinPlaybackInfo(
                  playSessionId: 'session-audio-wait',
                  sources: <JellyfinPlaybackSource>[
                    JellyfinPlaybackSource(
                      mediaSourceId: 'src-wait',
                      name: 'Direct Play',
                      resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
                      resolvedStreamUrl:
                          'https://media.example.com/Videos/movie-wait/stream',
                      supportsDirectPlay: true,
                      defaultAudioStreamIndex: 2,
                      audioTracks: const <JellyfinMediaStreamTrack>[
                        JellyfinMediaStreamTrack(
                          index: 2,
                          isAudio: true,
                          isSubtitle: false,
                          displayTitle: 'French AAC',
                          languageCode: 'fre',
                          isDefault: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent movieIntent = MediaPlaybackIntent(
          itemId: 'movie-wait',
          title: 'Wait Tracks Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        // Playing before tracks arrive must NOT send raw Jellyfin index '2'.
        expect(engine.audioTrackRequests, isEmpty);

        // Once engine reports discovered tracks, '1' is dispatched cleanly.
        engine.emitState(
          engine.currentState.copyWith(
            audioTracks: const <PlayerEngineTrack>[
              PlayerEngineTrack(id: '1', languageCode: 'fre'),
            ],
          ),
        );
        await tester.pump();

        expect(engine.audioTrackRequests, hasLength(1));
        expect(engine.audioTrackRequests.single.trackId, '1');
      },
    );

    // Context: Direct Play openMedia fails while the engine also emits
    // PlayerEngineStatus.error asynchronously on the same failure.
    // Expected result: _isFallbackInProgress prevents a duplicate fallback call
    // from aborting the in-flight HLS fallback, so playback recovers on HLS.
    testWidgets(
      'openMedia_failureAndErrorStatusSimultaneously_fallsBackToHlsCleanly',
      (WidgetTester tester) async {
        int openAttempts = 0;
        late final FakeOpenfinPlayerEngine engine;
        engine = FakeOpenfinPlayerEngine(
          openMediaHandler: (OpenPlayerMediaRequest request) async {
            openAttempts++;
            if (openAttempts == 1) {
              engine.emitState(
                engine.currentState.copyWith(
                  status: PlayerEngineStatus.error,
                  error: const OpenfinError(
                    code: OpenfinErrorCodes.playerPlaybackFailed,
                    localizationKey:
                        OpenfinErrorLocalizationKeys.playerPlaybackFailed,
                    technicalMessage: 'Direct play failed',
                  ),
                ),
              );
              return ActionResult.failure(
                actionType: request.actionType,
                error: const OpenfinError(
                  code: OpenfinErrorCodes.playerPlaybackFailed,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.playerPlaybackFailed,
                  technicalMessage: 'Direct play failed',
                ),
              );
            }
            engine.emitState(
              engine.currentState.copyWith(
                status: PlayerEngineStatus.playing,
                clearError: true,
              ),
            );
            return ActionResult.success(actionType: request.actionType);
          },
        );

        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent movieIntent = MediaPlaybackIntent(
          itemId: 'movie-double-fail',
          title: 'Double Fail Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();
        await tester.pump();

        final PlayerSessionViewState viewState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(openAttempts, 2);
        expect(viewState.errorKind, isNull);
        expect(
          viewState.activeSource?.resolvedPlayMethod,
          JellyfinPlaybackMethod.transcode,
        );
      },
    );

    // Context: Episode completes while Up Next is visible, and the user taps
    // Cancel on the Up Next card.
    // Expected result: Dismisses Up Next, reports Stopped to Jellyfin, and
    // releases screen wakelock immediately.
    testWidgets(
      'cancelUpNext_afterPlaybackCompleted_reportsStoppedAndReleasesWakelock',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService(
              nextEpisode: const JellyfinNextEpisodeTarget(
                episodeId: 'ep-next',
                seriesId: 'series-cancel',
                title: 'Next Ep',
                seasonNumber: 1,
                episodeNumber: 2,
              ),
            );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent epIntent = MediaPlaybackIntent(
          itemId: 'series-cancel',
          episodeId: 'ep-current',
          title: 'Current Ep',
          isSeries: true,
          seasonNumber: 1,
          episodeNumber: 1,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(epIntent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        engine.emitState(
          engine.currentState.copyWith(
            status: PlayerEngineStatus.playing,
            duration: const Duration(minutes: 40),
            position: const Duration(minutes: 39, seconds: 50),
          ),
        );
        await tester.pump();

        engine.emitState(
          engine.currentState.copyWith(
            status: PlayerEngineStatus.completed,
            position: const Duration(minutes: 40),
          ),
        );
        await tester.pump();

        expect(playbackService.stoppedRequests, isEmpty);

        container.read(playerSessionProvider(epIntent).notifier).cancelUpNext();
        await tester.pump();

        expect(playbackService.stoppedRequests, hasLength(1));
        expect(deviceControls.wakelockStates.last, isFalse);
      },
    );

    // Context: player.feature.autoplay_next_episode is disabled while watching a TV series episode.
    // Expected result: Still fetches adjacent episodes so manual Previous/Next buttons work, while suppressing the automatic Up Next countdown card.
    testWidgets(
      'initializeSession_autoplayDisabled_fetchesAdjacentEpisodesAndAllowsManualTransition',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService(
              previousEpisode: const JellyfinNextEpisodeTarget(
                episodeId: 'ep-101',
                seriesId: 'series-manual',
                title: 'Episode One',
                seasonNumber: 1,
                episodeNumber: 1,
              ),
              nextEpisode: const JellyfinNextEpisodeTarget(
                episodeId: 'ep-103',
                seriesId: 'series-manual',
                title: 'Episode Three',
                seasonNumber: 1,
                episodeNumber: 3,
              ),
            );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          flags: const PlayerFeatureFlagsState(isAutoplayNextEnabled: false),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent ep2Intent = MediaPlaybackIntent(
          itemId: 'series-manual',
          episodeId: 'ep-102',
          title: 'Episode Two',
          isSeries: true,
          seasonNumber: 1,
          episodeNumber: 2,
          resumePositionTicks: 6000000000,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(ep2Intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        expect(playbackService.adjacentEpisodesRequests, hasLength(1));
        final PlayerSessionViewState initial = container.read(
          playerSessionProvider(ep2Intent),
        );
        expect(initial.previousEpisode?.episodeId, 'ep-101');
        expect(initial.nextEpisode?.episodeId, 'ep-103');

        // Enter final 10 seconds -> Up Next auto countdown stays suppressed.
        engine.emitState(
          engine.currentState.copyWith(
            status: PlayerEngineStatus.playing,
            position: const Duration(minutes: 39, seconds: 55),
            duration: const Duration(minutes: 40),
          ),
        );
        await tester.pump();
        expect(
          container.read(playerSessionProvider(ep2Intent)).isUpNextVisible,
          isFalse,
        );

        // Open a popover and trigger manual Previous Episode.
        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(ep2Intent).notifier,
        );
        notifier.selectPopover(PlayerHudPopoverType.audio);
        await notifier.playPreviousEpisodeNow();
        await tester.pump();

        final PlayerSessionViewState afterPrevious = container.read(
          playerSessionProvider(ep2Intent),
        );
        expect(afterPrevious.activeIntent.episodeId, 'ep-101');
        expect(afterPrevious.activePopover, isNull);
        expect(afterPrevious.isUpNextVisible, isFalse);
        expect(afterPrevious.isUpNextCancelled, isFalse);
        // Departing episode stopped reported & target episode launched at 00:00.
        expect(playbackService.stoppedRequests, hasLength(1));
        expect(playbackService.stoppedRequests.first.itemId, 'ep-102');
        expect(playbackService.playbackInfoRequests.last.itemId, 'ep-101');
        expect(playbackService.playbackInfoRequests.last.startTimeTicks, 0);
        expect(engine.openMediaRequests.last.startPosition, Duration.zero);
      },
    );

    // Context: Adjacent episodes fetch fails with offline error when starting a TV series episode.
    // Expected result: Degrades gracefully with null previous/next episodes without interrupting playback or showing an error overlay.
    testWidgets(
      'initializeSession_adjacentEpisodesFetchFails_degradesGracefullyWithoutInterruptingPlayback',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService(
              adjacentEpisodesHandler:
                  (GetJellyfinAdjacentEpisodesRequest request) async =>
                      ObjectResult<JellyfinAdjacentEpisodes>.failure(
                        actionType: request.actionType,
                        status: ResultStatus.offline,
                        error: const OpenfinError(
                          code: OpenfinErrorCodes.jellyfinServerUnreachable,
                          localizationKey: OpenfinErrorLocalizationKeys
                              .jellyfinServerUnreachable,
                          technicalMessage: 'Offline',
                        ),
                      ),
            );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent epIntent = MediaPlaybackIntent(
          itemId: 'series-offline-adj',
          episodeId: 'ep-101',
          title: 'Episode One',
          isSeries: true,
          seasonNumber: 1,
          episodeNumber: 1,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(epIntent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionViewState state = container.read(
          playerSessionProvider(epIntent),
        );
        expect(state.errorKind, isNull);
        expect(state.previousEpisode, isNull);
        expect(state.nextEpisode, isNull);

        // No-op when previousEpisode is null.
        await container
            .read(playerSessionProvider(epIntent).notifier)
            .playPreviousEpisodeNow();
        expect(playbackService.stoppedRequests, isEmpty);
      },
    );

    // Context: User taps Next Episode and Jellyfin returns 401 Unauthorized for the target episode PlaybackInfo.
    // Expected result: Reports stopped for departing episode and transitions to sessionExpired recovery error overlay.
    testWidgets(
      'playNextEpisodeNow_unauthorized401_transitionsToSessionExpiredRecovery',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService
        playbackService = FakeJellyfinPlaybackService(
          nextEpisode: const JellyfinNextEpisodeTarget(
            episodeId: 'ep-401',
            seriesId: 'series-auth',
            title: 'Next Ep',
            seasonNumber: 1,
            episodeNumber: 2,
          ),
          playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async {
            if (request.itemId == 'ep-401') {
              return ObjectResult<JellyfinPlaybackInfo>.failure(
                actionType: request.actionType,
                status: ResultStatus.unauthorized,
                error: const OpenfinError(
                  code: OpenfinErrorCodes.jellyfinSessionExpired,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.jellyfinSessionExpired,
                  technicalMessage: '401 Unauthorized',
                ),
              );
            }
            return ObjectResult<JellyfinPlaybackInfo>.success(
              actionType: request.actionType,
              data: JellyfinPlaybackInfo(
                playSessionId: 'session-ep-1',
                sources: <JellyfinPlaybackSource>[
                  JellyfinPlaybackSource(
                    mediaSourceId: 'src-1',
                    name: 'Direct',
                    resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
                    resolvedStreamUrl:
                        'https://media.example.com/Videos/ep-1/stream',
                    supportsDirectPlay: true,
                  ),
                ],
              ),
            );
          },
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent ep1Intent = MediaPlaybackIntent(
          itemId: 'series-auth',
          episodeId: 'ep-1',
          title: 'Episode One',
          isSeries: true,
          seasonNumber: 1,
          episodeNumber: 1,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(ep1Intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        await container
            .read(playerSessionProvider(ep1Intent).notifier)
            .playNextEpisodeNow();
        await tester.pump();

        final PlayerSessionViewState state = container.read(
          playerSessionProvider(ep1Intent),
        );
        expect(playbackService.stoppedRequests, hasLength(1));
        expect(state.errorKind, PlayerSessionErrorKind.sessionExpired);
      },
    );

    // Context: MediaPlaybackIntent specifies a preselected mediaSourceId matching the second source in PlaybackInfo.
    // Expected result: getPlaybackInfo forwards mediaSourceId and PlayerSessionNotifier selects and opens the matching source.
    testWidgets('loadIntent_withPreselectedMediaSourceId_selectsMatchingSource', (
      WidgetTester tester,
    ) async {
      final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
      final FakeJellyfinPlaybackService
      playbackService = FakeJellyfinPlaybackService(
        playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async =>
            ObjectResult<JellyfinPlaybackInfo>.success(
              actionType: request.actionType,
              data: JellyfinPlaybackInfo(
                playSessionId: 'session-preselect',
                sources: <JellyfinPlaybackSource>[
                  JellyfinPlaybackSource(
                    mediaSourceId: 'src-4k',
                    name: '4K Remux',
                    resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
                    resolvedStreamUrl:
                        'https://media.example.com/Videos/movie-1/stream-4k',
                    directPlayUrl:
                        'https://media.example.com/Videos/movie-1/stream-4k',
                    supportsDirectPlay: true,
                  ),
                  JellyfinPlaybackSource(
                    mediaSourceId: 'src-1080p',
                    name: '1080p Web-DL',
                    resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
                    resolvedStreamUrl:
                        'https://media.example.com/Videos/movie-1/stream-1080p',
                    directPlayUrl:
                        'https://media.example.com/Videos/movie-1/stream-1080p',
                    supportsDirectPlay: true,
                  ),
                ],
              ),
            ),
      );
      final FakePlayerDeviceControlService deviceControls =
          FakePlayerDeviceControlService();
      final ProviderContainer container = createContainer(
        engine: engine,
        playbackService: playbackService,
        deviceControls: deviceControls,
      );
      addTearDown(() async {
        container.dispose();
        await deviceControls.dispose();
      });

      const MediaPlaybackIntent intent = MediaPlaybackIntent(
        itemId: 'movie-1',
        title: 'Dune',
        isSeries: false,
        mediaSourceId: 'src-1080p',
      );
      final ProviderSubscription<PlayerSessionViewState> sub = container.listen(
        playerSessionProvider(intent),
        (_, _) {},
      );
      addTearDown(sub.close);

      await tester.pump();
      await tester.pump();

      expect(
        playbackService.playbackInfoRequests.first.mediaSourceId,
        'src-1080p',
      );
      expect(
        container
            .read(playerSessionProvider(intent))
            .activeSource
            ?.mediaSourceId,
        'src-1080p',
      );
      expect(
        engine.openMediaRequests.first.streamUrl,
        'https://media.example.com/Videos/movie-1/stream-1080p',
      );
    });

    // Context: Playback is active at 05:00 in Direct Play and user selects the 720p · 4 Mbps quality preset.
    // Expected result: Stops previous PlaySessionId, renegotiates PlaybackInfo with maxStreamingBitrate=4000000 and maxVideoHeight=720, and opens the HLS stream at 05:00.
    testWidgets(
      'selectQualityPreset_validPreset_renegotiatesHlsStopsPreviousSessionAndPreservesPosition',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        int requestCount = 0;
        final FakeJellyfinPlaybackService
        playbackService = FakeJellyfinPlaybackService(
          playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async {
            requestCount += 1;
            final bool isTranscode = request.maxStreamingBitrate != null;
            return ObjectResult<JellyfinPlaybackInfo>.success(
              actionType: request.actionType,
              data: JellyfinPlaybackInfo(
                playSessionId: 'session-$requestCount',
                sources: <JellyfinPlaybackSource>[
                  JellyfinPlaybackSource(
                    mediaSourceId: 'src-4k',
                    name: '4K Remux',
                    resolvedPlayMethod: isTranscode
                        ? JellyfinPlaybackMethod.transcode
                        : JellyfinPlaybackMethod.directPlay,
                    resolvedStreamUrl: isTranscode
                        ? 'https://media.example.com/videos/movie-q/master.m3u8'
                        : 'https://media.example.com/Videos/movie-q/stream',
                    directPlayUrl:
                        'https://media.example.com/Videos/movie-q/stream',
                    transcodingUrl:
                        'https://media.example.com/videos/movie-q/master.m3u8',
                    supportsDirectPlay: !isTranscode,
                    supportsTranscoding: true,
                    videoWidth: 3840,
                    videoHeight: 2160,
                    bitrate: 50000000,
                  ),
                ],
              ),
            );
          },
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-q',
          title: 'Quality Switch Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        engine.emitState(
          engine.currentState.copyWith(
            status: PlayerEngineStatus.playing,
            position: const Duration(minutes: 5),
            duration: const Duration(minutes: 60),
          ),
        );
        await tester.pump();

        final PlayerQualityPreset preset720p4m = PlayerQualityPresetCatalog
            .allPresets
            .firstWhere((PlayerQualityPreset p) => p.id == '720p_4m');

        await container
            .read(playerSessionProvider(intent).notifier)
            .selectQualityPreset(preset720p4m);
        await tester.pump();

        expect(playbackService.stoppedRequests, hasLength(1));
        expect(
          playbackService.stoppedRequests.first.playSessionId,
          'session-1',
        );

        expect(playbackService.playbackInfoRequests, hasLength(2));
        final GetJellyfinPlaybackInfoRequest switchReq =
            playbackService.playbackInfoRequests.last;
        expect(switchReq.maxStreamingBitrate, 4000000);
        expect(switchReq.maxVideoHeight, 720);
        expect(switchReq.forceTranscoding, isTrue);
        expect(
          switchReq.startTimeTicks,
          const Duration(minutes: 5).inMicroseconds * 10,
        );

        expect(engine.openMediaRequests, hasLength(2));
        expect(
          engine.openMediaRequests.last.streamUrl,
          'https://media.example.com/videos/movie-q/master.m3u8',
        );
        expect(
          engine.openMediaRequests.last.startPosition,
          const Duration(minutes: 5),
        );
        expect(engine.openMediaRequests.last.autoPlay, isTrue);

        final PlayerSessionViewState viewState = container.read(
          playerSessionProvider(intent),
        );
        expect(viewState.selectedQualityPreset, preset720p4m);
        expect(
          viewState.activeSource?.resolvedPlayMethod,
          JellyfinPlaybackMethod.transcode,
        );
        expect(viewState.isSwitchingStream, isFalse);
      },
    );

    // Context: Playback is paused at 03:00 and user selects a manual quality preset.
    // Expected result: Opens the replacement HLS stream with autoPlay=false and keeps playback paused.
    testWidgets(
      'selectQualityPreset_whilePaused_opensNewStreamWithAutoPlayFalse',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-paused',
          title: 'Paused Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        engine.emitState(
          engine.currentState.copyWith(
            status: PlayerEngineStatus.paused,
            position: const Duration(minutes: 3),
            duration: const Duration(minutes: 60),
          ),
        );
        await tester.pump();

        final PlayerQualityPreset preset720p4m = PlayerQualityPresetCatalog
            .allPresets
            .firstWhere((PlayerQualityPreset p) => p.id == '720p_4m');

        await container
            .read(playerSessionProvider(intent).notifier)
            .selectQualityPreset(preset720p4m);
        await tester.pump();

        expect(engine.openMediaRequests.last.autoPlay, isFalse);
        expect(
          engine.openMediaRequests.last.startPosition,
          const Duration(minutes: 3),
        );
        expect(
          container.read(playerSessionProvider(intent)).isPlaying,
          isFalse,
        );
      },
    );

    // Context: Playback is currently transcoded under a manual quality cap and user selects Auto (null).
    // Expected result: Renegotiates PlaybackInfo with null bitrate/height and forceTranscoding=false, restoring Direct Play.
    testWidgets('selectQualityPreset_backToAuto_restoresDirectPlay', (
      WidgetTester tester,
    ) async {
      final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
      final FakeJellyfinPlaybackService playbackService =
          FakeJellyfinPlaybackService();
      final FakePlayerDeviceControlService deviceControls =
          FakePlayerDeviceControlService();
      final ProviderContainer container = createContainer(
        engine: engine,
        playbackService: playbackService,
        deviceControls: deviceControls,
      );
      addTearDown(() async {
        container.dispose();
        await deviceControls.dispose();
      });

      const MediaPlaybackIntent intent = MediaPlaybackIntent(
        itemId: 'movie-auto',
        title: 'Auto Restore Movie',
        isSeries: false,
      );
      final ProviderSubscription<PlayerSessionViewState> sub = container.listen(
        playerSessionProvider(intent),
        (_, _) {},
      );
      addTearDown(sub.close);

      await tester.pump();
      await tester.pump();

      final PlayerSessionNotifier notifier = container.read(
        playerSessionProvider(intent).notifier,
      );
      final PlayerQualityPreset preset720p4m = PlayerQualityPresetCatalog
          .allPresets
          .firstWhere((PlayerQualityPreset p) => p.id == '720p_4m');

      await notifier.selectQualityPreset(preset720p4m);
      await tester.pump();
      expect(
        container
            .read(playerSessionProvider(intent))
            .activeSource
            ?.resolvedPlayMethod,
        JellyfinPlaybackMethod.transcode,
      );

      await notifier.selectQualityPreset(null);
      await tester.pump();

      final GetJellyfinPlaybackInfoRequest autoReq =
          playbackService.playbackInfoRequests.last;
      expect(autoReq.maxStreamingBitrate, isNull);
      expect(autoReq.maxVideoHeight, isNull);
      expect(autoReq.forceTranscoding, isFalse);

      final PlayerSessionViewState viewState = container.read(
        playerSessionProvider(intent),
      );
      expect(viewState.selectedQualityPreset, isNull);
      expect(
        viewState.activeSource?.resolvedPlayMethod,
        JellyfinPlaybackMethod.directPlay,
      );
    });

    // Context: User triggers two quality switches in rapid succession where the first PlaybackInfo response arrives after the second.
    // Expected result: The superseded first response is ignored (and its PlaySessionId stopped best-effort), while only the latest preset is applied.
    testWidgets(
      'selectQualityPreset_rapidConsecutiveSwitches_ignoresSupersededGeneration',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final Completer<ObjectResult<JellyfinPlaybackInfo>>
        firstSwitchCompleter = Completer<ObjectResult<JellyfinPlaybackInfo>>();
        final Completer<ObjectResult<JellyfinPlaybackInfo>>
        secondSwitchCompleter = Completer<ObjectResult<JellyfinPlaybackInfo>>();
        int callIndex = 0;

        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService(
              playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) {
                callIndex += 1;
                if (callIndex == 1) {
                  return Future<ObjectResult<JellyfinPlaybackInfo>>.value(
                    ObjectResult<JellyfinPlaybackInfo>.success(
                      actionType: request.actionType,
                      data: JellyfinPlaybackInfo(
                        playSessionId: 'session-initial',
                        sources: <JellyfinPlaybackSource>[
                          JellyfinPlaybackSource(
                            mediaSourceId: 'src-4k',
                            name: '4K',
                            resolvedPlayMethod:
                                JellyfinPlaybackMethod.directPlay,
                            resolvedStreamUrl:
                                'https://media.example.com/Videos/rapid/stream',
                            supportsDirectPlay: true,
                            videoWidth: 3840,
                            videoHeight: 2160,
                            bitrate: 50000000,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                if (callIndex == 2) {
                  return firstSwitchCompleter.future;
                }
                return secondSwitchCompleter.future;
              },
            );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-rapid',
          title: 'Rapid Switch Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(intent).notifier,
        );
        final PlayerQualityPreset preset1080p = PlayerQualityPresetCatalog
            .allPresets
            .firstWhere((PlayerQualityPreset p) => p.id == '1080p_10m');
        final PlayerQualityPreset preset480p = PlayerQualityPresetCatalog
            .allPresets
            .firstWhere((PlayerQualityPreset p) => p.id == '480p_3m');

        final Future<void> firstFuture = notifier.selectQualityPreset(
          preset1080p,
        );
        await tester.pump();
        final Future<void> secondFuture = notifier.selectQualityPreset(
          preset480p,
        );
        await tester.pump();

        // Complete the second (newer) switch first.
        secondSwitchCompleter.complete(
          ObjectResult<JellyfinPlaybackInfo>.success(
            actionType: ResultActionType.fetch,
            data: JellyfinPlaybackInfo(
              playSessionId: 'session-480p',
              sources: <JellyfinPlaybackSource>[
                JellyfinPlaybackSource(
                  mediaSourceId: 'src-4k',
                  name: '4K',
                  resolvedPlayMethod: JellyfinPlaybackMethod.transcode,
                  resolvedStreamUrl:
                      'https://media.example.com/videos/rapid/480p.m3u8',
                  transcodingUrl:
                      'https://media.example.com/videos/rapid/480p.m3u8',
                  supportsTranscoding: true,
                ),
              ],
            ),
          ),
        );
        await secondFuture;
        await tester.pump();

        // Now complete the superseded first switch.
        firstSwitchCompleter.complete(
          ObjectResult<JellyfinPlaybackInfo>.success(
            actionType: ResultActionType.fetch,
            data: JellyfinPlaybackInfo(
              playSessionId: 'session-1080p-stale',
              sources: <JellyfinPlaybackSource>[
                JellyfinPlaybackSource(
                  mediaSourceId: 'src-4k',
                  name: '4K',
                  resolvedPlayMethod: JellyfinPlaybackMethod.transcode,
                  resolvedStreamUrl:
                      'https://media.example.com/videos/rapid/1080p.m3u8',
                  transcodingUrl:
                      'https://media.example.com/videos/rapid/1080p.m3u8',
                  supportsTranscoding: true,
                ),
              ],
            ),
          ),
        );
        await firstFuture;
        await tester.pump();

        expect(
          container
              .read(playerSessionProvider(intent))
              .selectedQualityPreset
              ?.id,
          '480p_3m',
        );
        expect(
          engine.openMediaRequests.last.streamUrl,
          'https://media.example.com/videos/rapid/480p.m3u8',
        );
        expect(
          playbackService.stoppedRequests.map((r) => r.playSessionId),
          contains('session-1080p-stale'),
        );
      },
    );

    // Context: Renegotiating a quality preset fails with a server error (HTTP 500 / failure).
    // Expected result: Rolls back to the previous working Direct Play stream and sets transientNoticeKind to qualitySwitchFailedRolledBack.
    testWidgets(
      'selectQualityPreset_serverError_rollsBackToPreviousStreamAndShowsNotice',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        int requestCount = 0;
        final FakeJellyfinPlaybackService
        playbackService = FakeJellyfinPlaybackService(
          playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async {
            requestCount += 1;
            if (requestCount == 1) {
              return ObjectResult<JellyfinPlaybackInfo>.success(
                actionType: request.actionType,
                data: JellyfinPlaybackInfo(
                  playSessionId: 'session-ok',
                  sources: <JellyfinPlaybackSource>[
                    JellyfinPlaybackSource(
                      mediaSourceId: 'src-ok',
                      name: 'Original',
                      resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
                      resolvedStreamUrl:
                          'https://media.example.com/Videos/err/stream',
                      supportsDirectPlay: true,
                    ),
                  ],
                ),
              );
            }
            return ObjectResult<JellyfinPlaybackInfo>.failure(
              actionType: request.actionType,
              error: const OpenfinError(
                code: OpenfinErrorCodes.jellyfinUnexpectedResponse,
                localizationKey:
                    OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse,
                technicalMessage: 'HTTP 500 Internal Server Error',
              ),
            );
          },
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-err',
          title: 'Server Error Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerQualityPreset preset720p4m = PlayerQualityPresetCatalog
            .allPresets
            .firstWhere((PlayerQualityPreset p) => p.id == '720p_4m');

        await container
            .read(playerSessionProvider(intent).notifier)
            .selectQualityPreset(preset720p4m);
        await tester.pump();

        final PlayerSessionViewState viewState = container.read(
          playerSessionProvider(intent),
        );
        expect(viewState.selectedQualityPreset, isNull);
        expect(viewState.activeSource?.mediaSourceId, 'src-ok');
        expect(viewState.errorKind, isNull);
        expect(
          viewState.transientNoticeKind,
          PlayerTransientNoticeKind.qualitySwitchFailedRolledBack,
        );
        expect(
          engine.openMediaRequests.last.streamUrl,
          'https://media.example.com/Videos/err/stream',
        );
      },
    );

    // Context: Renegotiating a quality preset fails with HTTP 403 Forbidden (jellyfinInsufficientPermissions).
    // Expected result: Rolls back to the previous stream and displays transcodingNotPermittedRolledBack without escalating to sessionExpired.
    testWidgets(
      'selectQualityPreset_forbidden403_rollsBackWithTranscodingNotPermittedNotice',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        int requestCount = 0;
        final FakeJellyfinPlaybackService
        playbackService = FakeJellyfinPlaybackService(
          playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async {
            requestCount += 1;
            if (requestCount == 1) {
              return ObjectResult<JellyfinPlaybackInfo>.success(
                actionType: request.actionType,
                data: JellyfinPlaybackInfo(
                  playSessionId: 'session-ok',
                  sources: <JellyfinPlaybackSource>[
                    JellyfinPlaybackSource(
                      mediaSourceId: 'src-ok',
                      name: 'Original',
                      resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
                      resolvedStreamUrl:
                          'https://media.example.com/Videos/403/stream',
                      supportsDirectPlay: true,
                    ),
                  ],
                ),
              );
            }
            return ObjectResult<JellyfinPlaybackInfo>.failure(
              actionType: request.actionType,
              status: ResultStatus.unauthorized,
              error: const OpenfinError(
                code: OpenfinErrorCodes.jellyfinInsufficientPermissions,
                localizationKey: OpenfinErrorLocalizationKeys
                    .jellyfinInsufficientPermissions,
                technicalMessage: 'User is not allowed to transcode (HTTP 403)',
              ),
            );
          },
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-403',
          title: 'Forbidden Transcode Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerQualityPreset preset720p4m = PlayerQualityPresetCatalog
            .allPresets
            .firstWhere((PlayerQualityPreset p) => p.id == '720p_4m');

        await container
            .read(playerSessionProvider(intent).notifier)
            .selectQualityPreset(preset720p4m);
        await tester.pump();

        final PlayerSessionViewState viewState = container.read(
          playerSessionProvider(intent),
        );
        expect(viewState.errorKind, isNull);
        expect(viewState.selectedQualityPreset, isNull);
        expect(
          viewState.transientNoticeKind,
          PlayerTransientNoticeKind.transcodingNotPermittedRolledBack,
        );
      },
    );

    // Context: Playback is at 02:10:00 on a 4K version with a 4K 40 Mbps preset and French audio selected; user switches to a shorter 720p cut (01:40:00).
    // Expected result: Clamps startPosition to the shorter cut's runtime, preserves French audio language by languageCode, resets the invalid 4K preset to Auto, and shows qualityResetToAutoForVersion notice.
    testWidgets(
      'selectMediaSource_shorterCut_clampsPositionPreservesLanguageAndResetsInvalidQualityCap',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        const int ticksPerSecond = 10000000;
        const int longCutTicks = 7800 * ticksPerSecond; // 02:10:00
        const int shortCutTicks = 6000 * ticksPerSecond; // 01:40:00

        final JellyfinPlaybackSource long4kSource = JellyfinPlaybackSource(
          mediaSourceId: 'src-4k-extended',
          name: '4K Extended Cut',
          resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
          resolvedStreamUrl: 'https://media.example.com/Videos/cut/4k',
          directPlayUrl: 'https://media.example.com/Videos/cut/4k',
          transcodingUrl: 'https://media.example.com/videos/cut/4k.m3u8',
          supportsDirectPlay: true,
          supportsTranscoding: true,
          videoWidth: 3840,
          videoHeight: 2160,
          bitrate: 60000000,
          runTimeTicks: longCutTicks,
          defaultAudioStreamIndex: 1,
          audioTracks: const <JellyfinMediaStreamTrack>[
            JellyfinMediaStreamTrack(
              index: 1,
              isAudio: true,
              isSubtitle: false,
              displayTitle: 'English',
              languageCode: 'eng',
              isDefault: true,
            ),
            JellyfinMediaStreamTrack(
              index: 2,
              isAudio: true,
              isSubtitle: false,
              displayTitle: 'French',
              languageCode: 'fre',
            ),
          ],
        );

        final JellyfinPlaybackSource short720pSource = JellyfinPlaybackSource(
          mediaSourceId: 'src-720p-theatrical',
          name: '720p Theatrical Cut',
          resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
          resolvedStreamUrl: 'https://media.example.com/Videos/cut/720p',
          directPlayUrl: 'https://media.example.com/Videos/cut/720p',
          transcodingUrl: 'https://media.example.com/videos/cut/720p.m3u8',
          supportsDirectPlay: true,
          supportsTranscoding: true,
          videoWidth: 1280,
          videoHeight: 720,
          bitrate: 4000000,
          runTimeTicks: shortCutTicks,
          defaultAudioStreamIndex: 1,
          audioTracks: const <JellyfinMediaStreamTrack>[
            JellyfinMediaStreamTrack(
              index: 1,
              isAudio: true,
              isSubtitle: false,
              displayTitle: 'English',
              languageCode: 'eng',
              isDefault: true,
            ),
            JellyfinMediaStreamTrack(
              index: 6,
              isAudio: true,
              isSubtitle: false,
              displayTitle: 'French',
              languageCode: 'fre',
            ),
          ],
        );

        int sessionCounter = 0;
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService(
              playbackInfoHandler:
                  (GetJellyfinPlaybackInfoRequest request) async {
                    sessionCounter += 1;
                    return ObjectResult<JellyfinPlaybackInfo>.success(
                      actionType: request.actionType,
                      data: JellyfinPlaybackInfo(
                        playSessionId: 'session-cut-$sessionCounter',
                        sources: <JellyfinPlaybackSource>[
                          long4kSource,
                          short720pSource,
                        ],
                      ),
                    );
                  },
            );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-cut',
          title: 'Director Cut Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(intent).notifier,
        );
        await notifier.selectAudioTrack(2); // French
        final PlayerQualityPreset preset4k40m = PlayerQualityPresetCatalog
            .allPresets
            .firstWhere((PlayerQualityPreset p) => p.id == '2160p_40m');
        await notifier.selectQualityPreset(preset4k40m);
        await tester.pump();

        // Advance past the shorter cut's 01:40:00 duration.
        engine.emitState(
          engine.currentState.copyWith(
            status: PlayerEngineStatus.playing,
            position: const Duration(hours: 2, minutes: 5),
            duration: const Duration(hours: 2, minutes: 10),
          ),
        );
        await tester.pump();

        await notifier.selectMediaSource('src-720p-theatrical');
        await tester.pump();

        final PlayerSessionViewState viewState = container.read(
          playerSessionProvider(intent),
        );
        expect(viewState.activeSource?.mediaSourceId, 'src-720p-theatrical');
        expect(viewState.selectedQualityPreset, isNull);
        expect(viewState.activeAudioStreamIndex, 6);
        expect(
          viewState.transientNoticeKind,
          PlayerTransientNoticeKind.qualityResetToAutoForVersion,
        );
        expect(
          engine.openMediaRequests.last.startPosition,
          lessThanOrEqualTo(const Duration(seconds: 6000)),
        );
      },
    );

    // Context: User has an active 720p · 4 Mbps quality cap and preselected mediaSourceId on S01E01, then triggers playNextEpisodeNow to S01E02.
    // Expected result: S01E02 preserves the active 720p · 4 Mbps quality cap while clearing the previous episode's mediaSourceId.
    testWidgets(
      'playNextEpisodeNow_activeQualityCap_preservesCapAndClearsMediaSourceId',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService
        playbackService = FakeJellyfinPlaybackService(
          playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async {
            return ObjectResult<JellyfinPlaybackInfo>.success(
              actionType: request.actionType,
              data: JellyfinPlaybackInfo(
                playSessionId: 'session-${request.itemId}',
                sources: <JellyfinPlaybackSource>[
                  JellyfinPlaybackSource(
                    mediaSourceId: 'src-${request.itemId}',
                    name: '1080p',
                    resolvedPlayMethod: request.maxStreamingBitrate != null
                        ? JellyfinPlaybackMethod.transcode
                        : JellyfinPlaybackMethod.directPlay,
                    resolvedStreamUrl:
                        'https://media.example.com/videos/${request.itemId}/master.m3u8',
                    supportsDirectPlay: true,
                    supportsTranscoding: true,
                    videoWidth: 1920,
                    videoHeight: 1080,
                    bitrate: 10000000,
                  ),
                ],
              ),
            );
          },
          nextEpisode: const JellyfinNextEpisodeTarget(
            episodeId: 'ep-next-2',
            seriesId: 'series-cap',
            title: 'Episode Two',
            seasonNumber: 1,
            episodeNumber: 2,
          ),
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent ep1Intent = MediaPlaybackIntent(
          itemId: 'series-cap',
          episodeId: 'ep-prev-1',
          title: 'Episode One',
          isSeries: true,
          seasonNumber: 1,
          episodeNumber: 1,
          mediaSourceId: 'src-ep-prev-1',
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(ep1Intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(ep1Intent).notifier,
        );
        final PlayerQualityPreset preset720p4m = PlayerQualityPresetCatalog
            .allPresets
            .firstWhere((PlayerQualityPreset p) => p.id == '720p_4m');
        await notifier.selectQualityPreset(preset720p4m);
        await tester.pump();

        await notifier.playNextEpisodeNow();
        await tester.pump();
        await tester.pump();

        final GetJellyfinPlaybackInfoRequest ep2Request =
            playbackService.playbackInfoRequests.last;
        expect(ep2Request.itemId, 'ep-next-2');
        expect(ep2Request.mediaSourceId, isNull);
        expect(ep2Request.maxStreamingBitrate, 4000000);
        expect(ep2Request.maxVideoHeight, 720);
        expect(
          container
              .read(playerSessionProvider(ep1Intent))
              .selectedQualityPreset,
          preset720p4m,
        );
      },
    );

    // Context: User is playing a 4K version with an active 4K 40 Mbps preset and switches to a lower-tier 720p version, triggering an automatic Auto renegotiation whose getPlaybackInfo call fails.
    // Expected result: Rolls back to the previous working 4K source and 4K 40 Mbps preset, reopens the previous stream, and displays PlayerTransientNoticeKind.versionSwitchFailedRolledBack.
    testWidgets(
      'selectMediaSource_autoRenegotiationFailsAfterPresetReset_rollsBackToPreviousStreamAndShowsNotice',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final JellyfinPlaybackSource source4k = JellyfinPlaybackSource(
          mediaSourceId: 'src-4k',
          name: '4K Remux',
          resolvedPlayMethod: JellyfinPlaybackMethod.transcode,
          resolvedStreamUrl: 'https://media.example.com/videos/rb/4k.m3u8',
          directPlayUrl: 'https://media.example.com/Videos/rb/4k',
          transcodingUrl: 'https://media.example.com/videos/rb/4k.m3u8',
          supportsDirectPlay: true,
          supportsTranscoding: true,
          videoWidth: 3840,
          videoHeight: 2160,
          bitrate: 60000000,
        );
        final JellyfinPlaybackSource source720p = JellyfinPlaybackSource(
          mediaSourceId: 'src-720p',
          name: '720p Web-DL',
          resolvedPlayMethod: JellyfinPlaybackMethod.transcode,
          resolvedStreamUrl: 'https://media.example.com/videos/rb/720p.m3u8',
          directPlayUrl: 'https://media.example.com/Videos/rb/720p',
          transcodingUrl: 'https://media.example.com/videos/rb/720p.m3u8',
          supportsDirectPlay: true,
          supportsTranscoding: true,
          videoWidth: 1280,
          videoHeight: 720,
          bitrate: 4000000,
        );

        int requestNumber = 0;
        final FakeJellyfinPlaybackService
        playbackService = FakeJellyfinPlaybackService(
          playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async {
            requestNumber += 1;
            // 1: initial load, 2: select 4K 40 Mbps preset,
            // 3: version switch to 720p (still with 4K preset -> triggers Auto reset),
            // 4: follow-up Auto renegotiation for 720p -> fails.
            if (requestNumber == 4) {
              return ObjectResult<JellyfinPlaybackInfo>.failure(
                actionType: request.actionType,
                status: ResultStatus.offline,
                error: const OpenfinError(
                  code: OpenfinErrorCodes.jellyfinUnexpectedResponse,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse,
                  technicalMessage: 'Auto renegotiation failed',
                ),
              );
            }
            return ObjectResult<JellyfinPlaybackInfo>.success(
              actionType: request.actionType,
              data: JellyfinPlaybackInfo(
                playSessionId: 'session-rb-$requestNumber',
                sources: <JellyfinPlaybackSource>[source4k, source720p],
              ),
            );
          },
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-auto-fail',
          title: 'Auto Rollback Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(intent).notifier,
        );
        final PlayerQualityPreset preset4k40m = PlayerQualityPresetCatalog
            .allPresets
            .firstWhere((PlayerQualityPreset p) => p.id == '2160p_40m');
        await notifier.selectQualityPreset(preset4k40m);
        await tester.pump();

        await notifier.selectMediaSource('src-720p');
        await tester.pump();

        expect(playbackService.playbackInfoRequests, hasLength(4));
        expect(
          playbackService.playbackInfoRequests.last.maxStreamingBitrate,
          isNull,
        );
        expect(
          playbackService.stoppedRequests.map((r) => r.playSessionId),
          contains('session-rb-3'),
        );

        final PlayerSessionViewState viewState = container.read(
          playerSessionProvider(intent),
        );
        expect(viewState.activeSource?.mediaSourceId, 'src-4k');
        expect(viewState.selectedQualityPreset, preset4k40m);
        expect(viewState.isSwitchingStream, isFalse);
        expect(viewState.errorKind, isNull);
        expect(
          viewState.transientNoticeKind,
          PlayerTransientNoticeKind.versionSwitchFailedRolledBack,
        );
        expect(
          engine.openMediaRequests.last.streamUrl,
          'https://media.example.com/videos/rb/4k.m3u8',
        );
      },
    );

    // Context: Playback launches with autoRenderFirstFrame=false so stream
    // negotiation and openMedia complete before the decoder paints frame 1.
    // Expected result: isLaunchBackdropVisible remains true after PlaybackInfo
    // and openMedia until the engine emits hasRenderedFirstFrame=true, then
    // flips to false.
    testWidgets(
      'loadIntent_deferredFirstFrame_keepsLaunchBackdropUntilFirstFrameRendered',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine(
          autoRenderFirstFrame: false,
        );
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-launch',
          title: 'Dune',
          isSeries: false,
          backdropUrl:
              'https://media.example.com/jellyfin/Items/movie-launch/Images/Backdrop/0',
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionViewState awaitingState = container.read(
          playerSessionProvider(intent),
        );
        expect(awaitingState.isInitializing, isFalse);
        expect(awaitingState.isAwaitingFirstFrame, isTrue);
        expect(awaitingState.isLaunchBackdropVisible, isTrue);

        // Engine renders first video frame -> launch backdrop dismisses.
        engine.emitState(
          engine.currentState.copyWith(hasRenderedFirstFrame: true),
        );
        await tester.pump();

        final PlayerSessionViewState readyState = container.read(
          playerSessionProvider(intent),
        );
        expect(readyState.isAwaitingFirstFrame, isFalse);
        expect(readyState.isLaunchBackdropVisible, isFalse);
      },
    );

    // Context: User is playing a TV episode whose first frame has rendered,
    // then triggers Next Episode and Previous Episode navigation.
    // Expected result: Both transitions re-engage isLaunchBackdropVisible and
    // preserve activeIntent.backdropUrl until the incoming episode renders its
    // first video frame.
    testWidgets(
      'episodeNavigation_nextAndPreviousEpisode_reengagesLaunchBackdropAndPreservesBackdropUrl',
      (WidgetTester tester) async {
        const String seriesBackdropUrl =
            'https://media.example.com/jellyfin/Items/series-nav/Images/Backdrop/0';
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine(
          autoRenderFirstFrame: false,
        );
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService(
              previousEpisode: const JellyfinNextEpisodeTarget(
                episodeId: 'ep-1',
                seriesId: 'series-nav',
                seriesTitle: 'Severance',
                title: 'Good News About Hell',
                seasonNumber: 1,
                episodeNumber: 1,
              ),
              nextEpisode: const JellyfinNextEpisodeTarget(
                episodeId: 'ep-3',
                seriesId: 'series-nav',
                seriesTitle: 'Severance',
                title: 'In Perpetuity',
                seasonNumber: 1,
                episodeNumber: 3,
              ),
            );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent ep2Intent = MediaPlaybackIntent(
          itemId: 'series-nav',
          episodeId: 'ep-2',
          title: 'Severance',
          isSeries: true,
          seasonNumber: 1,
          episodeNumber: 2,
          backdropUrl: seriesBackdropUrl,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(ep2Intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        // First episode renders frame 1.
        engine.emitState(
          engine.currentState.copyWith(hasRenderedFirstFrame: true),
        );
        await tester.pump();
        expect(
          container
              .read(playerSessionProvider(ep2Intent))
              .isLaunchBackdropVisible,
          isFalse,
        );

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(ep2Intent).notifier,
        );

        // Next Episode transition re-engages launch backdrop and preserves backdropUrl.
        await notifier.playNextEpisodeNow();
        await tester.pump();
        await tester.pump();

        final PlayerSessionViewState nextPendingState = container.read(
          playerSessionProvider(ep2Intent),
        );
        expect(nextPendingState.activeIntent.episodeId, 'ep-3');
        expect(nextPendingState.activeIntent.backdropUrl, seriesBackdropUrl);
        expect(nextPendingState.isLaunchBackdropVisible, isTrue);

        engine.emitState(
          engine.currentState.copyWith(hasRenderedFirstFrame: true),
        );
        await tester.pump();
        expect(
          container
              .read(playerSessionProvider(ep2Intent))
              .isLaunchBackdropVisible,
          isFalse,
        );

        // Previous Episode transition re-engages launch backdrop and preserves backdropUrl.
        await notifier.playPreviousEpisodeNow();
        await tester.pump();
        await tester.pump();

        final PlayerSessionViewState prevPendingState = container.read(
          playerSessionProvider(ep2Intent),
        );
        expect(prevPendingState.activeIntent.episodeId, 'ep-1');
        expect(prevPendingState.activeIntent.backdropUrl, seriesBackdropUrl);
        expect(prevPendingState.isLaunchBackdropVisible, isTrue);

        engine.emitState(
          engine.currentState.copyWith(hasRenderedFirstFrame: true),
        );
        await tester.pump();
        expect(
          container
              .read(playerSessionProvider(ep2Intent))
              .isLaunchBackdropVisible,
          isFalse,
        );
      },
    );

    // Context: Initial PlaybackInfo fails with an offline fatal error, and the
    // user subsequently taps Retry once the server recovers.
    // Expected result: Error state hides isLaunchBackdropVisible; Retry clears
    // errorKind and re-engages isLaunchBackdropVisible until first frame renders.
    testWidgets(
      'retryPlayback_afterFatalError_clearsErrorAndReengagesLaunchBackdrop',
      (WidgetTester tester) async {
        int attempt = 0;
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine(
          autoRenderFirstFrame: false,
        );
        final FakeJellyfinPlaybackService
        playbackService = FakeJellyfinPlaybackService(
          playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async {
            attempt += 1;
            if (attempt == 1) {
              return ObjectResult<JellyfinPlaybackInfo>.failure(
                actionType: request.actionType,
                status: ResultStatus.offline,
                error: const OpenfinError(
                  code: OpenfinErrorCodes.jellyfinServerUnreachable,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
                  technicalMessage: 'Server offline',
                ),
              );
            }
            return ObjectResult<JellyfinPlaybackInfo>.success(
              actionType: request.actionType,
              data: JellyfinPlaybackInfo(
                playSessionId: 'session-retry',
                sources: <JellyfinPlaybackSource>[
                  JellyfinPlaybackSource(
                    mediaSourceId: 'src-retry',
                    name: 'Direct Play',
                    resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
                    resolvedStreamUrl:
                        'https://media.example.com/Videos/movie-retry/stream',
                    directPlayUrl:
                        'https://media.example.com/Videos/movie-retry/stream',
                    supportsDirectPlay: true,
                  ),
                ],
              ),
            );
          },
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-retry',
          title: 'Retry Movie',
          isSeries: false,
          backdropUrl:
              'https://media.example.com/jellyfin/Items/movie-retry/Images/Backdrop/0',
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionViewState errorState = container.read(
          playerSessionProvider(intent),
        );
        expect(errorState.errorKind, PlayerSessionErrorKind.networkUnavailable);
        expect(errorState.isLaunchBackdropVisible, isFalse);

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(intent).notifier,
        );
        await notifier.retryPlayback();
        await tester.pump();
        await tester.pump();

        final PlayerSessionViewState retryingState = container.read(
          playerSessionProvider(intent),
        );
        expect(retryingState.errorKind, isNull);
        expect(retryingState.isLaunchBackdropVisible, isTrue);

        engine.emitState(
          engine.currentState.copyWith(hasRenderedFirstFrame: true),
        );
        await tester.pump();
        expect(
          container.read(playerSessionProvider(intent)).isLaunchBackdropVisible,
          isFalse,
        );
      },
    );

    // Context: Video playback has rendered its first frame, then undergoes
    // pause, mid-stream network rebuffering, and a quality/version switch.
    // Expected result: None of these mid-playback transitions ever re-show
    // isLaunchBackdropVisible.
    testWidgets(
      'midPlaybackEvents_pauseRebufferAndQualityVersionSwitch_neverReshowLaunchBackdrop',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine(
          autoRenderFirstFrame: false,
        );
        final Completer<ObjectResult<JellyfinPlaybackInfo>> switchCompleter =
            Completer<ObjectResult<JellyfinPlaybackInfo>>();
        int infoCallCount = 0;
        final JellyfinPlaybackSource source4k = JellyfinPlaybackSource(
          mediaSourceId: 'src-4k',
          name: '4K Remux',
          resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
          resolvedStreamUrl: 'https://media.example.com/Videos/m/4k',
          directPlayUrl: 'https://media.example.com/Videos/m/4k',
          transcodingUrl: 'https://media.example.com/videos/m/4k.m3u8',
          supportsDirectPlay: true,
          supportsTranscoding: true,
          videoWidth: 3840,
          videoHeight: 2160,
          bitrate: 40000000,
        );
        final JellyfinPlaybackSource source1080p = JellyfinPlaybackSource(
          mediaSourceId: 'src-1080p',
          name: '1080p Web-DL',
          resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
          resolvedStreamUrl: 'https://media.example.com/Videos/m/1080p',
          directPlayUrl: 'https://media.example.com/Videos/m/1080p',
          transcodingUrl: 'https://media.example.com/videos/m/1080p.m3u8',
          supportsDirectPlay: true,
          supportsTranscoding: true,
          videoWidth: 1920,
          videoHeight: 1080,
          bitrate: 10000000,
        );

        final FakeJellyfinPlaybackService
        playbackService = FakeJellyfinPlaybackService(
          playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async {
            infoCallCount += 1;
            if (infoCallCount == 2) {
              return switchCompleter.future;
            }
            return ObjectResult<JellyfinPlaybackInfo>.success(
              actionType: request.actionType,
              data: JellyfinPlaybackInfo(
                playSessionId: 'session-mid',
                sources: <JellyfinPlaybackSource>[source4k, source1080p],
              ),
            );
          },
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-mid',
          title: 'Mid Playback Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        // First frame renders.
        engine.emitState(
          engine.currentState.copyWith(hasRenderedFirstFrame: true),
        );
        await tester.pump();
        expect(
          container.read(playerSessionProvider(intent)).isLaunchBackdropVisible,
          isFalse,
        );

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(intent).notifier,
        );

        // 1. Mid-playback pause.
        await notifier.togglePlayPause();
        await tester.pump();
        expect(
          container.read(playerSessionProvider(intent)).isLaunchBackdropVisible,
          isFalse,
        );

        // 2. Mid-playback network rebuffering.
        engine.emitState(
          engine.currentState.copyWith(
            status: PlayerEngineStatus.buffering,
            hasRenderedFirstFrame: true,
          ),
        );
        await tester.pump();
        expect(
          container.read(playerSessionProvider(intent)).isLaunchBackdropVisible,
          isFalse,
        );

        // 3. In-flight quality/version switch (isSwitchingStream=true).
        final Future<void> switchFuture = notifier.selectMediaSource(
          'src-1080p',
        );
        await tester.pump();

        final PlayerSessionViewState switchingState = container.read(
          playerSessionProvider(intent),
        );
        expect(switchingState.isSwitchingStream, isTrue);
        expect(switchingState.isLaunchBackdropVisible, isFalse);

        switchCompleter.complete(
          ObjectResult<JellyfinPlaybackInfo>.success(
            actionType: ResultActionType.fetch,
            data: JellyfinPlaybackInfo(
              playSessionId: 'session-mid-2',
              sources: <JellyfinPlaybackSource>[source4k, source1080p],
            ),
          ),
        );
        await switchFuture;
        await tester.pump();
        expect(
          container.read(playerSessionProvider(intent)).isLaunchBackdropVisible,
          isFalse,
        );
      },
    );

    // Context: Playback is launching while either an active Cast receiver is
    // connected or the host OS enters Picture-in-Picture mode.
    // Expected result: isLaunchBackdropVisible stays false in both Active Cast
    // and Picture-in-Picture modes.
    testWidgets('launchBackdropVisibility_activeCastAndPip_remainsFalse', (
      WidgetTester tester,
    ) async {
      final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine(
        autoRenderFirstFrame: false,
      );
      final FakeJellyfinPlaybackService playbackService =
          FakeJellyfinPlaybackService();
      final FakePlayerDeviceControlService deviceControls =
          FakePlayerDeviceControlService();
      final FakePlayerCastService castService = FakePlayerCastService();
      final ProviderContainer container = createContainer(
        engine: engine,
        playbackService: playbackService,
        deviceControls: deviceControls,
        castService: castService,
      );
      addTearDown(() async {
        container.dispose();
        await deviceControls.dispose();
        await castService.dispose();
      });

      const MediaPlaybackIntent intent = MediaPlaybackIntent(
        itemId: 'movie-cast-pip',
        title: 'Cast PiP Movie',
        isSeries: false,
      );
      final ProviderSubscription<PlayerSessionViewState> sub = container.listen(
        playerSessionProvider(intent),
        (_, _) {},
      );
      addTearDown(sub.close);

      await tester.pump();
      await tester.pump();
      expect(
        container.read(playerSessionProvider(intent)).isLaunchBackdropVisible,
        isTrue,
      );

      // Entering PiP hides launch backdrop immediately.
      deviceControls.emitPipMode(true);
      await tester.pump();
      expect(
        container.read(playerSessionProvider(intent)).isLaunchBackdropVisible,
        isFalse,
      );

      // Exiting PiP restores launch backdrop while still awaiting first frame.
      deviceControls.emitPipMode(false);
      await tester.pump();
      expect(
        container.read(playerSessionProvider(intent)).isLaunchBackdropVisible,
        isTrue,
      );

      // Connecting a Cast receiver clears launch backdrop so Cast ambient canvas owns Layer 0.
      castService.emitSessionState(
        const CastSessionState(
          connectionState: CastConnectionState.connected,
          connectedDevice: CastDeviceDescriptor(
            id: 'cast-tv-1',
            name: 'Living Room TV',
            protocol: CastProtocolType.googleCast,
          ),
          playbackStatus: CastPlaybackStatus.playing,
        ),
      );
      await tester.pump();
      expect(container.read(playerSessionProvider(intent)).isCasting, isTrue);
      expect(
        container.read(playerSessionProvider(intent)).isLaunchBackdropVisible,
        isFalse,
      );
    });

    // Context: Playback is active and steady position/bufferedPosition ticks arrive while HUD is visible, then hidden, locked, and in PiP.
    // Expected result: Emits 0 PlayerSessionViewState rebuilds on steady ticks, updates timelineProgressListenable at throttled cadence when HUD is visible, and emits 0 timeline notifications when HUD is hidden, locked, or in PiP.
    testWidgets(
      'steadyPlaybackTicks_decoupledTimelineProgress_zeroStateRebuildsAndRespectsHudVisibility',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-steady-ticks',
          title: 'Steady Ticks',
          isSeries: false,
        );
        int stateEmissionCount = 0;
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {
              stateEmissionCount += 1;
            });
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(intent).notifier,
        );
        int timelineNotificationCount = 0;
        void onTimelineChanged() {
          timelineNotificationCount += 1;
        }

        notifier.timelineProgressListenable.addListener(onTimelineChanged);
        addTearDown(
          () => notifier.timelineProgressListenable.removeListener(
            onTimelineChanged,
          ),
        );

        // Wait past the 300ms wall-clock throttle interval so the next tick
        // triggers a timeline update.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 320)),
        );

        final int baselineStateEmissions = stateEmissionCount;
        // Emit 5 rapid steady position/buffer ticks inside one throttle window.
        for (int tick = 1; tick <= 5; tick += 1) {
          engine.emitState(
            engine.currentState.copyWith(
              position: Duration(seconds: tick),
              bufferedPosition: Duration(seconds: tick + 15),
            ),
          );
          await tester.pump();
        }

        // Zero Riverpod state emissions; throttled to 1 timeline update for
        // the burst.
        expect(stateEmissionCount, baselineStateEmissions);
        expect(timelineNotificationCount, 1);
        expect(notifier.timelineProgressListenable.value.elapsedLabel, '00:01');

        // Wait past throttle window and emit another tick while HUD is visible.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 320)),
        );
        engine.emitState(
          engine.currentState.copyWith(
            position: const Duration(seconds: 6),
            bufferedPosition: const Duration(seconds: 25),
          ),
        );
        await tester.pump();
        expect(stateEmissionCount, baselineStateEmissions);
        expect(timelineNotificationCount, 2);
        expect(notifier.timelineProgressListenable.value.elapsedLabel, '00:06');

        // Hide HUD -> zero timeline notifications on ticks.
        notifier.toggleHudVisibility();
        await tester.pump();
        final int countAfterHide = timelineNotificationCount;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 320)),
        );
        engine.emitState(
          engine.currentState.copyWith(position: const Duration(seconds: 12)),
        );
        await tester.pump();
        expect(timelineNotificationCount, countAfterHide);

        // Show HUD then lock controls -> zero timeline notifications on ticks.
        notifier.toggleHudVisibility();
        notifier.toggleControlsLock();
        await tester.pump();
        final int countAfterLock = timelineNotificationCount;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 320)),
        );
        engine.emitState(
          engine.currentState.copyWith(position: const Duration(seconds: 18)),
        );
        await tester.pump();
        expect(timelineNotificationCount, countAfterLock);

        // Unlock and enter PiP -> zero timeline notifications on ticks.
        notifier.toggleControlsLock();
        deviceControls.emitPipMode(true);
        await tester.pump();
        final int countAfterPip = timelineNotificationCount;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 320)),
        );
        engine.emitState(
          engine.currentState.copyWith(position: const Duration(seconds: 24)),
        );
        await tester.pump();
        expect(timelineNotificationCount, countAfterPip);
      },
    );

    // Context: User performs three rapid consecutive double-tap seeks (+10s each) and then pauses playback for 65 seconds.
    // Expected result: Rapid double-tap seeks coalesce into a single debounced Jellyfin seek progress POST after 600ms, and the 30s heartbeat timer stays paused while playback is paused.
    testWidgets(
      'doubleTapSeekAndPause_coalescesSeekProgressPostAndPauses30sHeartbeat',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
        });

        const MediaPlaybackIntent intent = MediaPlaybackIntent(
          itemId: 'movie-seek-debounce',
          title: 'Debounce Movie',
          isSeries: false,
        );
        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(intent).notifier,
        );

        // Three rapid double-tap seeks within 300ms (< 600ms debounce window).
        await notifier.seekRelativeSeconds(10, isDoubleTapGesture: true);
        await tester.pump(const Duration(milliseconds: 100));
        await notifier.seekRelativeSeconds(10, isDoubleTapGesture: true);
        await tester.pump(const Duration(milliseconds: 100));
        await notifier.seekRelativeSeconds(10, isDoubleTapGesture: true);
        await tester.pump(const Duration(milliseconds: 200));

        // Debounce window hasn't elapsed yet -> 0 seek POSTs so far.
        expect(
          playbackService.progressRequests
              .where(
                (ReportJellyfinPlaybackProgressRequest request) =>
                    request.eventName == JellyfinPlaybackProgressEvent.seek,
              )
              .length,
          0,
        );

        // Advance past 600ms debounce window -> exactly 1 coalesced seek POST.
        await tester.pump(const Duration(milliseconds: 450));
        final List<ReportJellyfinPlaybackProgressRequest> seekPosts =
            playbackService.progressRequests
                .where(
                  (ReportJellyfinPlaybackProgressRequest request) =>
                      request.eventName == JellyfinPlaybackProgressEvent.seek,
                )
                .toList();
        expect(seekPosts, hasLength(1));
        expect(
          seekPosts.single.positionTicks,
          const Duration(seconds: 30).inMicroseconds * 10,
        );

        // Pause playback -> 30s heartbeat timer must pause and send 0 timeupdate
        // POSTs over 65 seconds.
        await notifier.togglePlayPause();
        await tester.pump();
        final int timeUpdateCountBeforePause = playbackService.progressRequests
            .where(
              (ReportJellyfinPlaybackProgressRequest request) =>
                  request.eventName == JellyfinPlaybackProgressEvent.timeUpdate,
            )
            .length;

        await tester.pump(const Duration(seconds: 65));
        final int timeUpdateCountWhilePaused = playbackService.progressRequests
            .where(
              (ReportJellyfinPlaybackProgressRequest request) =>
                  request.eventName == JellyfinPlaybackProgressEvent.timeUpdate,
            )
            .length;
        expect(timeUpdateCountWhilePaused, timeUpdateCountBeforePause);

        // Resume playback -> 30s heartbeat resumes and fires after 30s.
        await notifier.togglePlayPause();
        await tester.pump(const Duration(seconds: 31));
        final int timeUpdateCountAfterResume = playbackService.progressRequests
            .where(
              (ReportJellyfinPlaybackProgressRequest request) =>
                  request.eventName == JellyfinPlaybackProgressEvent.timeUpdate,
            )
            .length;
        expect(
          timeUpdateCountAfterResume,
          greaterThan(timeUpdateCountBeforePause),
        );
      },
    );
  });
}
