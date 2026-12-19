import 'package:feature_player/feature_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../support/fake_jellyfin_playback_service.dart';
import '../../support/fake_openfin_player_engine.dart';
import '../../support/fake_openfin_player_engine_factory.dart';
import '../../support/fake_player_device_control_service.dart';

final class _FakeTrailerStreamResolverService
    implements TrailerStreamResolverService {
  _FakeTrailerStreamResolverService(this._handler);

  final Future<ObjectResult<ResolvedTrailerStream>> Function(
    ResolveTrailerStreamRequest request,
  )
  _handler;

  final List<ResolveTrailerStreamRequest> requests =
      <ResolveTrailerStreamRequest>[];

  @override
  Future<ObjectResult<ResolvedTrailerStream>> resolveTrailerStream(
    ResolveTrailerStreamRequest request,
  ) {
    requests.add(request);
    return _handler(request);
  }
}

final class _FakeExternalUrlLauncherService
    implements ExternalUrlLauncherService {
  _FakeExternalUrlLauncherService({this.shouldFail = false});

  final bool shouldFail;
  final List<LaunchExternalUrlRequest> launchRequests =
      <LaunchExternalUrlRequest>[];

  @override
  Future<ActionResult> launchExternalUrl(
    LaunchExternalUrlRequest request,
  ) async {
    launchRequests.add(request);
    if (shouldFail) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: const OpenfinError(
          code: OpenfinErrorCodes.externalUrlLaunchFailed,
          localizationKey: OpenfinErrorLocalizationKeys.externalUrlLaunchFailed,
          technicalMessage: 'No external browser available.',
        ),
      );
    }
    return ActionResult.success(actionType: request.actionType);
  }
}

void main() {
  group('TrailerPlayerSessionNotifierTest', () {
    Future<void> flushMicrotasks() async {
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    }

    // Context: Fullscreen trailer session launches a Jellyfin Local Trailer with audio enabled.
    // Expected result: Opens media at initialVolume 100.0 without looping, enables wakelock, supports mute toggle, and makes zero JellyfinPlaybackService reporting calls (watch-status invariance).
    test(
      'build_jellyfinLocalTrailer_playsWithAudioAndZeroJellyfinReporting',
      () async {
        final FakeOpenfinPlayerEngine fakeEngine = FakeOpenfinPlayerEngine();
        final FakeOpenfinPlayerEngineFactory engineFactory =
            FakeOpenfinPlayerEngineFactory(fakeEngine);
        final FakePlayerDeviceControlService deviceControl =
            FakePlayerDeviceControlService();
        final FakeJellyfinPlaybackService jellyfinPlaybackService =
            FakeJellyfinPlaybackService();
        final _FakeTrailerStreamResolverService
        resolver = _FakeTrailerStreamResolverService(
          (
            ResolveTrailerStreamRequest request,
          ) async => ObjectResult<ResolvedTrailerStream>.success(
            actionType: request.actionType,
            data: ResolvedTrailerStream(
              videoStreamUrl:
                  'https://jellyfin.example.com/Videos/tr-1/stream?Static=true',
              httpHeaders: const <String, String>{
                'Authorization': 'MediaBrowser Token="abc"',
              },
              origin: MediaTrailerOrigin.jellyfinLocal,
            ),
          ),
        );

        final TrailerPlaybackIntent intent = TrailerPlaybackIntent(
          mediaTitle: 'Dune: Part Two',
          trailer: MediaTrailerSource(
            id: 'tr-1',
            origin: MediaTrailerOrigin.jellyfinLocal,
            kind: MediaTrailerKind.trailer,
            name: 'Local Trailer',
            directStreamUrl:
                'https://jellyfin.example.com/Videos/tr-1/stream?Static=true',
            httpHeaders: const <String, String>{
              'Authorization': 'MediaBrowser Token="abc"',
            },
          ),
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            playerEngineFactoryProvider.overrideWithValue(engineFactory),
            playerDeviceControlServiceProvider.overrideWithValue(deviceControl),
            trailerStreamResolverServiceProvider.overrideWithValue(resolver),
            jellyfinPlaybackServiceProvider.overrideWithValue(
              jellyfinPlaybackService,
            ),
          ],
        );
        addTearDown(container.dispose);

        final ProviderSubscription<TrailerPlayerViewState> sub = container
            .listen(trailerPlayerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await flushMicrotasks();

        final TrailerPlayerViewState state = container.read(
          trailerPlayerSessionProvider(intent),
        );
        expect(state.isInitializing, isFalse);
        expect(state.errorKind, isNull);
        expect(state.isMuted, isFalse);
        expect(fakeEngine.openMediaRequests, hasLength(1));
        expect(
          fakeEngine.openMediaRequests.single.initialVolume,
          equals(100.0),
        );
        expect(fakeEngine.openMediaRequests.single.loop, isFalse);
        expect(deviceControl.wakelockStates, contains(true));

        final TrailerPlayerSessionNotifier notifier = container.read(
          trailerPlayerSessionProvider(intent).notifier,
        );
        await notifier.toggleMute();
        expect(
          container.read(trailerPlayerSessionProvider(intent)).isMuted,
          isTrue,
        );
        expect(fakeEngine.volumeRequests.last.volume, equals(0.0));

        await notifier.closeSession();

        // Watch-status invariance: zero Jellyfin playback reporting calls.
        expect(jellyfinPlaybackService.playbackInfoRequests, isEmpty);
        expect(jellyfinPlaybackService.startRequests, isEmpty);
        expect(jellyfinPlaybackService.progressRequests, isEmpty);
        expect(jellyfinPlaybackService.stoppedRequests, isEmpty);
      },
    );

    // Context: YouTube stream resolution returns trailerStreamRestricted while the trailer has an external YouTube URL.
    // Expected result: Maps to TrailerPlayerErrorKind.restricted, keeps canOpenExternally true, and launches external URL on openExternally().
    test(
      'build_restrictedYoutubeTrailer_setsRestrictedErrorAndSupportsExternalLaunch',
      () async {
        final FakeOpenfinPlayerEngine fakeEngine = FakeOpenfinPlayerEngine();
        final FakeOpenfinPlayerEngineFactory engineFactory =
            FakeOpenfinPlayerEngineFactory(fakeEngine);
        final FakePlayerDeviceControlService deviceControl =
            FakePlayerDeviceControlService();
        final _FakeExternalUrlLauncherService launcher =
            _FakeExternalUrlLauncherService();
        final _FakeTrailerStreamResolverService resolver =
            _FakeTrailerStreamResolverService(
              (ResolveTrailerStreamRequest request) async =>
                  ObjectResult<ResolvedTrailerStream>.failure(
                    actionType: request.actionType,
                    error: const OpenfinError(
                      code: OpenfinErrorCodes.trailerStreamRestricted,
                      localizationKey:
                          OpenfinErrorLocalizationKeys.trailerStreamRestricted,
                      technicalMessage: 'Video is age restricted.',
                    ),
                  ),
            );

        final TrailerPlaybackIntent intent = TrailerPlaybackIntent(
          mediaTitle: 'Deadpool & Wolverine',
          trailer: MediaTrailerSource(
            id: 'yt-restricted',
            origin: MediaTrailerOrigin.youtube,
            kind: MediaTrailerKind.trailer,
            name: 'Red Band Trailer',
            youtubeVideoKey: 'yt-restricted',
            externalLaunchUrl: 'https://www.youtube.com/watch?v=yt-restricted',
          ),
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            playerEngineFactoryProvider.overrideWithValue(engineFactory),
            playerDeviceControlServiceProvider.overrideWithValue(deviceControl),
            trailerStreamResolverServiceProvider.overrideWithValue(resolver),
            externalUrlLauncherServiceProvider.overrideWithValue(launcher),
          ],
        );
        addTearDown(container.dispose);

        final ProviderSubscription<TrailerPlayerViewState> sub = container
            .listen(trailerPlayerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await flushMicrotasks();

        final TrailerPlayerViewState state = container.read(
          trailerPlayerSessionProvider(intent),
        );
        expect(state.errorKind, equals(TrailerPlayerErrorKind.restricted));
        expect(state.canOpenExternally, isTrue);
        expect(state.externalLaunchFailed, isFalse);

        final TrailerPlayerSessionNotifier notifier = container.read(
          trailerPlayerSessionProvider(intent).notifier,
        );
        await notifier.openExternally();

        expect(launcher.launchRequests, hasLength(1));
        expect(
          launcher.launchRequests.single.url,
          equals('https://www.youtube.com/watch?v=yt-restricted'),
        );
        expect(
          container
              .read(trailerPlayerSessionProvider(intent))
              .externalLaunchFailed,
          isFalse,
        );
      },
    );

    // Context: User taps Open Externally after a YouTube failure, but the OS launcher returns failure.
    // Expected result: Sets externalLaunchFailed to true so the error card displays an inline notice.
    test(
      'openExternally_launcherFailure_setsExternalLaunchFailedNotice',
      () async {
        final FakeOpenfinPlayerEngine fakeEngine = FakeOpenfinPlayerEngine();
        final FakeOpenfinPlayerEngineFactory engineFactory =
            FakeOpenfinPlayerEngineFactory(fakeEngine);
        final FakePlayerDeviceControlService deviceControl =
            FakePlayerDeviceControlService();
        final _FakeExternalUrlLauncherService launcher =
            _FakeExternalUrlLauncherService(shouldFail: true);
        final _FakeTrailerStreamResolverService resolver =
            _FakeTrailerStreamResolverService(
              (ResolveTrailerStreamRequest request) async =>
                  ObjectResult<ResolvedTrailerStream>.failure(
                    actionType: request.actionType,
                    error: const OpenfinError(
                      code: OpenfinErrorCodes.trailerStreamResolutionFailed,
                      localizationKey: OpenfinErrorLocalizationKeys
                          .trailerStreamResolutionFailed,
                      technicalMessage: 'Extraction failed.',
                    ),
                  ),
            );

        final TrailerPlaybackIntent intent = TrailerPlaybackIntent(
          mediaTitle: 'Oppenheimer',
          trailer: MediaTrailerSource(
            id: 'yt-broken',
            origin: MediaTrailerOrigin.youtube,
            kind: MediaTrailerKind.trailer,
            name: 'Trailer',
            youtubeVideoKey: 'yt-broken',
            externalLaunchUrl: 'https://www.youtube.com/watch?v=yt-broken',
          ),
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            playerEngineFactoryProvider.overrideWithValue(engineFactory),
            playerDeviceControlServiceProvider.overrideWithValue(deviceControl),
            trailerStreamResolverServiceProvider.overrideWithValue(resolver),
            externalUrlLauncherServiceProvider.overrideWithValue(launcher),
          ],
        );
        addTearDown(container.dispose);

        final ProviderSubscription<TrailerPlayerViewState> sub = container
            .listen(trailerPlayerSessionProvider(intent), (_, _) {});
        addTearDown(sub.close);

        await flushMicrotasks();

        final TrailerPlayerSessionNotifier notifier = container.read(
          trailerPlayerSessionProvider(intent).notifier,
        );
        await notifier.openExternally();

        final TrailerPlayerViewState state = container.read(
          trailerPlayerSessionProvider(intent),
        );
        expect(launcher.launchRequests, hasLength(1));
        expect(state.externalLaunchFailed, isTrue);
      },
    );

    // Context: Fullscreen trailer plays and emits multiple steady position ticks before closeSession is invoked.
    // Expected result: Wakelock is edge-triggered once on play (never repeated on ticks), steady ticks cause 0 TrailerPlayerViewState rebuilds while updating timelineProgressListenable, and disposal calls disposeEngine once without redundant stop.
    test(
      'steadyPlaybackAndDispose_edgeTriggeredWakelockZeroRebuildsAndSingleDispose',
      () async {
        final FakeOpenfinPlayerEngine fakeEngine = FakeOpenfinPlayerEngine();
        final FakeOpenfinPlayerEngineFactory engineFactory =
            FakeOpenfinPlayerEngineFactory(fakeEngine);
        final FakePlayerDeviceControlService deviceControl =
            FakePlayerDeviceControlService();
        final _FakeTrailerStreamResolverService resolver =
            _FakeTrailerStreamResolverService(
              (ResolveTrailerStreamRequest request) async =>
                  ObjectResult<ResolvedTrailerStream>.success(
                    actionType: request.actionType,
                    data: ResolvedTrailerStream(
                      videoStreamUrl: 'https://cdn.example.com/trailer.mp4',
                      origin: MediaTrailerOrigin.jellyfinLocal,
                    ),
                  ),
            );

        final TrailerPlaybackIntent intent = TrailerPlaybackIntent(
          mediaTitle: 'Arrival',
          trailer: MediaTrailerSource(
            id: 'tr-edge',
            origin: MediaTrailerOrigin.jellyfinLocal,
            kind: MediaTrailerKind.trailer,
            name: 'Official Trailer',
            directStreamUrl: 'https://cdn.example.com/trailer.mp4',
          ),
        );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            playerEngineFactoryProvider.overrideWithValue(engineFactory),
            playerDeviceControlServiceProvider.overrideWithValue(deviceControl),
            trailerStreamResolverServiceProvider.overrideWithValue(resolver),
          ],
        );
        addTearDown(container.dispose);

        int viewStateRebuildCount = 0;
        final ProviderSubscription<TrailerPlayerViewState> sub = container
            .listen(trailerPlayerSessionProvider(intent), (_, _) {
              viewStateRebuildCount += 1;
            });
        addTearDown(sub.close);

        await flushMicrotasks();

        final TrailerPlayerSessionNotifier notifier = container.read(
          trailerPlayerSessionProvider(intent).notifier,
        );
        expect(deviceControl.wakelockStates, <bool>[true]);

        final int baselineRebuilds = viewStateRebuildCount;
        await Future<void>.delayed(const Duration(milliseconds: 320));
        for (int second = 1; second <= 5; second += 1) {
          fakeEngine.emitState(
            fakeEngine.currentState.copyWith(
              position: Duration(seconds: second),
              bufferedPosition: Duration(seconds: second + 10),
            ),
          );
        }
        await flushMicrotasks();

        // Wakelock remains edge-triggered (still 1 true call) and 0 Riverpod
        // state rebuilds happened on steady ticks.
        expect(deviceControl.wakelockStates, <bool>[true]);
        expect(viewStateRebuildCount, baselineRebuilds);
        expect(notifier.timelineProgressListenable.value.elapsedLabel, '00:01');

        // Close session disposes engine once without calling redundant stop().
        await notifier.closeSession();
        expect(fakeEngine.stopCount, 0);
        expect(fakeEngine.disposeCount, 1);
        expect(deviceControl.wakelockStates, <bool>[true, false]);
      },
    );
  });
}
