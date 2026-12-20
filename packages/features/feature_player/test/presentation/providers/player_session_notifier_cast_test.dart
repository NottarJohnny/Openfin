import 'dart:async';

import 'package:feature_player/feature_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../support/fake_jellyfin_playback_service.dart';
import '../../support/fake_openfin_player_engine.dart';
import '../../support/fake_openfin_player_engine_factory.dart';
import '../../support/fake_player_cast_service.dart';
import '../../support/fake_player_device_control_service.dart';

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

    ProviderContainer createContainer({
      required FakeOpenfinPlayerEngine engine,
      required FakeJellyfinPlaybackService playbackService,
      required FakePlayerDeviceControlService deviceControls,
      required FakePlayerCastService castService,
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
          playerJellyfinSessionProvider.overrideWithValue(validSession),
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
  });
}
