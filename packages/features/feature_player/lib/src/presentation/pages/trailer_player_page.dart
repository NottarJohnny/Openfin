import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../domain/player_video_surface_builder.dart';
import '../../l10n/generated/feature_player_localizations.dart';
import '../../l10n/player_time_formatter.dart';
import '../providers/player_video_surface_builder_provider.dart';
import '../providers/trailer_capability_enabled_provider.dart';
import '../providers/trailer_player_session_notifier.dart';
import '../state/trailer_player_view_state.dart';
import '../widgets/player_loading_overlay_widget.dart';
import '../widgets/trailer_player_error_recovery_widget.dart';

/// Top-level fullscreen **Watch Trailer** player page mounted outside the
/// Floating Glass Dock `ShellRoute`.
///
/// ### Lifecycle, Orientation & Live Flag Invariants
/// - Enables full landscape/portrait rotation freedom and immersive sticky
///   system chrome during fullscreen trailer playback, restoring edge-to-edge
///   chrome cleanly on exit.
/// - Listens to [trailerCapabilityEnabledProvider] so toggling
///   `capability.detail.trailers` OFF live while watching a trailer closes the
///   player gracefully and returns to the underlying detail screen.
/// - Reuses [LiquidGlassPlayerHudWidget] in `isMinimalTrailerMode: true` with
///   audio enabled by default and zero `JellyfinPlaybackService` interaction.
final class TrailerPlayerPage extends ConsumerStatefulWidget {
  /// Creates a [TrailerPlayerPage] playing [intent].
  const TrailerPlayerPage({
    required this.intent,
    required this.onClose,
    this.onOpenSettingsIntegrations,
    this.manageSystemOrientation = true,
    super.key,
  });

  /// Immutable trailer playback intent.
  final TrailerPlaybackIntent intent;

  /// Callback invoked to pop `/trailer` and return to the underlying detail
  /// view at its preserved scroll position.
  final VoidCallback onClose;

  /// Optional callback navigating to **Settings → Integrations** on Jellyfin
  /// local trailer authorization failure.
  final VoidCallback? onOpenSettingsIntegrations;

  /// Controls whether [SystemChrome] orientation & immersive mode calls run
  /// (can be set to `false` in headless widget tests).
  final bool manageSystemOrientation;

  @override
  ConsumerState<TrailerPlayerPage> createState() => _TrailerPlayerPageState();
}

final class _TrailerPlayerPageState extends ConsumerState<TrailerPlayerPage>
    with WidgetsBindingObserver {
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.manageSystemOrientation) {
      unawaited(_enterImmersiveTrailerMode());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    unawaited(
      ref
          .read(trailerPlayerSessionProvider(widget.intent).notifier)
          .handleAppLifecycleChanged(state),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (widget.manageSystemOrientation) {
      unawaited(_restoreSystemChrome());
    }
    super.dispose();
  }

  Future<void> _enterImmersiveTrailerMode() async {
    await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _restoreSystemChrome() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[]);
  }

  /// Maximum time awaited for engine teardown before popping `/trailer` so
  /// route dismissal is always immediate and never stalls on native WebView
  /// platform channels.
  static const Duration _closeTeardownTimeout = Duration(milliseconds: 300);

  Future<void> _handleClose() async {
    if (_isClosing) {
      return;
    }
    _isClosing = true;
    try {
      await ref
          .read(trailerPlayerSessionProvider(widget.intent).notifier)
          .closeSession()
          .timeout(_closeTeardownTimeout);
    } on Object {
      // Best-effort teardown; never block popping `/trailer`.
    } finally {
      if (mounted) {
        widget.onClose();
      }
    }
  }

  Future<void> _handleOpenSettings() async {
    if (_isClosing || widget.onOpenSettingsIntegrations == null) {
      return;
    }
    _isClosing = true;
    try {
      await ref
          .read(trailerPlayerSessionProvider(widget.intent).notifier)
          .closeSession()
          .timeout(_closeTeardownTimeout);
    } on Object {
      // Best-effort teardown; never block navigation to Settings.
    } finally {
      if (mounted) {
        widget.onOpenSettingsIntegrations!();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Live hot-toggle guard: close fullscreen trailer gracefully if the user
    // disables `capability.detail.trailers` while watching.
    ref.listen<bool>(trailerCapabilityEnabledProvider, (
      bool? previousEnabled,
      bool nextEnabled,
    ) {
      if (!nextEnabled && !_isClosing) {
        unawaited(_handleClose());
      }
    });

    final TrailerPlayerViewState sessionState = ref.watch(
      trailerPlayerSessionProvider(widget.intent),
    );
    final TrailerPlayerSessionNotifier notifier = ref.read(
      trailerPlayerSessionProvider(widget.intent).notifier,
    );
    final PlayerVideoSurfaceBuilder videoSurfaceBuilder = ref.watch(
      playerVideoSurfaceBuilderProvider,
    );
    final FeaturePlayerLocalizations l10n = FeaturePlayerLocalizations.of(
      context,
    );

    final Duration totalDuration = sessionState.engineState.duration;
    final Duration effectivePosition = sessionState.effectivePosition;
    final Duration remainingDuration = totalDuration > effectivePosition
        ? totalDuration - effectivePosition
        : Duration.zero;

    final PlayerHudContract hudContract = PlayerHudContract(
      title: widget.intent.mediaTitle,
      subtitleBadgeLabel: l10n.trailerPlayerBadgeLabel,
      isMinimalTrailerMode: true,
      isHudVisible: sessionState.isHudVisible,
      isPlaying: sessionState.engineState.isPlaying,
      isBuffering:
          sessionState.isInitializing || sessionState.engineState.isBuffering,
      isControlsLocked: false,
      isUnlockHintVisible: false,
      isPipSupported: false,
      progressFraction: sessionState.progressFraction,
      bufferedFraction: sessionState.bufferedFraction,
      elapsedLabel: PlayerTimeFormatter.formatDuration(effectivePosition),
      remainingLabel:
          '-${PlayerTimeFormatter.formatDuration(remainingDuration)}',
      backTooltip: l10n.playerTooltipBack,
      playTooltip: l10n.playerTooltipPlay,
      pauseTooltip: l10n.playerTooltipPause,
      rewindTooltip: l10n.playerTooltipRewind10,
      forwardTooltip: l10n.playerTooltipForward10,
      lockTooltip: l10n.playerTooltipLock,
      unlockTooltip: l10n.playerTooltipUnlock,
      pipTooltip: l10n.playerTooltipPip,
      qualityTooltip: l10n.playerTooltipQuality,
      audioTooltip: l10n.playerTooltipAudio,
      subtitlesTooltip: l10n.playerTooltipSubtitles,
      moreTooltip: l10n.playerTooltipMore,
      controlsLockedMessage: l10n.playerControlsLockedMessage,
      isMuted: sessionState.isMuted,
      muteTooltip: l10n.trailerTooltipMute,
      unmuteTooltip: l10n.trailerTooltipUnmute,
      onToggleMute: () => unawaited(notifier.toggleMute()),
      onBack: () => unawaited(_handleClose()),
      onTogglePlayPause: () => unawaited(notifier.togglePlayPause()),
      onRewind10: () => unawaited(
        notifier.seekRelativeSeconds(
          -TrailerPlayerSessionNotifier.seekStepSeconds,
        ),
      ),
      onForward10: () => unawaited(
        notifier.seekRelativeSeconds(
          TrailerPlayerSessionNotifier.seekStepSeconds,
        ),
      ),
      onToggleLock: () {},
      onTapLockedScreen: () {},
      onScrubStart: notifier.beginScrub,
      onScrubUpdate: notifier.updateScrubFraction,
      onScrubEnd: (double fraction) =>
          unawaited(notifier.endScrubFraction(fraction)),
      onSelectPopover: (_) {},
      onDismissPopover: () {},
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) {
          unawaited(_handleClose());
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (sessionState.errorKind == null)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: notifier.toggleHudVisibility,
                  child: videoSurfaceBuilder(
                    context,
                    notifier.engine,
                    PlayerVideoFitMode.contain,
                    SubtitleAppearancePreferences.defaults,
                  ),
                ),
              ),
            if (sessionState.errorKind == null &&
                !sessionState.isInitializing &&
                widget.intent.trailer.origin == MediaTrailerOrigin.youtube)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity:
                        sessionState.engineState.status ==
                                PlayerEngineStatus.paused ||
                            sessionState.engineState.status ==
                                PlayerEngineStatus.completed
                        ? 1.0
                        : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        MediaArtworkSurfaceWidget(
                          imageUrl: widget.intent.backdropUrl,
                          fallbackIcon: Icons.local_movies_outlined,
                        ),
                        const ColoredBox(color: Color(0x88000000)),
                      ],
                    ),
                  ),
                ),
              ),
            if (sessionState.errorKind != null) ...<Widget>[
              Positioned.fill(
                child: MediaArtworkSurfaceWidget(
                  imageUrl: widget.intent.backdropUrl,
                  fallbackIcon: Icons.local_movies_outlined,
                ),
              ),
              Positioned.fill(
                child: TrailerPlayerErrorRecoveryWidget(
                  errorKind: sessionState.errorKind!,
                  canOpenExternally: sessionState.canOpenExternally,
                  externalLaunchFailed: sessionState.externalLaunchFailed,
                  onRetry: () => unawaited(notifier.retry()),
                  onOpenExternally: sessionState.canOpenExternally
                      ? () => unawaited(notifier.openExternally())
                      : null,
                  onOpenSettings: widget.onOpenSettingsIntegrations != null
                      ? () => unawaited(_handleOpenSettings())
                      : null,
                  onClose: () => unawaited(_handleClose()),
                ),
              ),
            ] else if (sessionState.isInitializing) ...<Widget>[
              // Opaque cinema curtain painted above the loading WebView/video
              // surface so YouTube's startup thumbnail and red spinner stay
              // completely hidden until real frames start playing.
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black,
                  child: MediaArtworkSurfaceWidget(
                    imageUrl: widget.intent.backdropUrl,
                    fallbackIcon: Icons.local_movies_outlined,
                  ),
                ),
              ),
              Positioned.fill(
                child: PlayerLoadingOverlayWidget(
                  title: widget.intent.mediaTitle,
                  onClose: () => unawaited(_handleClose()),
                ),
              ),
            ] else
              Positioned.fill(
                child: LiquidGlassPlayerHudWidget(contract: hudContract),
              ),
          ],
        ),
      ),
    );
  }
}
