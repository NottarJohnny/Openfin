import 'dart:async';

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

final class _FakeTrailerStreamResolverService
    implements TrailerStreamResolverService {
  final List<ResolveTrailerStreamRequest> requests =
      <ResolveTrailerStreamRequest>[];
  ObjectResult<ResolvedTrailerStream> Function(
    ResolveTrailerStreamRequest request,
  )?
  handler;

  @override
  Future<ObjectResult<ResolvedTrailerStream>> resolveTrailerStream(
    ResolveTrailerStreamRequest request,
  ) async {
    requests.add(request);
    if (handler != null) {
      return handler!(request);
    }
    return ObjectResult<ResolvedTrailerStream>.success(
      actionType: ResultActionType.fetch,
      data: ResolvedTrailerStream(
        videoStreamUrl:
            'https://cdn.example.com/${request.trailer.id}/video.mp4',
        audioStreamUrl:
            'https://cdn.example.com/${request.trailer.id}/audio.m4a',
        origin: request.trailer.origin,
        externalLaunchUrl: request.trailer.externalLaunchUrl,
      ),
    );
  }
}

final class _FakeOpenfinPlayerEngine implements OpenfinPlayerEngine {
  final StreamController<PlayerEngineState> _controller =
      StreamController<PlayerEngineState>.broadcast();
  PlayerEngineState _state = PlayerEngineState.initial;

  final List<OpenPlayerMediaRequest> openRequests = <OpenPlayerMediaRequest>[];
  final List<double> setVolumes = <double>[];
  int playCalls = 0;
  int pauseCalls = 0;
  int stopCalls = 0;
  int disposeCalls = 0;
  bool failOpenMedia = false;
  Completer<ActionResult>? pendingOpenMediaCompleter;

  @override
  Stream<PlayerEngineState> get stateStream => _controller.stream;

  @override
  PlayerEngineState get currentState => _state;

  void emitEngineState(PlayerEngineState nextState) {
    _state = nextState;
    if (!_controller.isClosed) {
      _controller.add(nextState);
    }
  }

  @override
  Future<ActionResult> openMedia(OpenPlayerMediaRequest request) async {
    openRequests.add(request);
    final Completer<ActionResult>? pendingCompleter = pendingOpenMediaCompleter;
    if (pendingCompleter != null) {
      return pendingCompleter.future;
    }
    if (failOpenMedia) {
      return const ActionResult.failure(
        actionType: ResultActionType.command,
        error: OpenfinError(
          code: OpenfinErrorCodes.trailerStreamResolutionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.trailerStreamResolutionFailed,
          technicalMessage: 'Open media failed.',
        ),
      );
    }
    emitEngineState(_state.copyWith(status: PlayerEngineStatus.playing));
    return const ActionResult.success(actionType: ResultActionType.command);
  }

  @override
  Future<ActionResult> play(PlayerPlaybackCommandRequest request) async {
    playCalls += 1;
    emitEngineState(_state.copyWith(status: PlayerEngineStatus.playing));
    return const ActionResult.success(actionType: ResultActionType.command);
  }

  @override
  Future<ActionResult> pause(PlayerPlaybackCommandRequest request) async {
    pauseCalls += 1;
    emitEngineState(_state.copyWith(status: PlayerEngineStatus.paused));
    return const ActionResult.success(actionType: ResultActionType.command);
  }

  @override
  Future<ActionResult> seek(SeekPlayerRequest request) async =>
      const ActionResult.success(actionType: ResultActionType.command);

  @override
  Future<ActionResult> setAudioTrack(
    SetPlayerAudioTrackRequest request,
  ) async => const ActionResult.success(actionType: ResultActionType.command);

  @override
  Future<ActionResult> setSubtitleTrack(
    SetPlayerSubtitleTrackRequest request,
  ) async => const ActionResult.success(actionType: ResultActionType.command);

  @override
  Future<ActionResult> setPlaybackSpeed(
    SetPlayerPlaybackSpeedRequest request,
  ) async => const ActionResult.success(actionType: ResultActionType.command);

  @override
  Future<ActionResult> setVolume(SetPlayerEngineVolumeRequest request) async {
    setVolumes.add(request.volume);
    return const ActionResult.success(actionType: ResultActionType.command);
  }

  @override
  Future<ActionResult> setVideoFit(SetPlayerVideoFitRequest request) async =>
      const ActionResult.success(actionType: ResultActionType.command);

  @override
  Future<ActionResult> applySubtitleStyle(
    ApplyPlayerSubtitleStyleRequest request,
  ) async => const ActionResult.success(actionType: ResultActionType.command);

  @override
  Future<ActionResult> stop(PlayerPlaybackCommandRequest request) async {
    stopCalls += 1;
    emitEngineState(_state.copyWith(status: PlayerEngineStatus.idle));
    return const ActionResult.success(actionType: ResultActionType.command);
  }

  @override
  Future<ActionResult> disposeEngine(
    PlayerPlaybackCommandRequest request,
  ) async {
    disposeCalls += 1;
    await _controller.close();
    return const ActionResult.success(actionType: ResultActionType.command);
  }
}

final class _FakeOpenfinPlayerEngineFactory
    implements OpenfinPlayerEngineFactory {
  final List<_FakeOpenfinPlayerEngine> createdEngines =
      <_FakeOpenfinPlayerEngine>[];

  @override
  OpenfinPlayerEngine createEngine() {
    final _FakeOpenfinPlayerEngine engine = _FakeOpenfinPlayerEngine();
    createdEngines.add(engine);
    return engine;
  }
}

void main() {
  group('AmbientTrailerPlaybackControllerTest', () {
    const Duration testSettleDelay = Duration(milliseconds: 25);

    MediaTrailerSource buildTrailer(String id) {
      return MediaTrailerSource(
        id: id,
        origin: MediaTrailerOrigin.youtube,
        kind: MediaTrailerKind.trailer,
        name: 'Trailer $id',
        isOfficial: true,
        languageCode: 'en',
        youtubeVideoKey: id,
        externalLaunchUrl: 'https://www.youtube.com/watch?v=$id',
      );
    }

    // Context: A detail item with a trailer is configured with autoplay enabled.
    // Expected result: Waits for the settle delay before resolving and opening muted looping playback.
    test('configure_afterSettleDelay_startsMutedLoopingPlayback', () async {
      final _FakeTrailerStreamResolverService resolver =
          _FakeTrailerStreamResolverService();
      final _FakeOpenfinPlayerEngineFactory engineFactory =
          _FakeOpenfinPlayerEngineFactory();
      final AmbientTrailerPlaybackController controller =
          AmbientTrailerPlaybackController(
            streamResolverService: resolver,
            playerEngineFactory: engineFactory,
            settleDelay: testSettleDelay,
          );
      addTearDown(controller.dispose);

      await controller.configure(
        trailer: buildTrailer('yt_alpha'),
        isTrailersCapabilityEnabled: true,
        isAutoplayEnabled: true,
        isReducedMotionActive: false,
      );

      expect(
        controller.currentState.status,
        equals(AmbientTrailerPlaybackStatus.settling),
      );
      expect(resolver.requests, isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(resolver.requests, hasLength(1));
      expect(engineFactory.createdEngines, hasLength(1));
      final OpenPlayerMediaRequest opened =
          engineFactory.createdEngines.single.openRequests.single;
      expect(opened.initialVolume, equals(0.0));
      expect(opened.loop, isTrue);
      expect(opened.initialVideoFit, equals(PlayerVideoFitMode.cover));
      expect(
        controller.currentState.status,
        equals(AmbientTrailerPlaybackStatus.playing),
      );
      expect(controller.currentState.shouldShowVideo, isTrue);
      expect(controller.currentState.isMuted, isTrue);
    });

    // Context: User switches rapidly between two detail items before the first settles, then unmutes and switches again.
    // Expected result: Cancels the first item's timer, never resolves the first item, and resets mute to true on subsequent switch.
    test(
      'configure_rapidSwitchAndMuteReset_cancelsPreviousTimerAndResetsMute',
      () async {
        final _FakeTrailerStreamResolverService resolver =
            _FakeTrailerStreamResolverService();
        final _FakeOpenfinPlayerEngineFactory engineFactory =
            _FakeOpenfinPlayerEngineFactory();
        final AmbientTrailerPlaybackController controller =
            AmbientTrailerPlaybackController(
              streamResolverService: resolver,
              playerEngineFactory: engineFactory,
              settleDelay: testSettleDelay,
            );
        addTearDown(controller.dispose);

        await controller.configure(
          trailer: buildTrailer('item_1'),
          isTrailersCapabilityEnabled: true,
          isAutoplayEnabled: true,
          isReducedMotionActive: false,
        );
        await controller.configure(
          trailer: buildTrailer('item_2'),
          isTrailersCapabilityEnabled: true,
          isAutoplayEnabled: true,
          isReducedMotionActive: false,
        );

        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(resolver.requests, hasLength(1));
        expect(resolver.requests.single.trailer.id, equals('item_2'));
        expect(controller.currentState.isMuted, isTrue);

        await controller.toggleMute();
        expect(controller.currentState.isMuted, isFalse);

        await controller.configure(
          trailer: buildTrailer('item_3'),
          isTrailersCapabilityEnabled: true,
          isAutoplayEnabled: true,
          isReducedMotionActive: false,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(engineFactory.createdEngines.first.disposeCalls, equals(1));
        expect(controller.currentState.isMuted, isTrue);
        expect(
          controller.currentState.status,
          equals(AmbientTrailerPlaybackStatus.playing),
        );
      },
    );

    // Context: Ambient trailer is playing muted and user taps the Mute/Unmute toggle twice.
    // Expected result: Sends volume 100.0 then 0.0 to the active engine and updates isMuted state.
    test('toggleMute_whilePlaying_updatesEngineVolumeAndState', () async {
      final _FakeTrailerStreamResolverService resolver =
          _FakeTrailerStreamResolverService();
      final _FakeOpenfinPlayerEngineFactory engineFactory =
          _FakeOpenfinPlayerEngineFactory();
      final AmbientTrailerPlaybackController controller =
          AmbientTrailerPlaybackController(
            streamResolverService: resolver,
            playerEngineFactory: engineFactory,
            settleDelay: testSettleDelay,
          );
      addTearDown(controller.dispose);

      await controller.configure(
        trailer: buildTrailer('yt_mute'),
        isTrailersCapabilityEnabled: true,
        isAutoplayEnabled: true,
        isReducedMotionActive: false,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      await controller.toggleMute();
      expect(controller.currentState.isMuted, isFalse);
      expect(
        engineFactory.createdEngines.single.setVolumes,
        equals(<double>[100.0]),
      );

      await controller.toggleMute();
      expect(controller.currentState.isMuted, isTrue);
      expect(
        engineFactory.createdEngines.single.setVolumes,
        equals(<double>[100.0, 0.0]),
      );
    });

    // Context: OS Reduced Motion accessibility setting is active.
    // Expected result: Suppresses ambient trailer resolution and remains idle on static backdrop.
    test('configure_reducedMotionActive_suppressesAutoplay', () async {
      final _FakeTrailerStreamResolverService resolver =
          _FakeTrailerStreamResolverService();
      final _FakeOpenfinPlayerEngineFactory engineFactory =
          _FakeOpenfinPlayerEngineFactory();
      final AmbientTrailerPlaybackController controller =
          AmbientTrailerPlaybackController(
            streamResolverService: resolver,
            playerEngineFactory: engineFactory,
            settleDelay: testSettleDelay,
          );
      addTearDown(controller.dispose);

      await controller.configure(
        trailer: buildTrailer('yt_rm'),
        isTrailersCapabilityEnabled: true,
        isAutoplayEnabled: true,
        isReducedMotionActive: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(resolver.requests, isEmpty);
      expect(engineFactory.createdEngines, isEmpty);
      expect(
        controller.currentState.status,
        equals(AmbientTrailerPlaybackStatus.idle),
      );
      expect(controller.currentState.shouldShowVideo, isFalse);
    });

    // Context: Ambient trailer is playing and background_trailer_autoplay is toggled OFF live.
    // Expected result: Stops and disposes the active engine immediately and reverts to idle.
    test(
      'configure_autoplayToggledOffLive_disposesEngineAndRevertsIdle',
      () async {
        final _FakeTrailerStreamResolverService resolver =
            _FakeTrailerStreamResolverService();
        final _FakeOpenfinPlayerEngineFactory engineFactory =
            _FakeOpenfinPlayerEngineFactory();
        final AmbientTrailerPlaybackController controller =
            AmbientTrailerPlaybackController(
              streamResolverService: resolver,
              playerEngineFactory: engineFactory,
              settleDelay: testSettleDelay,
            );
        addTearDown(controller.dispose);

        final MediaTrailerSource trailer = buildTrailer('yt_live_off');
        await controller.configure(
          trailer: trailer,
          isTrailersCapabilityEnabled: true,
          isAutoplayEnabled: true,
          isReducedMotionActive: false,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(controller.currentState.shouldShowVideo, isTrue);

        await controller.configure(
          trailer: trailer,
          isTrailersCapabilityEnabled: true,
          isAutoplayEnabled: false,
          isReducedMotionActive: false,
        );

        expect(engineFactory.createdEngines.single.stopCalls, equals(0));
        expect(engineFactory.createdEngines.single.disposeCalls, equals(1));
        expect(controller.activeEngine, isNull);
        expect(
          controller.currentState.status,
          equals(AmbientTrailerPlaybackStatus.idle),
        );
        expect(controller.currentState.shouldShowVideo, isFalse);
      },
    );

    // Context: Ambient trailer is playing (unmuted) and header scrolls out of view, then returns.
    // Expected result: Pauses and resets volume to muted on scroll-out; resumes muted on scroll-back.
    test('setHeaderVisible_scrollOutAndBack_pausesThenResumesMuted', () async {
      final _FakeTrailerStreamResolverService resolver =
          _FakeTrailerStreamResolverService();
      final _FakeOpenfinPlayerEngineFactory engineFactory =
          _FakeOpenfinPlayerEngineFactory();
      final AmbientTrailerPlaybackController controller =
          AmbientTrailerPlaybackController(
            streamResolverService: resolver,
            playerEngineFactory: engineFactory,
            settleDelay: testSettleDelay,
          );
      addTearDown(controller.dispose);

      await controller.configure(
        trailer: buildTrailer('yt_scroll'),
        isTrailersCapabilityEnabled: true,
        isAutoplayEnabled: true,
        isReducedMotionActive: false,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await controller.toggleMute();
      expect(controller.currentState.isMuted, isFalse);

      await controller.setHeaderVisible(false);
      expect(
        controller.currentState.status,
        equals(AmbientTrailerPlaybackStatus.paused),
      );
      expect(controller.currentState.isMuted, isTrue);
      expect(engineFactory.createdEngines.single.pauseCalls, equals(1));

      await controller.setHeaderVisible(true);
      expect(
        controller.currentState.status,
        equals(AmbientTrailerPlaybackStatus.playing),
      );
      expect(controller.currentState.isMuted, isTrue);
      expect(engineFactory.createdEngines.single.playCalls, equals(1));
    });

    // Context: Trailer stream resolution fails for an ambient trailer.
    // Expected result: Transitions silently to failed state with shouldShowVideo false and no engine allocated.
    test(
      'configure_streamResolutionFails_degradesSilentlyToBackdrop',
      () async {
        final _FakeTrailerStreamResolverService resolver =
            _FakeTrailerStreamResolverService()
              ..handler = (ResolveTrailerStreamRequest request) =>
                  const ObjectResult<ResolvedTrailerStream>.failure(
                    actionType: ResultActionType.fetch,
                    error: OpenfinError(
                      code: OpenfinErrorCodes.trailerStreamRestricted,
                      localizationKey:
                          OpenfinErrorLocalizationKeys.trailerStreamRestricted,
                      technicalMessage: 'Age restricted',
                    ),
                  );
        final _FakeOpenfinPlayerEngineFactory engineFactory =
            _FakeOpenfinPlayerEngineFactory();
        final AmbientTrailerPlaybackController controller =
            AmbientTrailerPlaybackController(
              streamResolverService: resolver,
              playerEngineFactory: engineFactory,
              settleDelay: testSettleDelay,
            );
        addTearDown(controller.dispose);

        await controller.configure(
          trailer: buildTrailer('yt_fail'),
          isTrailersCapabilityEnabled: true,
          isAutoplayEnabled: true,
          isReducedMotionActive: false,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(engineFactory.createdEngines, isEmpty);
        expect(
          controller.currentState.status,
          equals(AmbientTrailerPlaybackStatus.failed),
        );
        expect(controller.currentState.shouldShowVideo, isFalse);
        expect(controller.currentState.shouldShowMuteToggle, isFalse);
      },
    );

    // Context: Ambient trailer is playing and AmbientTrailerFocusCoordinator emits a focus-lost event.
    // Expected result: Immediately disposes the active engine to release decoder RAM and resets audio to muted.
    test('focusCoordinator_notifyFocusLost_disposesAmbientEngine', () async {
      final _FakeTrailerStreamResolverService resolver =
          _FakeTrailerStreamResolverService();
      final _FakeOpenfinPlayerEngineFactory engineFactory =
          _FakeOpenfinPlayerEngineFactory();
      final AmbientTrailerFocusCoordinator coordinator =
          AmbientTrailerFocusCoordinator();
      final AmbientTrailerPlaybackController controller =
          AmbientTrailerPlaybackController(
            streamResolverService: resolver,
            playerEngineFactory: engineFactory,
            focusCoordinator: coordinator,
            settleDelay: testSettleDelay,
          );
      addTearDown(() async {
        await controller.dispose();
        await coordinator.dispose();
      });

      await controller.configure(
        trailer: buildTrailer('yt_focus'),
        isTrailersCapabilityEnabled: true,
        isAutoplayEnabled: true,
        isReducedMotionActive: false,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(controller.currentState.shouldShowVideo, isTrue);

      coordinator.notifyFocusLost();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(
        controller.currentState.status,
        equals(AmbientTrailerPlaybackStatus.paused),
      );
      expect(controller.currentState.isMuted, isTrue);
      expect(controller.currentState.hasActiveEngine, isFalse);
      expect(controller.activeEngine, isNull);
      expect(engineFactory.createdEngines.single.disposeCalls, equals(1));
    });

    // Context: Ambient trailer is playing when pauseForExternalFocus or setAppResumed(false) is triggered.
    // Expected result: Both fully dispose the active engine (hasActiveEngine == false, activeEngine == null) without a redundant stop() call, and resume recreates a muted engine.
    test(
      'setAppResumed_backgroundedAndExternalFocus_disposesEngineCompletely',
      () async {
        final _FakeTrailerStreamResolverService resolver =
            _FakeTrailerStreamResolverService();
        final _FakeOpenfinPlayerEngineFactory engineFactory =
            _FakeOpenfinPlayerEngineFactory();
        final AmbientTrailerPlaybackController controller =
            AmbientTrailerPlaybackController(
              streamResolverService: resolver,
              playerEngineFactory: engineFactory,
              settleDelay: testSettleDelay,
            );
        addTearDown(controller.dispose);

        await controller.configure(
          trailer: buildTrailer('yt_bg'),
          isTrailersCapabilityEnabled: true,
          isAutoplayEnabled: true,
          isReducedMotionActive: false,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(controller.currentState.hasActiveEngine, isTrue);
        expect(controller.activeEngine, isNotNull);

        await controller.setAppResumed(false);
        expect(controller.currentState.hasActiveEngine, isFalse);
        expect(controller.activeEngine, isNull);
        expect(engineFactory.createdEngines.first.stopCalls, equals(0));
        expect(engineFactory.createdEngines.first.disposeCalls, equals(1));

        // Returning to foreground re-settles and allocates a fresh muted engine.
        await controller.setAppResumed(true);
        await Future<void>.delayed(const Duration(milliseconds: 60));
        expect(engineFactory.createdEngines, hasLength(2));
        expect(controller.currentState.hasActiveEngine, isTrue);

        // Explicit pauseForExternalFocus also fully disposes the second engine.
        await controller.pauseForExternalFocus();
        expect(controller.currentState.hasActiveEngine, isFalse);
        expect(controller.activeEngine, isNull);
        expect(engineFactory.createdEngines.last.stopCalls, equals(0));
        expect(engineFactory.createdEngines.last.disposeCalls, equals(1));
      },
    );

    // Context: pauseForExternalFocus fires while openMedia is still awaiting completion on the allocated engine.
    // Expected result: External focus disposes the engine immediately and the stale openMedia completion leaves activeEngine null and hasActiveEngine false without resurrecting playback.
    test(
      'pauseForExternalFocus_duringInFlightOpenMedia_disposesCleanlyWithoutResurrection',
      () async {
        final _FakeTrailerStreamResolverService resolver =
            _FakeTrailerStreamResolverService();
        final Completer<ActionResult> openCompleter = Completer<ActionResult>();
        final _SuspendedOpenEngineFactory suspendedFactory =
            _SuspendedOpenEngineFactory(openCompleter);
        final AmbientTrailerPlaybackController suspendedController =
            AmbientTrailerPlaybackController(
              streamResolverService: resolver,
              playerEngineFactory: suspendedFactory,
              settleDelay: testSettleDelay,
            );
        addTearDown(suspendedController.dispose);

        await suspendedController.configure(
          trailer: buildTrailer('yt_inflight'),
          isTrailersCapabilityEnabled: true,
          isAutoplayEnabled: true,
          isReducedMotionActive: false,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(suspendedFactory.createdEngines, hasLength(1));
        expect(
          suspendedFactory.createdEngines.single.openRequests,
          hasLength(1),
        );
        expect(suspendedController.currentState.hasActiveEngine, isTrue);

        // Lose external focus while openMedia is still pending.
        await suspendedController.pauseForExternalFocus();
        expect(suspendedController.activeEngine, isNull);
        expect(suspendedController.currentState.hasActiveEngine, isFalse);
        expect(suspendedFactory.createdEngines.single.disposeCalls, equals(1));

        // Now complete the stale in-flight openMedia call.
        openCompleter.complete(
          const ActionResult.success(actionType: ResultActionType.command),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(suspendedController.activeEngine, isNull);
        expect(suspendedController.currentState.hasActiveEngine, isFalse);
        expect(
          suspendedController.currentState.status,
          equals(AmbientTrailerPlaybackStatus.paused),
        );
        expect(suspendedFactory.createdEngines.single.disposeCalls, equals(1));
      },
    );
  });
}

final class _SuspendedOpenEngineFactory implements OpenfinPlayerEngineFactory {
  _SuspendedOpenEngineFactory(this._openCompleter);

  final Completer<ActionResult> _openCompleter;
  final List<_FakeOpenfinPlayerEngine> createdEngines =
      <_FakeOpenfinPlayerEngine>[];

  @override
  OpenfinPlayerEngine createEngine() {
    final _FakeOpenfinPlayerEngine engine = _FakeOpenfinPlayerEngine()
      ..pendingOpenMediaCompleter = _openCompleter;
    createdEngines.add(engine);
    return engine;
  }
}
