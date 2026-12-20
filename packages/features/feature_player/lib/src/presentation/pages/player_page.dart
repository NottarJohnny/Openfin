import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../domain/player_cast_artwork_url_builder.dart';
import '../../domain/player_jellyfin_session_state.dart';
import '../../domain/player_launch_backdrop_url_builder.dart';
import '../../domain/player_quality_preset.dart';
import '../../domain/player_video_surface_builder.dart';
import '../../l10n/generated/feature_player_localizations.dart';
import '../../l10n/player_title_formatter.dart';
import '../mappers/player_hud_contract_mapper.dart';
import '../providers/player_active_hud_variant_provider.dart';
import '../providers/player_jellyfin_session_provider.dart';
import '../providers/player_session_notifier.dart';
import '../providers/player_subtitle_preferences_provider.dart';
import '../providers/player_video_surface_builder_provider.dart';
import '../state/player_session_view_state.dart';
import '../widgets/player_error_recovery_widget.dart';
import '../widgets/player_gesture_overlay_widget.dart';
import '../widgets/player_launch_backdrop_transition_widget.dart';
import '../widgets/player_loading_overlay_widget.dart';

/// Top-level fullscreen video player page mounted outside the Floating Glass
/// Dock `ShellRoute`.
///
/// ### Lifecycle & Platform Immersion Invariants
/// - Automatically locks mobile orientation to landscape (`landscapeLeft` /
///   `landscapeRight`) and switches to [SystemUiMode.immersiveSticky] on entry,
///   then restores full orientation freedom and [SystemUiMode.edgeToEdge] on
///   exit (`dispose`).
/// - Observes Flutter [WidgetsBindingObserver] app lifecycle events so
///   backgrounding without Picture-in-Picture cleanly pauses playback and
///   releases screen wakelock.
/// - Hosts the active `ComponentSlotIds.videoPlayerHud` variant inside
///   [ComponentVariantHostWidget] so a HUD rendering crash never crashes the
///   app and still lets the user exit cleanly.
final class PlayerPage extends ConsumerStatefulWidget {
  /// Creates a [PlayerPage] playing [intent].
  const PlayerPage({
    required this.intent,
    required this.onClose,
    this.onOpenSettingsIntegrations,
    this.manageSystemOrientation = true,
    super.key,
  });

  /// Initial movie or TV episode playback intent.
  final MediaPlaybackIntent intent;

  /// Callback invoked to pop the player route cleanly.
  final VoidCallback onClose;

  /// Optional callback navigating directly to **Settings → Integrations** when
  /// Jellyfin is unconfigured or the session expired (`401`/`403`).
  final VoidCallback? onOpenSettingsIntegrations;

  /// Controls whether [SystemChrome] orientation & immersive mode calls are
  /// executed (can be set to `false` in headless widget tests if desired).
  final bool manageSystemOrientation;

  @override
  ConsumerState<PlayerPage> createState() => _PlayerPageState();
}

final class _PlayerPageState extends ConsumerState<PlayerPage>
    with WidgetsBindingObserver {
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.manageSystemOrientation) {
      unawaited(_enterImmersiveLandscape());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    unawaited(
      ref
          .read(playerSessionProvider(widget.intent).notifier)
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

  Future<void> _enterImmersiveLandscape() async {
    await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _restoreSystemChrome() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[]);
  }

  Future<void> _handleClose() async {
    if (_isClosing) {
      return;
    }
    _isClosing = true;
    await ref
        .read(playerSessionProvider(widget.intent).notifier)
        .closeSession();
    if (mounted) {
      widget.onClose();
    }
  }

  Future<void> _handleOpenSettings() async {
    if (_isClosing || widget.onOpenSettingsIntegrations == null) {
      return;
    }
    _isClosing = true;
    await ref
        .read(playerSessionProvider(widget.intent).notifier)
        .closeSession();
    if (mounted) {
      widget.onOpenSettingsIntegrations!();
    }
  }

  @override
  Widget build(BuildContext context) {
    final PlayerSessionViewState sessionState = ref.watch(
      playerSessionProvider(widget.intent),
    );
    final PlayerSessionNotifier notifier = ref.read(
      playerSessionProvider(widget.intent).notifier,
    );
    final PlayerVideoSurfaceBuilder videoSurfaceBuilder = ref.watch(
      playerVideoSurfaceBuilderProvider,
    );
    final SubtitleAppearancePreferences subtitlePreferences = ref.watch(
      playerSubtitlePreferencesProvider,
    );
    final ComponentVariantDescriptor activeHudVariant = ref.watch(
      playerActiveHudVariantProvider,
    );
    final PlayerJellyfinSessionState jellyfinSession = ref.watch(
      playerJellyfinSessionProvider,
    );
    final FeaturePlayerLocalizations l10n = FeaturePlayerLocalizations.of(
      context,
    );

    final PlayerHudContract hudContract = PlayerHudContractMapper.map(
      state: sessionState,
      l10n: l10n,
      onBack: () => unawaited(_handleClose()),
      onTogglePlayPause: () => unawaited(notifier.togglePlayPause()),
      onRewind10: () => unawaited(
        notifier.seekRelativeSeconds(-PlayerSessionNotifier.seekStepSeconds),
      ),
      onForward10: () => unawaited(
        notifier.seekRelativeSeconds(PlayerSessionNotifier.seekStepSeconds),
      ),
      onToggleLock: notifier.toggleControlsLock,
      onTapLockedScreen: notifier.handleTapWhileLocked,
      onEnterPip: sessionState.isPipSupported
          ? () => unawaited(notifier.enterPictureInPicture())
          : null,
      onScrubStart: notifier.beginScrub,
      onScrubUpdate: notifier.updateScrubFraction,
      onScrubEnd: (double fraction) =>
          unawaited(notifier.endScrubFraction(fraction)),
      onSelectPopover: notifier.selectPopover,
      onDismissPopover: notifier.dismissPopover,
      onSelectAudioTrack: (int index) =>
          unawaited(notifier.selectAudioTrack(index)),
      onSelectSubtitleTrack: (int? index) =>
          unawaited(notifier.selectSubtitleTrack(index)),
      onSelectVideoFitMode: (PlayerVideoFitMode mode) =>
          unawaited(notifier.setVideoFitMode(mode)),
      onSelectPlaybackSpeed: (double speed) =>
          unawaited(notifier.setPlaybackSpeed(speed)),
      onSkipSegment: () => unawaited(notifier.skipActiveSegment()),
      onPlayPreviousEpisodeNow: () =>
          unawaited(notifier.playPreviousEpisodeNow()),
      onPlayNextEpisodeNow: () => unawaited(notifier.playNextEpisodeNow()),
      onCancelUpNext: notifier.cancelUpNext,
      onSelectQualityPreset: (PlayerQualityPreset? preset) =>
          unawaited(notifier.selectQualityPreset(preset)),
      onSelectMediaSource: (String mediaSourceId) =>
          unawaited(notifier.selectMediaSource(mediaSourceId)),
      onDismissTransientNotice: notifier.dismissTransientNotice,
      onOpenCastPicker: () => unawaited(notifier.openCastPicker()),
      timelineProgressListenable: notifier.timelineProgressListenable,
    );

    final String formattedTitle = PlayerTitleFormatter.formatTitle(
      title: sessionState.activeIntent.title,
      isSeries: sessionState.activeIntent.isSeries,
      seasonNumber: sessionState.activeIntent.seasonNumber,
      episodeNumber: sessionState.activeIntent.episodeNumber,
    );
    final List<String> launchBackdropUrls =
        PlayerLaunchBackdropUrlBuilder.buildBackdropCandidateUrls(
          serverUrl: jellyfinSession.serverUrl,
          intent: sessionState.activeIntent,
          accessToken: jellyfinSession.accessToken,
        );
    final bool isIosPlatform = Theme.of(context).platform == TargetPlatform.iOS;
    final bool isVpnRelayPresentationActive =
        sessionState.isVpnCastRelayActive ||
        (sessionState.isVpnTransportActive &&
            sessionState.isCastVpnRelayEnabled);
    final String? vpnRelayBadgeLabel = isVpnRelayPresentationActive
        ? l10n.playerCastVpnRelayBadge
        : null;
    final String? iosVpnForegroundBannerMessage =
        isIosPlatform && isVpnRelayPresentationActive
        ? l10n.playerCastIosVpnForegroundBanner
        : null;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) {
          unawaited(_handleClose());
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            // Layer 0: Hardware-accelerated local video surface, or the ambient
            // Liquid Glass artwork canvas while casting to a remote receiver.
            if (sessionState.isCasting)
              PlayerCastAmbientCanvasWidget(
                artworkUrl: PlayerCastArtworkUrlBuilder.buildArtworkUrl(
                  serverUrl: jellyfinSession.serverUrl,
                  intent: sessionState.activeIntent,
                  accessToken: jellyfinSession.accessToken,
                ),
                castingStatusLabel: l10n.playerCastAmbientStatus(
                  sessionState.castSessionState.connectedDevice?.name ?? '',
                ),
                vpnRelayBadgeLabel: vpnRelayBadgeLabel,
                infoBannerMessage: iosVpnForegroundBannerMessage,
              )
            else
              videoSurfaceBuilder(
                context,
                notifier.engine,
                sessionState.videoFitMode,
                subtitlePreferences,
              ),

            // Layer 1: Touch gesture overlay (single tap, accumulating
            // double-tap seek, left brightness swipe, right volume swipe,
            // pinch-to-zoom) — disabled when locked or in PiP; disables pinch
            // and brightness during active Cast playback.
            if (!sessionState.isInPipMode && sessionState.errorKind == null)
              PlayerGestureOverlayWidget(
                isControlsLocked: sessionState.isControlsLocked,
                isRemoteCastMode: sessionState.isCasting,
                onSingleTap: notifier.toggleHudVisibility,
                onDoubleTapLeft: () => unawaited(
                  notifier.seekRelativeSeconds(
                    -PlayerSessionNotifier.seekStepSeconds,
                    isDoubleTapGesture: true,
                  ),
                ),
                onDoubleTapRight: () => unawaited(
                  notifier.seekRelativeSeconds(
                    PlayerSessionNotifier.seekStepSeconds,
                    isDoubleTapGesture: true,
                  ),
                ),
                onVerticalSwipeStart: (bool isBrightness) => unawaited(
                  notifier.beginVerticalSwipeGesture(
                    isBrightness: isBrightness,
                  ),
                ),
                onVerticalSwipeUpdate:
                    (bool isBrightness, double normalizedDelta) => unawaited(
                      notifier.updateVerticalSwipeGesture(
                        isBrightness: isBrightness,
                        normalizedDelta: normalizedDelta,
                        semanticsLabel: isBrightness
                            ? l10n.playerBrightnessSemantics
                            : l10n.playerVolumeSemantics,
                      ),
                    ),
                onVerticalSwipeEnd: notifier.endVerticalSwipeGesture,
                onPinchFitModeChanged: (PlayerVideoFitMode mode) => unawaited(
                  notifier.setVideoFitMode(mode, isPinchGesture: true),
                ),
              ),

            // Layer 2: Injectable Player HUD (`ComponentSlotIds.videoPlayerHud`)
            // isolated inside ComponentVariantHostWidget's error boundary.
            if (!sessionState.isInPipMode &&
                sessionState.errorKind == null &&
                !sessionState.isLaunchBackdropVisible)
              ComponentVariantHostWidget(
                slotId: ComponentSlotIds.videoPlayerHud,
                variantId: activeHudVariant.variantId,
                componentDisplayName: formattedTitle,
                isDefaultVariant: activeHudVariant.isDefault,
                fallbackTitle: l10n.playerErrorPlaybackFailedTitle,
                fallbackMessage: l10n.playerErrorPlaybackFailedMessage,
                retryLabel: l10n.playerActionRetry,
                builder: (BuildContext context) {
                  return LiquidGlassPlayerHudWidget(contract: hudContract);
                },
              ),

            // Layer 3: Fullscreen horizontal launch backdrop & loading overlay
            // (persists across PlaybackInfo negotiation and initial video
            // buffering until the first video frame renders, then fades out).
            PlayerLaunchBackdropTransitionWidget(
              isVisible: sessionState.isLaunchBackdropVisible,
              child: PlayerLoadingOverlayWidget(
                title: formattedTitle,
                backdropUrls: launchBackdropUrls,
                showBackdropLayer: true,
                onClose: () => unawaited(_handleClose()),
              ),
            ),

            // Layer 3b: Elevated Liquid Glass Cast device picker sheet.
            if (sessionState.isCastPickerOpen &&
                !sessionState.isInPipMode &&
                sessionState.errorKind == null)
              PlayerCastDevicePickerSheetWidget(
                title: l10n.playerCastPickerTitle,
                closeTooltip: l10n.playerCastPickerCloseTooltip,
                scanningLabel: l10n.playerCastPickerScanning,
                emptyTitle: l10n.playerCastPickerEmptyTitle,
                emptyMessage: l10n.playerCastPickerEmptyMessage,
                rescanButtonLabel: l10n.playerCastPickerRescanButton,
                connectedBadgeLabel: l10n.playerCastPickerConnectedBadge,
                connectingBadgeLabel: l10n.playerCastPickerConnectingBadge,
                volumeLabel: l10n.playerCastPickerVolumeLabel,
                disconnectButtonLabel: l10n.playerCastPickerDisconnectButton,
                devices: <PlayerCastDeviceItemData>[
                  for (final CastDeviceDescriptor device
                      in sessionState.discoveredCastDevices)
                    PlayerCastDeviceItemData(
                      id: device.id,
                      name: device.name,
                      protocol: device.protocol == CastProtocolType.airPlay
                          ? PlayerCastDeviceProtocol.airPlay
                          : PlayerCastDeviceProtocol.googleCast,
                      subtitle: device.modelName,
                      isConnected:
                          sessionState.isCasting &&
                          sessionState.castSessionState.connectedDevice?.id ==
                              device.id,
                      isConnecting:
                          sessionState.isCastConnecting &&
                          sessionState.castSessionState.connectedDevice?.id ==
                              device.id,
                    ),
                ],
                isScanning: sessionState.isCastScanning,
                volume: sessionState.castSessionState.volume,
                connectedDeviceName: sessionState.isCasting
                    ? sessionState.castSessionState.connectedDevice?.name
                    : null,
                showAirPlayAction: isIosPlatform,
                airPlayButtonLabel: l10n.playerCastPickerAirPlayButton,
                vpnRelayBadgeLabel: vpnRelayBadgeLabel,
                infoBannerMessage: iosVpnForegroundBannerMessage,
                onSelectDevice: (String deviceId) =>
                    unawaited(notifier.connectCastDevice(deviceId)),
                onRescan: () => unawaited(notifier.rescanCastDevices()),
                onVolumeChanged: (double volume) =>
                    unawaited(notifier.setCastVolume(volume)),
                onDisconnect: () => unawaited(notifier.disconnectCastSession()),
                onOpenAirPlayPicker: () =>
                    unawaited(notifier.openAirPlayRoutePicker()),
                onClose: () => unawaited(notifier.closeCastPicker()),
              ),

            // Layer 4: Fatal error recovery overlay (unconfigured, 401/403,
            // offline, or playback failure after HLS fallback).
            if (sessionState.errorKind != null)
              PlayerErrorRecoveryWidget(
                errorKind: sessionState.errorKind!,
                onClose: () => unawaited(_handleClose()),
                onRetry: () => unawaited(notifier.retryPlayback()),
                onOpenSettings: widget.onOpenSettingsIntegrations != null
                    ? () => unawaited(_handleOpenSettings())
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}
