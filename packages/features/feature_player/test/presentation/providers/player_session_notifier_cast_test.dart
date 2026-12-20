import 'dart:async';
import 'dart:ui';

import 'package:feature_player/feature_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../support/fake_jellyfin_playback_service.dart';
import '../../support/fake_openfin_player_engine.dart';
import '../../support/fake_openfin_player_engine_factory.dart';
import '../../support/fake_player_cast_service.dart';
import '../../support/fake_player_device_control_service.dart';
import '../../support/fake_vpn_cast_foreground_keeper_service.dart';
import '../../support/fake_vpn_cast_relay_service.dart';

void main() {
  group('PlayerSessionNotifierCastTest', () {
    const PlayerJellyfinSessionState validSession = PlayerJellyfinSessionState(
      isConfigured: true,
      serverUrl: 'https://media.example.com/jellyfin',
      userId: 'user-1',
      deviceId: 'device-1',
      accessToken: 'token-123',
    );

    const CastDeviceDescriptor livingRoomTv = CastDeviceDescriptor(
      id: 'chromecast-living-room',
      name: 'Living Room TV',
      protocol: CastProtocolType.googleCast,
      modelName: 'Chromecast Ultra',
    );

    const MediaPlaybackIntent movieIntent = MediaPlaybackIntent(
      itemId: 'movie-cast-1',
      title: 'Dune',
      isSeries: false,
    );

    const String vpnBridgeToken =
        'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
    const String vpnLoopbackServerUrl =
        'http://127.0.0.1:50000/t/$vpnBridgeToken/jellyfin';
    const String vpnUpstreamOrigin = 'http://10.8.0.10:8096';

    const PlayerJellyfinSessionState vpnSession = PlayerJellyfinSessionState(
      isConfigured: true,
      serverUrl: vpnLoopbackServerUrl,
      vpnUpstreamOrigin: vpnUpstreamOrigin,
      userId: 'user-1',
      deviceId: 'device-1',
      accessToken: 'token-123',
    );

    const CastDeviceDescriptor pinnedChromecast = CastDeviceDescriptor(
      id: 'chromecast-living-room',
      name: 'Living Room TV',
      protocol: CastProtocolType.googleCast,
      modelName: 'Chromecast Ultra',
      ipAddress: '192.168.1.88',
    );

    const CastDeviceDescriptor bedroomAirPlay = CastDeviceDescriptor(
      id: 'airplay-bedroom',
      name: 'Bedroom Apple TV',
      protocol: CastProtocolType.airPlay,
      modelName: 'Apple TV 4K',
    );

    FakeJellyfinPlaybackService buildVpnLoopbackPlaybackService({
      JellyfinNextEpisodeTarget? nextEpisode,
      Future<ObjectResult<JellyfinPlaybackInfo>> Function(
        GetJellyfinPlaybackInfoRequest request,
      )?
      customHandler,
    }) {
      return FakeJellyfinPlaybackService(
        nextEpisode: nextEpisode,
        playbackInfoHandler: (GetJellyfinPlaybackInfoRequest request) async {
          if (customHandler != null) {
            return customHandler(request);
          }
          return ObjectResult<JellyfinPlaybackInfo>.success(
            actionType: request.actionType,
            data: JellyfinPlaybackInfo(
              playSessionId: 'session-${request.itemId}',
              sources: <JellyfinPlaybackSource>[
                JellyfinPlaybackSource(
                  mediaSourceId: 'src-${request.itemId}',
                  name: 'VPN Source',
                  resolvedPlayMethod: request.forceTranscoding
                      ? JellyfinPlaybackMethod.transcode
                      : JellyfinPlaybackMethod.directPlay,
                  resolvedStreamUrl: request.forceTranscoding
                      ? '${request.serverUrl}/Videos/${request.itemId}/master.m3u8?PlaySessionId=ps1&api_key=token-123'
                      : '${request.serverUrl}/Videos/${request.itemId}/stream.mp4?static=true&api_key=token-123',
                  directPlayUrl:
                      '${request.serverUrl}/Videos/${request.itemId}/stream.mp4?static=true&api_key=token-123',
                  transcodingUrl:
                      '${request.serverUrl}/Videos/${request.itemId}/master.m3u8?PlaySessionId=ps1&api_key=token-123',
                  supportsDirectPlay: !request.forceTranscoding,
                  supportsDirectStream: !request.forceTranscoding,
                  supportsTranscoding: true,
                  defaultAudioStreamIndex: 1,
                  subtitleTracks: <JellyfinMediaStreamTrack>[
                    JellyfinMediaStreamTrack(
                      index: 3,
                      isAudio: false,
                      isSubtitle: true,
                      displayTitle: 'French (VTT)',
                      languageCode: 'fre',
                      isTextSubtitle: true,
                      isExternal: true,
                      deliveryMethod: 'External',
                      externalDeliveryUrl:
                          '${request.serverUrl}/Videos/${request.itemId}/Subtitles/3/Stream.vtt?api_key=token-123',
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    }

    ProviderContainer createContainer({
      required FakeOpenfinPlayerEngine engine,
      required FakeJellyfinPlaybackService playbackService,
      required FakePlayerDeviceControlService deviceControls,
      required FakePlayerCastService castService,
      FakeVpnCastRelayService? vpnRelayService,
      FakeVpnCastForegroundKeeperService? foregroundKeeperService,
      PlayerJellyfinSessionState Function()? sessionReader,
      PlayerFeatureFlagsState Function()? flagsReader,
    }) {
      return ProviderContainer(
        overrides: [
          playerEngineFactoryProvider.overrideWithValue(
            FakeOpenfinPlayerEngineFactory(engine),
          ),
          jellyfinPlaybackServiceProvider.overrideWithValue(playbackService),
          playerDeviceControlServiceProvider.overrideWithValue(deviceControls),
          playerCastServiceProvider.overrideWithValue(castService),
          if (vpnRelayService != null)
            vpnCastRelayServiceProvider.overrideWithValue(vpnRelayService),
          if (foregroundKeeperService != null)
            vpnCastForegroundKeeperServiceProvider.overrideWithValue(
              foregroundKeeperService,
            ),
          playerJellyfinSessionProvider.overrideWith(
            (Ref ref) => sessionReader != null ? sessionReader() : validSession,
          ),
          playerFeatureFlagsProvider.overrideWith(
            (Ref ref) => flagsReader != null
                ? flagsReader()
                : const PlayerFeatureFlagsState(),
          ),
        ],
      );
    }

    // Context: Local playback is active at 12:34 and the user connects to a Google Cast receiver.
    // Expected result: Pauses local engine, disables Auto-PiP and wakelock, negotiates Jellyfin PlaybackInfo with JellyfinPlaybackProfileTarget.googleCast at 12:34, and loads the remote stream at 12:34.
    testWidgets(
      'connectCastDevice_handsOffAtExactTimestampAndDisablesAutoPip',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[livingRoomTv],
        );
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

        final ProviderSubscription<PlayerSessionViewState> subscription =
            container.listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(subscription.close);

        await tester.pump();
        await tester.pump();

        const Duration handoffTimestamp = Duration(minutes: 12, seconds: 34);
        engine.emitState(
          PlayerEngineState(
            status: PlayerEngineStatus.playing,
            position: handoffTimestamp,
            duration: const Duration(hours: 2),
          ),
        );
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(movieIntent).notifier,
        );
        await notifier.connectCastDevice(livingRoomTv.id);
        await tester.pump();
        await tester.pump();

        expect(engine.pauseCount, greaterThanOrEqualTo(1));
        expect(deviceControls.autoPipStates.last, isFalse);
        expect(deviceControls.wakelockStates.last, isFalse);

        expect(playbackService.playbackInfoRequests, hasLength(2));
        expect(
          playbackService.playbackInfoRequests.last.profileTarget,
          JellyfinPlaybackProfileTarget.googleCast,
        );
        expect(
          playbackService.playbackInfoRequests.last.startTimeTicks,
          handoffTimestamp.inMicroseconds *
              JellyfinMediaSegment.ticksPerMicrosecond,
        );

        expect(castService.loadMediaRequests, hasLength(1));
        expect(
          castService.loadMediaRequests.first.startPosition,
          handoffTimestamp,
        );
        expect(castService.loadMediaRequests.first.autoPlay, isTrue);
        expect(
          container.read(playerSessionProvider(movieIntent)).isCasting,
          isTrue,
        );
      },
    );

    // Context: A Cast session is actively playing and the user invokes pause, play, seek (+10s), and remote volume changes.
    // Expected result: Routes commands exclusively to PlayerCastService (not the local engine) and reports Jellyfin progress events.
    testWidgets(
      'remoteTransportCommands_routePlayPauseSeekVolumeAndReportJellyfinProgress',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[livingRoomTv],
        );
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

        final ProviderSubscription<PlayerSessionViewState> subscription =
            container.listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(subscription.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(movieIntent).notifier,
        );
        await notifier.connectCastDevice(livingRoomTv.id);
        await tester.pump();
        await tester.pump();

        final int localPauseBefore = engine.pauseCount;
        final int localPlayBefore = engine.playCount;
        final int localSeeksBefore = engine.seekRequests.length;

        // Pause remote playback.
        await notifier.togglePlayPause();
        await tester.pump();
        expect(castService.pauseCount, 1);
        expect(engine.pauseCount, localPauseBefore);
        expect(
          playbackService.progressRequests.last.eventName,
          JellyfinPlaybackProgressEvent.pause,
        );
        expect(playbackService.progressRequests.last.isPaused, isTrue);

        // Resume remote playback.
        await notifier.togglePlayPause();
        await tester.pump();
        expect(castService.playCount, 1);
        expect(engine.playCount, localPlayBefore);
        expect(
          playbackService.progressRequests.last.eventName,
          JellyfinPlaybackProgressEvent.unpause,
        );
        expect(playbackService.progressRequests.last.isPaused, isFalse);

        // Seek forward 10 seconds on remote receiver.
        await notifier.seekRelativeSeconds(10);
        await tester.pump();
        expect(castService.seekRequests, hasLength(1));
        expect(
          castService.seekRequests.first.position,
          const Duration(seconds: 10),
        );
        expect(engine.seekRequests.length, localSeeksBefore);
        expect(
          playbackService.progressRequests.last.eventName,
          JellyfinPlaybackProgressEvent.seek,
        );

        // Adjust remote Cast receiver volume.
        await notifier.setCastVolume(0.45);
        await tester.pump();
        expect(castService.setVolumeRequests, hasLength(1));
        expect(
          castService.setVolumeRequests.first.volume,
          closeTo(0.45, 0.001),
        );
      },
    );

    // Context: While casting at 18:20, the user selects a manual quality preset (720p · 4 Mbps).
    // Expected result: Renegotiates PlaybackInfo using JellyfinPlaybackProfileTarget.googleCast with the bitrate/height cap at 18:20 and reloads media on the Cast receiver.
    testWidgets(
      'selectQualityPreset_whileCasting_renegotiatesCastProfileAtRemotePosition',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[livingRoomTv],
        );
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

        final ProviderSubscription<PlayerSessionViewState> subscription =
            container.listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(subscription.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(movieIntent).notifier,
        );
        await notifier.connectCastDevice(livingRoomTv.id);
        await tester.pump();
        await tester.pump();

        const Duration remotePosition = Duration(minutes: 18, seconds: 20);
        castService.emitSessionState(
          castService.currentSessionState.copyWith(
            position: remotePosition,
            duration: const Duration(hours: 2),
            playbackStatus: CastPlaybackStatus.playing,
          ),
        );
        await tester.pump();

        final PlayerQualityPreset preset720p = PlayerQualityPresetCatalog
            .allPresets
            .firstWhere(
              (PlayerQualityPreset preset) => preset.maxHeight == 720,
            );
        await notifier.selectQualityPreset(preset720p);
        await tester.pump();
        await tester.pump();

        final GetJellyfinPlaybackInfoRequest lastPlaybackRequest =
            playbackService.playbackInfoRequests.last;
        expect(
          lastPlaybackRequest.profileTarget,
          JellyfinPlaybackProfileTarget.googleCast,
        );
        expect(lastPlaybackRequest.maxStreamingBitrate, preset720p.bitrateBps);
        expect(lastPlaybackRequest.maxVideoHeight, preset720p.maxHeight);
        expect(
          lastPlaybackRequest.startTimeTicks,
          remotePosition.inMicroseconds *
              JellyfinMediaSegment.ticksPerMicrosecond,
        );

        expect(castService.loadMediaRequests, hasLength(2));
        expect(
          castService.loadMediaRequests.last.startPosition,
          remotePosition,
        );
      },
    );

    // Context: User intentionally disconnects an active Cast session while remote playback is at 24:10.
    // Expected result: Calls castService.disconnect, renegotiates local libmpv PlaybackInfo at 24:10, and re-opens the local engine at 24:10 without an error notice.
    testWidgets('disconnectCastSession_resumesLocalPlaybackAtRemoteTimestamp', (
      WidgetTester tester,
    ) async {
      final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
      final FakeJellyfinPlaybackService playbackService =
          FakeJellyfinPlaybackService();
      final FakePlayerDeviceControlService deviceControls =
          FakePlayerDeviceControlService();
      final FakePlayerCastService castService = FakePlayerCastService(
        initialDevices: const <CastDeviceDescriptor>[livingRoomTv],
      );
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

      final ProviderSubscription<PlayerSessionViewState> subscription =
          container.listen(playerSessionProvider(movieIntent), (_, _) {});
      addTearDown(subscription.close);

      await tester.pump();
      await tester.pump();

      final PlayerSessionNotifier notifier = container.read(
        playerSessionProvider(movieIntent).notifier,
      );
      await notifier.connectCastDevice(livingRoomTv.id);
      await tester.pump();
      await tester.pump();

      const Duration remotePosition = Duration(minutes: 24, seconds: 10);
      castService.emitSessionState(
        castService.currentSessionState.copyWith(
          position: remotePosition,
          playbackStatus: CastPlaybackStatus.playing,
        ),
      );
      await tester.pump();

      await notifier.disconnectCastSession();
      await tester.pump();
      await tester.pump();

      expect(castService.disconnectCount, 1);
      expect(
        playbackService.playbackInfoRequests.last.profileTarget,
        JellyfinPlaybackProfileTarget.libmpv,
      );
      expect(engine.openMediaRequests.last.startPosition, remotePosition);
      final PlayerSessionViewState finalState = container.read(
        playerSessionProvider(movieIntent),
      );
      expect(finalState.isCasting, isFalse);
      expect(finalState.transientNoticeKind, isNull);
    });

    // Context: An active Cast session drops unexpectedly (receiver emits disconnected without user action) at 09:45.
    // Expected result: Automatically resumes local playback at 09:45 and shows PlayerTransientNoticeKind.castDisconnectedResumedLocally.
    testWidgets(
      'castSessionLostUnexpectedly_resumesLocalPlaybackAndShowsNotice',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[livingRoomTv],
        );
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

        final ProviderSubscription<PlayerSessionViewState> subscription =
            container.listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(subscription.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(movieIntent).notifier,
        );
        await notifier.connectCastDevice(livingRoomTv.id);
        await tester.pump();
        await tester.pump();

        const Duration remotePosition = Duration(minutes: 9, seconds: 45);
        castService.emitSessionState(
          castService.currentSessionState.copyWith(
            position: remotePosition,
            playbackStatus: CastPlaybackStatus.playing,
          ),
        );
        await tester.pump();

        // Simulate unexpected receiver disconnect.
        castService.emitSessionState(CastSessionState.disconnected);
        await tester.pump();
        await tester.pump();

        expect(engine.openMediaRequests.last.startPosition, remotePosition);
        final PlayerSessionViewState recoveredState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(recoveredState.isCasting, isFalse);
        expect(
          recoveredState.transientNoticeKind,
          PlayerTransientNoticeKind.castDisconnectedResumedLocally,
        );
      },
    );

    // Context: While casting at 14:00, the player.feature.cast feature flag is toggled OFF live.
    // Expected result: Stops the Cast session, hides the Cast button, resumes local playback at 14:00, and displays PlayerTransientNoticeKind.castDisabledResumedLocally.
    testWidgets(
      'featureFlagCastDisabledLive_whileCasting_stopsCastAndResumesLocally',
      (WidgetTester tester) async {
        PlayerFeatureFlagsState currentFlags = const PlayerFeatureFlagsState();
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[livingRoomTv],
        );
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          flagsReader: () => currentFlags,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> subscription =
            container.listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(subscription.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(movieIntent).notifier,
        );
        await notifier.connectCastDevice(livingRoomTv.id);
        await tester.pump();
        await tester.pump();

        const Duration remotePosition = Duration(minutes: 14);
        castService.emitSessionState(
          castService.currentSessionState.copyWith(
            position: remotePosition,
            playbackStatus: CastPlaybackStatus.playing,
          ),
        );
        await tester.pump();

        // Toggle feature flag OFF live.
        currentFlags = const PlayerFeatureFlagsState(isCastEnabled: false);
        container.refresh(playerFeatureFlagsProvider);
        await tester.pump();
        await tester.pump();

        expect(castService.disconnectCount, 1);
        expect(engine.openMediaRequests.last.startPosition, remotePosition);
        final PlayerSessionViewState finalState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(finalState.isCastFeatureEnabled, isFalse);
        expect(finalState.isCastButtonVisible, isFalse);
        expect(finalState.isCasting, isFalse);
        expect(
          finalState.transientNoticeKind,
          PlayerTransientNoticeKind.castDisabledResumedLocally,
        );
      },
    );

    // Context: Engine openMedia resolves before emitting playing status (simulating first-frame decode latency).
    // Expected result: effectiveIsBuffering stays true continuously without any dead gap until the engine emits PlayerEngineStatus.playing.
    testWidgets(
      'initialLoad_beforeEngineEmitsPlaying_keepsIsBufferingTrueWithoutDeadGap',
      (WidgetTester tester) async {
        final Completer<ActionResult> openCompleter = Completer<ActionResult>();
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine(
          openMediaHandler: (OpenPlayerMediaRequest request) =>
              openCompleter.future,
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

        final ProviderSubscription<PlayerSessionViewState> subscription =
            container.listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(subscription.close);

        await tester.pump();
        expect(
          container
              .read(playerSessionProvider(movieIntent))
              .effectiveIsBuffering,
          isTrue,
        );

        // openMedia completes while engine is still idle (no frame decoded yet).
        openCompleter.complete(
          const ActionResult.success(actionType: ResultActionType.command),
        );
        await tester.pump();
        await tester.pump();

        final PlayerSessionViewState awaitingFrameState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(awaitingFrameState.isInitializing, isFalse);
        expect(awaitingFrameState.isAwaitingVideoLoad, isTrue);
        expect(awaitingFrameState.effectiveIsBuffering, isTrue);

        // Engine emits playing: buffering clears immediately.
        engine.emitState(
          PlayerEngineState(
            status: PlayerEngineStatus.playing,
            position: const Duration(seconds: 1),
            duration: const Duration(minutes: 90),
          ),
        );
        await tester.pump();

        final PlayerSessionViewState playingState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(playingState.isAwaitingVideoLoad, isFalse);
        expect(playingState.effectiveIsBuffering, isFalse);
      },
    );

    // Context: User exits PlayerPage (closeSession) while a Cast session is actively connected.
    // Expected result: Reports Jellyfin playback stopped, disconnects the remote Cast session, and stops the local engine.
    testWidgets('closeSession_whileCasting_stopsRemoteCastAndReportsStopped', (
      WidgetTester tester,
    ) async {
      final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
      final FakeJellyfinPlaybackService playbackService =
          FakeJellyfinPlaybackService();
      final FakePlayerDeviceControlService deviceControls =
          FakePlayerDeviceControlService();
      final FakePlayerCastService castService = FakePlayerCastService(
        initialDevices: const <CastDeviceDescriptor>[livingRoomTv],
      );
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

      final ProviderSubscription<PlayerSessionViewState> subscription =
          container.listen(playerSessionProvider(movieIntent), (_, _) {});
      addTearDown(subscription.close);

      await tester.pump();
      await tester.pump();

      final PlayerSessionNotifier notifier = container.read(
        playerSessionProvider(movieIntent).notifier,
      );
      await notifier.connectCastDevice(livingRoomTv.id);
      await tester.pump();
      await tester.pump();

      await notifier.closeSession();
      await tester.pump();

      expect(playbackService.stoppedRequests, isNotEmpty);
      expect(castService.disconnectCount, 1);
      expect(engine.stopCount, 1);
      expect(deviceControls.restoreBrightnessCount, 1);
    });

    // Context: Player session runs with VPN (WireGuard) transport active and the user taps the Cast button.
    // Expected result: Blocks LAN receiver discovery, keeps isCastPickerOpen false, and shows PlayerTransientNoticeKind.castUnavailableInVpnMode.
    testWidgets(
      'openCastPicker_vpnTransportActive_blocksDiscoveryAndShowsVpnCastNotice',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[livingRoomTv],
        );
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          flagsReader: () => const PlayerFeatureFlagsState(
            isVpnTransportActive: true,
            isCastVpnRelayEnabled: false,
          ),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> subscription =
            container.listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(subscription.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(movieIntent).notifier,
        );
        await notifier.openCastPicker();
        await tester.pump();

        final PlayerSessionViewState viewState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(viewState.isVpnTransportActive, isTrue);
        expect(viewState.isCastPickerOpen, isFalse);
        expect(viewState.isCastScanning, isFalse);
        expect(castService.startDiscoveryCount, 0);
        expect(
          viewState.transientNoticeKind,
          PlayerTransientNoticeKind.castUnavailableInVpnMode,
        );
      },
    );

    // Context: While casting in Web mode at 16:40, network transport switches live from Web to VPN (isVpnTransportActive becomes true).
    // Expected result: Cleanly disconnects the active Cast session, resumes local playback at 16:40, and shows PlayerTransientNoticeKind.castDisconnectedForTransportSwitch.
    testWidgets(
      'featureFlagsChanged_webToVpnWhileCasting_disconnectsCastAndResumesLocally',
      (WidgetTester tester) async {
        PlayerFeatureFlagsState currentFlags = const PlayerFeatureFlagsState();
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[livingRoomTv],
        );
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          flagsReader: () => currentFlags,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> subscription =
            container.listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(subscription.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(movieIntent).notifier,
        );
        await notifier.connectCastDevice(livingRoomTv.id);
        await tester.pump();
        await tester.pump();

        const Duration remotePosition = Duration(minutes: 16, seconds: 40);
        castService.emitSessionState(
          castService.currentSessionState.copyWith(
            position: remotePosition,
            playbackStatus: CastPlaybackStatus.playing,
          ),
        );
        await tester.pump();

        currentFlags = const PlayerFeatureFlagsState(
          isVpnTransportActive: true,
        );
        container.refresh(playerFeatureFlagsProvider);
        await tester.pump();
        await tester.pump();

        expect(castService.disconnectCount, 1);
        expect(engine.openMediaRequests.last.startPosition, remotePosition);
        final PlayerSessionViewState finalState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(finalState.isCasting, isFalse);
        expect(finalState.isVpnTransportActive, isTrue);
        expect(
          finalState.transientNoticeKind,
          PlayerTransientNoticeKind.castDisconnectedForTransportSwitch,
        );
      },
    );

    // Context: WireGuard VPN transport is active, player.feature.cast_vpn_relay is enabled, and native LAN relay is supported.
    // Expected result: openCastPicker opens the Cast picker and begins local receiver scanning without any VPN-blocked notice.
    testWidgets('openCastPicker_vpnModeRelayEnabled_opensPickerAndScans', (
      WidgetTester tester,
    ) async {
      final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
      final FakeJellyfinPlaybackService playbackService =
          buildVpnLoopbackPlaybackService();
      final FakePlayerDeviceControlService deviceControls =
          FakePlayerDeviceControlService();
      final FakePlayerCastService castService = FakePlayerCastService(
        initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
      );
      final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
      final ProviderContainer container = createContainer(
        engine: engine,
        playbackService: playbackService,
        deviceControls: deviceControls,
        castService: castService,
        vpnRelayService: relayService,
        sessionReader: () => vpnSession,
        flagsReader: () =>
            const PlayerFeatureFlagsState(isVpnTransportActive: true),
      );
      addTearDown(() async {
        container.dispose();
        await deviceControls.dispose();
        await castService.dispose();
        await relayService.dispose();
      });

      final ProviderSubscription<PlayerSessionViewState> sub = container.listen(
        playerSessionProvider(movieIntent),
        (_, _) {},
      );
      addTearDown(sub.close);

      await tester.pump();
      await tester.pump();

      await container
          .read(playerSessionProvider(movieIntent).notifier)
          .openCastPicker();
      await tester.pump();

      final PlayerSessionViewState state = container.read(
        playerSessionProvider(movieIntent),
      );
      expect(state.isCastPickerOpen, isTrue);
      expect(state.isCastScanning, isTrue);
      expect(castService.startDiscoveryCount, 1);
      expect(state.transientNoticeKind, isNull);
    });

    // Context: WireGuard VPN transport is active while player.feature.cast_vpn_relay is toggled OFF.
    // Expected result: openCastPicker does not start discovery, keeps picker closed, and shows castUnavailableInVpnMode notice.
    testWidgets(
      'openCastPicker_vpnModeRelayDisabled_blocksPickerAndShowsNotice',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            buildVpnLoopbackPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          sessionReader: () => vpnSession,
          flagsReader: () => const PlayerFeatureFlagsState(
            isVpnTransportActive: true,
            isCastVpnRelayEnabled: false,
          ),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        await container
            .read(playerSessionProvider(movieIntent).notifier)
            .openCastPicker();
        await tester.pump();

        final PlayerSessionViewState state = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(state.isCastPickerOpen, isFalse);
        expect(castService.startDiscoveryCount, 0);
        expect(relayService.startRequests, isEmpty);
        expect(
          state.transientNoticeKind,
          PlayerTransientNoticeKind.castUnavailableInVpnMode,
        );
      },
    );

    // Context: User connects to a Chromecast receiver exposing IPv4 192.168.1.88 while playing in VPN mode.
    // Expected result: Starts the LAN relay pinned to 192.168.1.88, rewrites media/subtitle/artwork URLs onto the LAN relay, starts Android foreground keeper, and marks isVpnCastRelayActive true.
    testWidgets(
      'connectCastDevice_vpnMode_startsRelayRewritesUrlsAndStartsForegroundKeeper',
      (WidgetTester tester) async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            buildVpnLoopbackPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final FakeVpnCastForegroundKeeperService foregroundKeeper =
            FakeVpnCastForegroundKeeperService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          foregroundKeeperService: foregroundKeeper,
          sessionReader: () => vpnSession,
          flagsReader: () =>
              const PlayerFeatureFlagsState(isVpnTransportActive: true),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
          await foregroundKeeper.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        await container
            .read(playerSessionProvider(movieIntent).notifier)
            .connectCastDevice(pinnedChromecast.id);
        await tester.pump();
        await tester.pump();

        expect(relayService.startRequests, hasLength(1));
        expect(
          relayService.startRequests.first.upstreamOrigin,
          vpnUpstreamOrigin,
        );
        expect(
          relayService.startRequests.first.pinnedReceiverIpv4,
          '192.168.1.88',
        );
        expect(foregroundKeeper.startRequests, hasLength(1));
        expect(
          foregroundKeeper.startRequests.first.deviceName,
          'Living Room TV',
        );

        expect(castService.loadMediaRequests, hasLength(1));
        final LoadCastMediaRequest loaded = castService.loadMediaRequests.first;
        expect(loaded.mediaUrl, startsWith(relayService.relayBaseUrl));
        expect(loaded.mediaUrl, isNot(contains('127.0.0.1')));
        expect(loaded.artworkUrl, startsWith(relayService.relayBaseUrl));
        expect(
          loaded.subtitleTracks.first.url,
          startsWith(relayService.relayBaseUrl),
        );

        final PlayerSessionViewState viewState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(viewState.isCasting, isTrue);
        expect(viewState.isVpnCastRelayActive, isTrue);
      },
    );

    // Context: While actively casting Episode 1 over WireGuard VPN, the user triggers playNextEpisodeNow to switch to Episode 2.
    // Expected result: Atomically updates the active LAN relay allowlist to Episode 2's paths without restarting the relay, and loads Episode 2 on the Cast receiver.
    testWidgets(
      'playNextEpisodeNow_vpnCastActive_updatesRelayAllowlistAtomically',
      (WidgetTester tester) async {
        const MediaPlaybackIntent ep1Intent = MediaPlaybackIntent(
          itemId: 'series-1',
          episodeId: 'ep-1',
          title: 'Andor',
          isSeries: true,
          seasonNumber: 1,
          episodeNumber: 1,
        );
        const JellyfinNextEpisodeTarget ep2Target = JellyfinNextEpisodeTarget(
          episodeId: 'ep-2',
          seriesId: 'series-1',
          title: 'That Would Be Me',
          seasonNumber: 1,
          episodeNumber: 2,
        );

        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            buildVpnLoopbackPlaybackService(nextEpisode: ep2Target);
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final FakeVpnCastForegroundKeeperService foregroundKeeper =
            FakeVpnCastForegroundKeeperService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          foregroundKeeperService: foregroundKeeper,
          sessionReader: () => vpnSession,
          flagsReader: () =>
              const PlayerFeatureFlagsState(isVpnTransportActive: true),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
          await foregroundKeeper.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(ep1Intent), (_, _) {});
        addTearDown(sub.close);

        await tester.pump();
        await tester.pump();

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(ep1Intent).notifier,
        );
        await notifier.connectCastDevice(pinnedChromecast.id);
        await tester.pump();
        await tester.pump();

        await notifier.playNextEpisodeNow();
        await tester.pump();
        await tester.pump();

        expect(relayService.startRequests, hasLength(1));
        expect(relayService.updateAllowlistRequests, hasLength(1));
        expect(
          relayService.updateAllowlistRequests.first.allowlist.exactPaths,
          contains('/Videos/ep-2/stream.mp4'),
        );
        expect(
          relayService.updateAllowlistRequests.first.allowlist.exactPaths,
          isNot(contains('/Videos/ep-1/stream.mp4')),
        );
        expect(
          castService.loadMediaRequests.last.mediaUrl,
          contains('/Videos/ep-2/stream.mp4'),
        );
      },
    );

    // Context: User disconnects an active VPN Cast session at 15:30.
    // Expected result: Stops LAN relay and Android foreground keeper, disconnects Cast, clears isVpnCastRelayActive, and resumes local playback at 15:30.
    test(
      'disconnectCastSession_vpnCastActive_stopsRelayAndForegroundKeeperAndResumesLocally',
      () async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            buildVpnLoopbackPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final FakeVpnCastForegroundKeeperService foregroundKeeper =
            FakeVpnCastForegroundKeeperService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          foregroundKeeperService: foregroundKeeper,
          sessionReader: () => vpnSession,
          flagsReader: () =>
              const PlayerFeatureFlagsState(isVpnTransportActive: true),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
          await foregroundKeeper.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await Future<void>.delayed(Duration.zero);

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(movieIntent).notifier,
        );
        await notifier.connectCastDevice(pinnedChromecast.id);
        await Future<void>.delayed(Duration.zero);

        const Duration remotePosition = Duration(minutes: 15, seconds: 30);
        castService.emitSessionState(
          castService.currentSessionState.copyWith(
            position: remotePosition,
            playbackStatus: CastPlaybackStatus.playing,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        await notifier.disconnectCastSession();
        await Future<void>.delayed(Duration.zero);

        expect(relayService.stopRequests, hasLength(1));
        expect(foregroundKeeper.stopRequests, hasLength(1));
        expect(castService.disconnectCount, 1);
        expect(engine.openMediaRequests.last.startPosition, remotePosition);
        expect(engine.openMediaRequests.last.autoPlay, isTrue);
        final PlayerSessionViewState finalState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(finalState.isCasting, isFalse);
        expect(finalState.isVpnCastRelayActive, isFalse);
      },
    );

    // Context: App is backgrounded (AppLifecycleState.paused) while casting over VPN and user taps Disconnect on the Android persistent notification.
    // Expected result: Stops LAN relay and foreground keeper, disconnects Cast, and restores local playback at T_remote in a PAUSED state (autoPlay: false).
    test(
      'notificationDisconnect_whileBackgrounded_stopsRelayAndResumesPaused',
      () async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            buildVpnLoopbackPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final FakeVpnCastForegroundKeeperService foregroundKeeper =
            FakeVpnCastForegroundKeeperService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          foregroundKeeperService: foregroundKeeper,
          sessionReader: () => vpnSession,
          flagsReader: () =>
              const PlayerFeatureFlagsState(isVpnTransportActive: true),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
          await foregroundKeeper.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await Future<void>.delayed(Duration.zero);

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(movieIntent).notifier,
        );
        await notifier.connectCastDevice(pinnedChromecast.id);
        await Future<void>.delayed(Duration.zero);

        const Duration remotePosition = Duration(minutes: 21, seconds: 15);
        castService.emitSessionState(
          castService.currentSessionState.copyWith(
            position: remotePosition,
            playbackStatus: CastPlaybackStatus.playing,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        await notifier.handleAppLifecycleChanged(AppLifecycleState.paused);
        await Future<void>.delayed(Duration.zero);

        foregroundKeeper.emitNotificationDisconnect();
        await Future<void>.delayed(Duration.zero);

        expect(relayService.stopRequests, hasLength(1));
        expect(foregroundKeeper.stopRequests, hasLength(1));
        expect(castService.disconnectCount, 1);
        expect(engine.openMediaRequests.last.startPosition, remotePosition);
        expect(engine.openMediaRequests.last.autoPlay, isFalse);
      },
    );

    // Context: While actively casting in VPN mode, network transport switches live from VPN to Web.
    // Expected result: Disconnects Cast, tears down LAN relay and foreground keeper, resumes locally at T_remote, and shows castDisconnectedForTransportSwitch notice.
    test(
      'featureFlagsChanged_vpnToWebMidCast_disconnectsCastStopsRelayAndShowsNotice',
      () async {
        PlayerFeatureFlagsState currentFlags = const PlayerFeatureFlagsState(
          isVpnTransportActive: true,
        );
        PlayerJellyfinSessionState currentSession = vpnSession;
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            buildVpnLoopbackPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final FakeVpnCastForegroundKeeperService foregroundKeeper =
            FakeVpnCastForegroundKeeperService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          foregroundKeeperService: foregroundKeeper,
          sessionReader: () => currentSession,
          flagsReader: () => currentFlags,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
          await foregroundKeeper.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await Future<void>.delayed(Duration.zero);

        await container
            .read(playerSessionProvider(movieIntent).notifier)
            .connectCastDevice(pinnedChromecast.id);
        await Future<void>.delayed(Duration.zero);

        const Duration remotePosition = Duration(minutes: 11, seconds: 5);
        castService.emitSessionState(
          castService.currentSessionState.copyWith(
            position: remotePosition,
            playbackStatus: CastPlaybackStatus.playing,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        currentSession = validSession;
        currentFlags = const PlayerFeatureFlagsState();
        container.refresh(playerJellyfinSessionProvider);
        container.refresh(playerFeatureFlagsProvider);
        await Future<void>.delayed(Duration.zero);

        expect(castService.disconnectCount, 1);
        expect(relayService.stopRequests, hasLength(1));
        expect(foregroundKeeper.stopRequests, hasLength(1));
        expect(engine.openMediaRequests.last.startPosition, remotePosition);
        final PlayerSessionViewState finalState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(finalState.isCasting, isFalse);
        expect(finalState.isVpnCastRelayActive, isFalse);
        expect(
          finalState.transientNoticeKind,
          PlayerTransientNoticeKind.castDisconnectedForTransportSwitch,
        );
      },
    );

    // Context: While actively casting in Web mode, network transport switches live from Web to VPN.
    // Expected result: Disconnects Cast cleanly without starting a LAN relay, resumes locally at T_remote, and shows castDisconnectedForTransportSwitch notice.
    test(
      'featureFlagsChanged_webToVpnMidCast_disconnectsCastAndShowsNotice',
      () async {
        PlayerFeatureFlagsState currentFlags = const PlayerFeatureFlagsState();
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            FakeJellyfinPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[livingRoomTv],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          flagsReader: () => currentFlags,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await Future<void>.delayed(Duration.zero);

        await container
            .read(playerSessionProvider(movieIntent).notifier)
            .connectCastDevice(livingRoomTv.id);
        await Future<void>.delayed(Duration.zero);

        const Duration remotePosition = Duration(minutes: 19, seconds: 10);
        castService.emitSessionState(
          castService.currentSessionState.copyWith(
            position: remotePosition,
            playbackStatus: CastPlaybackStatus.playing,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        currentFlags = const PlayerFeatureFlagsState(
          isVpnTransportActive: true,
        );
        container.refresh(playerFeatureFlagsProvider);
        await Future<void>.delayed(Duration.zero);

        expect(castService.disconnectCount, 1);
        expect(relayService.startRequests, isEmpty);
        expect(engine.openMediaRequests.last.startPosition, remotePosition);
        expect(
          container
              .read(playerSessionProvider(movieIntent))
              .transientNoticeKind,
          PlayerTransientNoticeKind.castDisconnectedForTransportSwitch,
        );
      },
    );

    // Context: While actively casting in VPN mode, player.feature.cast_vpn_relay is hot-toggled OFF live.
    // Expected result: Disconnects Cast, tears down LAN relay and foreground keeper, resumes locally at T_remote, and displays castVpnRelayDisabledResumedLocally.
    test(
      'featureFlagsChanged_castVpnRelayDisabledMidCast_disconnectsStopsRelayAndResumesLocally',
      () async {
        PlayerFeatureFlagsState currentFlags = const PlayerFeatureFlagsState(
          isVpnTransportActive: true,
        );
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            buildVpnLoopbackPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final FakeVpnCastForegroundKeeperService foregroundKeeper =
            FakeVpnCastForegroundKeeperService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          foregroundKeeperService: foregroundKeeper,
          sessionReader: () => vpnSession,
          flagsReader: () => currentFlags,
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
          await foregroundKeeper.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await Future<void>.delayed(Duration.zero);

        await container
            .read(playerSessionProvider(movieIntent).notifier)
            .connectCastDevice(pinnedChromecast.id);
        await Future<void>.delayed(Duration.zero);

        const Duration remotePosition = Duration(minutes: 27, seconds: 40);
        castService.emitSessionState(
          castService.currentSessionState.copyWith(
            position: remotePosition,
            playbackStatus: CastPlaybackStatus.playing,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        currentFlags = const PlayerFeatureFlagsState(
          isVpnTransportActive: true,
          isCastVpnRelayEnabled: false,
        );
        container.refresh(playerFeatureFlagsProvider);
        await Future<void>.delayed(Duration.zero);

        expect(castService.disconnectCount, 1);
        expect(relayService.stopRequests, hasLength(1));
        expect(foregroundKeeper.stopRequests, hasLength(1));
        expect(engine.openMediaRequests.last.startPosition, remotePosition);
        final PlayerSessionViewState finalState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(finalState.isCasting, isFalse);
        expect(finalState.isCastVpnRelayEnabled, isFalse);
        expect(
          finalState.transientNoticeKind,
          PlayerTransientNoticeKind.castVpnRelayDisabledResumedLocally,
        );
      },
    );

    // Context: User activates AirPlay externally via iOS Control Center while watching locally at 08:15 in VPN mode with cast_vpn_relay enabled.
    // Expected result: Preserves local timestamp 08:15, starts LAN relay unpinned (AirPlay fallback), and loads rewritten LAN relay URL on AirPlay receiver.
    test(
      'castSessionStream_iosControlCenterAirPlayInVpnMode_startsRelayWhenEnabled',
      () async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            buildVpnLoopbackPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService();
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final FakeVpnCastForegroundKeeperService foregroundKeeper =
            FakeVpnCastForegroundKeeperService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          foregroundKeeperService: foregroundKeeper,
          sessionReader: () => vpnSession,
          flagsReader: () =>
              const PlayerFeatureFlagsState(isVpnTransportActive: true),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
          await foregroundKeeper.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await Future<void>.delayed(Duration.zero);

        const Duration localPosition = Duration(minutes: 8, seconds: 15);
        engine.emitState(
          PlayerEngineState(
            status: PlayerEngineStatus.playing,
            position: localPosition,
            duration: const Duration(hours: 2),
          ),
        );
        await Future<void>.delayed(Duration.zero);

        // External AirPlay route activation from iOS Control Center.
        castService.emitSessionState(
          const CastSessionState(
            connectionState: CastConnectionState.connected,
            connectedDevice: bedroomAirPlay,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(relayService.startRequests, hasLength(1));
        expect(relayService.startRequests.first.pinnedReceiverIpv4, isNull);
        expect(castService.loadMediaRequests, hasLength(1));
        expect(
          castService.loadMediaRequests.first.startPosition,
          localPosition,
        );
        expect(
          castService.loadMediaRequests.first.mediaUrl,
          startsWith(relayService.relayBaseUrl),
        );
        expect(
          playbackService.playbackInfoRequests.last.profileTarget,
          JellyfinPlaybackProfileTarget.airPlay,
        );
      },
    );

    // Context: External iOS Control Center AirPlay activates in VPN mode while player.feature.cast_vpn_relay is disabled.
    // Expected result: Immediately disconnects AirPlay without starting any LAN relay or loading any URL, and shows castUnavailableInVpnMode notice.
    test(
      'castSessionStream_iosControlCenterAirPlayInVpnModeDisabled_disconnectsWithoutRelay',
      () async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            buildVpnLoopbackPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService();
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          sessionReader: () => vpnSession,
          flagsReader: () => const PlayerFeatureFlagsState(
            isVpnTransportActive: true,
            isCastVpnRelayEnabled: false,
          ),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await Future<void>.delayed(Duration.zero);

        castService.emitSessionState(
          const CastSessionState(
            connectionState: CastConnectionState.connected,
            connectedDevice: bedroomAirPlay,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(castService.disconnectCount, 1);
        expect(castService.loadMediaRequests, isEmpty);
        expect(relayService.startRequests, isEmpty);
        final PlayerSessionViewState state = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(state.isCasting, isFalse);
        expect(
          state.transientNoticeKind,
          PlayerTransientNoticeKind.castUnavailableInVpnMode,
        );
      },
    );

    // Context: Device is on cellular-only so VpnCastRelayService.startRelay fails with playerCastVpnRelayNoLocalNetwork during Cast connect.
    // Expected result: Disconnects Cast cleanly, keeps local playback running at T, never starts foreground keeper, and shows castVpnRelayNoLocalNetwork notice.
    test(
      'connectCastDevice_vpnNoLocalNetwork_keepsLocalPlaybackAndShowsNotice',
      () async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            buildVpnLoopbackPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService(
          startRelayHandler: (StartVpnCastRelayRequest request) async {
            return ObjectResult<VpnCastRelaySession>.failure(
              actionType: request.actionType,
              status: ResultStatus.offline,
              error: const OpenfinError(
                code: OpenfinErrorCodes.playerCastVpnRelayNoLocalNetwork,
                localizationKey: OpenfinErrorLocalizationKeys
                    .playerCastVpnRelayNoLocalNetwork,
                technicalMessage: 'No private RFC 1918 Wi-Fi IPv4 found.',
              ),
            );
          },
        );
        final FakeVpnCastForegroundKeeperService foregroundKeeper =
            FakeVpnCastForegroundKeeperService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          foregroundKeeperService: foregroundKeeper,
          sessionReader: () => vpnSession,
          flagsReader: () =>
              const PlayerFeatureFlagsState(isVpnTransportActive: true),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
          await foregroundKeeper.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await Future<void>.delayed(Duration.zero);

        await container
            .read(playerSessionProvider(movieIntent).notifier)
            .connectCastDevice(pinnedChromecast.id);
        await Future<void>.delayed(Duration.zero);

        expect(castService.disconnectCount, 1);
        expect(castService.loadMediaRequests, isEmpty);
        expect(foregroundKeeper.startRequests, isEmpty);
        expect(engine.openMediaRequests.length, greaterThanOrEqualTo(2));
        final PlayerSessionViewState state = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(state.isCasting, isFalse);
        expect(
          state.transientNoticeKind,
          PlayerTransientNoticeKind.castVpnRelayNoLocalNetwork,
        );
      },
    );

    // Context: Jellyfin returns 401 Unauthorized during Cast PlaybackInfo negotiation in VPN mode.
    // Expected result: Tears down any active relay/foreground keeper, disconnects Cast, and escalates to PlayerSessionErrorKind.sessionExpired.
    test(
      'connectCastDevice_vpnCast401Unauthorized_tearsDownRelayAndShowsSessionExpired',
      () async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService
        playbackService = buildVpnLoopbackPlaybackService(
          customHandler: (GetJellyfinPlaybackInfoRequest request) async {
            if (request.profileTarget ==
                JellyfinPlaybackProfileTarget.googleCast) {
              return ObjectResult<JellyfinPlaybackInfo>.failure(
                actionType: request.actionType,
                status: ResultStatus.unauthorized,
                error: const OpenfinError(
                  code: OpenfinErrorCodes.jellyfinSessionExpired,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.jellyfinSessionExpired,
                  technicalMessage: 'Jellyfin session expired (401).',
                ),
              );
            }
            return ObjectResult<JellyfinPlaybackInfo>.success(
              actionType: request.actionType,
              data: JellyfinPlaybackInfo(
                playSessionId: 'local-session',
                sources: <JellyfinPlaybackSource>[
                  JellyfinPlaybackSource(
                    mediaSourceId: 'src-local',
                    name: 'Local',
                    resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
                    resolvedStreamUrl:
                        '${request.serverUrl}/Videos/${request.itemId}/stream.mp4?static=true',
                  ),
                ],
              ),
            );
          },
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final FakeVpnCastForegroundKeeperService foregroundKeeper =
            FakeVpnCastForegroundKeeperService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          foregroundKeeperService: foregroundKeeper,
          sessionReader: () => vpnSession,
          flagsReader: () =>
              const PlayerFeatureFlagsState(isVpnTransportActive: true),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
          await foregroundKeeper.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await Future<void>.delayed(Duration.zero);

        await container
            .read(playerSessionProvider(movieIntent).notifier)
            .connectCastDevice(pinnedChromecast.id);
        await Future<void>.delayed(Duration.zero);

        expect(castService.disconnectCount, 1);
        final PlayerSessionViewState state = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(state.isCasting, isFalse);
        expect(state.errorKind, PlayerSessionErrorKind.sessionExpired);
      },
    );

    // Context: Jellyfin returns 403 Forbidden (transcoding not permitted) during Cast PlaybackInfo negotiation in VPN mode.
    // Expected result: Tears down relay cleanly, disconnects Cast, rolls back to local playback, and displays transcodingNotPermittedRolledBack notice.
    test(
      'connectCastDevice_vpnCast403Forbidden_tearsDownRelayAndShowsTranscodingNotice',
      () async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService
        playbackService = buildVpnLoopbackPlaybackService(
          customHandler: (GetJellyfinPlaybackInfoRequest request) async {
            if (request.profileTarget ==
                JellyfinPlaybackProfileTarget.googleCast) {
              return ObjectResult<JellyfinPlaybackInfo>.failure(
                actionType: request.actionType,
                status: ResultStatus.unauthorized,
                error: const OpenfinError(
                  code: OpenfinErrorCodes.jellyfinInsufficientPermissions,
                  localizationKey: OpenfinErrorLocalizationKeys
                      .jellyfinInsufficientPermissions,
                  technicalMessage: 'Transcoding not permitted (403).',
                ),
              );
            }
            return ObjectResult<JellyfinPlaybackInfo>.success(
              actionType: request.actionType,
              data: JellyfinPlaybackInfo(
                playSessionId: 'local-session',
                sources: <JellyfinPlaybackSource>[
                  JellyfinPlaybackSource(
                    mediaSourceId: 'src-local',
                    name: 'Local',
                    resolvedPlayMethod: JellyfinPlaybackMethod.directPlay,
                    resolvedStreamUrl:
                        '${request.serverUrl}/Videos/${request.itemId}/stream.mp4?static=true',
                  ),
                ],
              ),
            );
          },
        );
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final FakeVpnCastForegroundKeeperService foregroundKeeper =
            FakeVpnCastForegroundKeeperService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          foregroundKeeperService: foregroundKeeper,
          sessionReader: () => vpnSession,
          flagsReader: () =>
              const PlayerFeatureFlagsState(isVpnTransportActive: true),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
          await foregroundKeeper.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await Future<void>.delayed(Duration.zero);

        await container
            .read(playerSessionProvider(movieIntent).notifier)
            .connectCastDevice(pinnedChromecast.id);
        await Future<void>.delayed(Duration.zero);

        expect(castService.disconnectCount, 1);
        final PlayerSessionViewState state = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(state.isCasting, isFalse);
        expect(state.errorKind, isNull);
        expect(
          state.transientNoticeKind,
          PlayerTransientNoticeKind.transcodingNotPermittedRolledBack,
        );
      },
    );

    // Context: VpnCastRelayService unexpectedly emits null on sessionStream mid-cast (e.g., WireGuard tunnel drop or Wi-Fi IPv4 change).
    // Expected result: Disconnects Cast, stops Android foreground keeper, clears isVpnCastRelayActive, resumes local playback at T_remote, and shows castVpnRelayStartFailed notice.
    test(
      'relaySessionStream_droppedMidCast_disconnectsCastStopsForegroundAndResumesLocally',
      () async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            buildVpnLoopbackPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final FakeVpnCastForegroundKeeperService foregroundKeeper =
            FakeVpnCastForegroundKeeperService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          foregroundKeeperService: foregroundKeeper,
          sessionReader: () => vpnSession,
          flagsReader: () =>
              const PlayerFeatureFlagsState(isVpnTransportActive: true),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
          await foregroundKeeper.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await Future<void>.delayed(Duration.zero);

        await container
            .read(playerSessionProvider(movieIntent).notifier)
            .connectCastDevice(pinnedChromecast.id);
        await Future<void>.delayed(Duration.zero);

        const Duration remotePosition = Duration(minutes: 33, seconds: 12);
        castService.emitSessionState(
          castService.currentSessionState.copyWith(
            position: remotePosition,
            playbackStatus: CastPlaybackStatus.playing,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        // Simulate unexpected tunnel drop or Wi-Fi IP change tearing down relay.
        relayService.emitSession(null);
        await Future<void>.delayed(Duration.zero);

        expect(castService.disconnectCount, 1);
        expect(foregroundKeeper.stopRequests, hasLength(1));
        expect(engine.openMediaRequests.last.startPosition, remotePosition);
        final PlayerSessionViewState finalState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(finalState.isCasting, isFalse);
        expect(finalState.isVpnCastRelayActive, isFalse);
        expect(
          finalState.transientNoticeKind,
          PlayerTransientNoticeKind.castVpnRelayStartFailed,
        );
      },
    );

    // Context: App is backgrounded (AppLifecycleState.paused) while casting over VPN and native cast_events emits a disconnected session (wasDisconnectedFromNotification: false).
    // Expected result: Stops LAN relay and foreground keeper and restores local playback at T_remote in a paused state (autoPlay: false) so audio never plays unexpectedly while backgrounded.
    test(
      'castSessionStream_backgroundDisconnect_stopsRelayAndResumesPaused',
      () async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            buildVpnLoopbackPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final FakeVpnCastForegroundKeeperService foregroundKeeper =
            FakeVpnCastForegroundKeeperService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          foregroundKeeperService: foregroundKeeper,
          sessionReader: () => vpnSession,
          flagsReader: () =>
              const PlayerFeatureFlagsState(isVpnTransportActive: true),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
          await foregroundKeeper.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await Future<void>.delayed(Duration.zero);

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(movieIntent).notifier,
        );
        await notifier.connectCastDevice(pinnedChromecast.id);
        await Future<void>.delayed(Duration.zero);

        const Duration remotePosition = Duration(minutes: 17, seconds: 45);
        castService.emitSessionState(
          castService.currentSessionState.copyWith(
            position: remotePosition,
            playbackStatus: CastPlaybackStatus.playing,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        await notifier.handleAppLifecycleChanged(AppLifecycleState.paused);
        await Future<void>.delayed(Duration.zero);

        // Native cast_events reports disconnect with wasDisconnectedFromNotification == false.
        castService.emitSessionState(CastSessionState.disconnected);
        await Future<void>.delayed(Duration.zero);

        expect(relayService.stopRequests, hasLength(1));
        expect(foregroundKeeper.stopRequests, hasLength(1));
        expect(engine.openMediaRequests.last.startPosition, remotePosition);
        expect(engine.openMediaRequests.last.autoPlay, isFalse);
        final PlayerSessionViewState finalState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(finalState.isCasting, isFalse);
        expect(finalState.isVpnCastRelayActive, isFalse);
        expect(
          finalState.transientNoticeKind,
          PlayerTransientNoticeKind.castDisconnectedResumedLocally,
        );
      },
    );

    // Context: App is backgrounded (AppLifecycleState.paused) while casting over VPN and VpnCastRelayService drops mid-cast (emits null on sessionStream).
    // Expected result: Disconnects Cast, stops the Android foreground keeper, and restores local playback at T_remote in a paused state (autoPlay: false) with castVpnRelayStartFailed notice.
    test(
      'relaySessionStream_droppedWhileBackgrounded_stopsForegroundAndResumesPaused',
      () async {
        final FakeOpenfinPlayerEngine engine = FakeOpenfinPlayerEngine();
        final FakeJellyfinPlaybackService playbackService =
            buildVpnLoopbackPlaybackService();
        final FakePlayerDeviceControlService deviceControls =
            FakePlayerDeviceControlService();
        final FakePlayerCastService castService = FakePlayerCastService(
          initialDevices: const <CastDeviceDescriptor>[pinnedChromecast],
        );
        final FakeVpnCastRelayService relayService = FakeVpnCastRelayService();
        final FakeVpnCastForegroundKeeperService foregroundKeeper =
            FakeVpnCastForegroundKeeperService();
        final ProviderContainer container = createContainer(
          engine: engine,
          playbackService: playbackService,
          deviceControls: deviceControls,
          castService: castService,
          vpnRelayService: relayService,
          foregroundKeeperService: foregroundKeeper,
          sessionReader: () => vpnSession,
          flagsReader: () =>
              const PlayerFeatureFlagsState(isVpnTransportActive: true),
        );
        addTearDown(() async {
          container.dispose();
          await deviceControls.dispose();
          await castService.dispose();
          await relayService.dispose();
          await foregroundKeeper.dispose();
        });

        final ProviderSubscription<PlayerSessionViewState> sub = container
            .listen(playerSessionProvider(movieIntent), (_, _) {});
        addTearDown(sub.close);

        await Future<void>.delayed(Duration.zero);

        final PlayerSessionNotifier notifier = container.read(
          playerSessionProvider(movieIntent).notifier,
        );
        await notifier.connectCastDevice(pinnedChromecast.id);
        await Future<void>.delayed(Duration.zero);

        const Duration remotePosition = Duration(minutes: 28, seconds: 5);
        castService.emitSessionState(
          castService.currentSessionState.copyWith(
            position: remotePosition,
            playbackStatus: CastPlaybackStatus.playing,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        await notifier.handleAppLifecycleChanged(AppLifecycleState.paused);
        await Future<void>.delayed(Duration.zero);

        // Simulate mid-cast relay drop while app is backgrounded.
        relayService.emitSession(null);
        await Future<void>.delayed(Duration.zero);

        expect(castService.disconnectCount, 1);
        expect(foregroundKeeper.stopRequests, hasLength(1));
        expect(engine.openMediaRequests.last.startPosition, remotePosition);
        expect(engine.openMediaRequests.last.autoPlay, isFalse);
        final PlayerSessionViewState finalState = container.read(
          playerSessionProvider(movieIntent),
        );
        expect(finalState.isCasting, isFalse);
        expect(finalState.isVpnCastRelayActive, isFalse);
        expect(
          finalState.transientNoticeKind,
          PlayerTransientNoticeKind.castVpnRelayStartFailed,
        );
      },
    );
  });
}
