import 'package:feature_player/feature_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../support/fake_jellyfin_playback_service.dart';
import '../../support/fake_openfin_player_engine.dart';
import '../../support/fake_openfin_player_engine_factory.dart';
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
  });
}
