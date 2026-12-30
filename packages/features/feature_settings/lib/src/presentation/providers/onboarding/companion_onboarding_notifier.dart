import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../state/companion_onboarding_phase.dart';
import '../../state/companion_onboarding_view_state.dart';
import '../../state/feature_flags_view_state.dart';
import '../../state/network_transport_view_state.dart';
import '../feature_flags/feature_flags_notifier.dart';
import '../integrations/network_connectivity_observer_provider.dart';
import '../integrations/network_transport_notifier.dart';
import '../integrations/wireguard_tunnel_service_provider.dart';
import '../preferences/language_preference_notifier.dart';
import 'companion_onboarding_apply_coordinator.dart';
import 'companion_onboarding_server_service_provider.dart';

/// Riverpod provider exposing reactive [CompanionOnboardingViewState] and the
/// ephemeral Phone Companion LAN QR onboarding lifecycle via
/// [CompanionOnboardingNotifier].
final NotifierProvider<
  CompanionOnboardingNotifier,
  CompanionOnboardingViewState
>
companionOnboardingProvider =
    NotifierProvider<CompanionOnboardingNotifier, CompanionOnboardingViewState>(
      CompanionOnboardingNotifier.new,
    );

/// Riverpod notifier orchestrating the Phone Companion LAN onboarding flow:
/// 1. Starts/stops the ephemeral RFC 1918 LAN HTTP listener on explicit user
///    opt-in, honoring live feature-flag gates and TV locale.
/// 2. Enforces immediate listener teardown on `capability.onboarding.phone_companion`
///    `ON → OFF`, app backgrounding (`paused`/`detached`), mid-pairing LAN
///    network changes, expiry, or user cancellation.
/// 3. Delegates the deterministic WireGuard → Fail-Closed VPN Gate → Jellyfin →
///    Seerr Apply & Connect pipeline to [CompanionOnboardingApplyCoordinator],
///    mirroring secret-free live step snapshots simultaneously to the TV UI and
///    `GET /pair/<TOKEN>/status`.
final class CompanionOnboardingNotifier
    extends Notifier<CompanionOnboardingViewState> {
  /// Creates a [CompanionOnboardingNotifier] with optional test-overridable
  /// TTL and countdown tick intervals.
  CompanionOnboardingNotifier({
    this.sessionTtl = StartCompanionOnboardingRequest.defaultSessionTtl,
    this.countdownTickInterval = defaultCountdownTickInterval,
  });

  /// UI countdown tick cadence (`1 s`).
  static const Duration defaultCountdownTickInterval = Duration(seconds: 1);

  /// Hard session TTL passed to `StartCompanionOnboardingRequest`.
  final Duration sessionTtl;

  /// Interval between UI countdown decrements.
  final Duration countdownTickInterval;

  StreamSubscription<CompanionOnboardingServerEvent>? _serverEventsSubscription;
  StreamSubscription<NetworkConnectivityEvent>? _connectivitySubscription;
  Timer? _countdownTimer;
  int _sessionEpoch = 0;

  @override
  CompanionOnboardingViewState build() {
    final CompanionOnboardingServerService serverService = ref.watch(
      companionOnboardingServerServiceProvider,
    );
    final NetworkConnectivityObserver connectivityObserver = ref.watch(
      networkConnectivityObserverProvider,
    );

    _serverEventsSubscription?.cancel();
    _serverEventsSubscription = serverService.events.listen(_handleServerEvent);
    _connectivitySubscription?.cancel();
    _connectivitySubscription = connectivityObserver.connectivityChanges.listen(
      _handleConnectivityEvent,
    );
    ref.listen<bool>(
      featureFlagsProvider.select(_resolvePhoneCompanionFlagEnabled),
      _handlePhoneCompanionFlagChanged,
    );

    ref.onDispose(() {
      _sessionEpoch++;
      _cancelCountdownTimer();
      _serverEventsSubscription?.cancel();
      _serverEventsSubscription = null;
      _connectivitySubscription?.cancel();
      _connectivitySubscription = null;
    });

    return CompanionOnboardingViewState();
  }

  /// Starts a fresh ephemeral Phone Companion LAN QR pairing session.
  Future<void> startSession() async {
    final bool isFlagEnabled = _resolvePhoneCompanionFlagEnabled(
      ref.read(featureFlagsProvider),
    );
    if (!isFlagEnabled) {
      await cancelSession(reason: 'feature_flag_disabled');
      return;
    }

    final int activeEpoch = ++_sessionEpoch;
    _cancelCountdownTimer();
    state = CompanionOnboardingViewState(
      phase: CompanionOnboardingPhase.starting,
    );

    final FeatureFlagsViewState flagsState = ref.read(featureFlagsProvider);
    final NetworkTransportViewState transportState = ref.read(
      networkTransportProvider,
    );
    final OpenfinLanguagePreference languagePreference = ref
        .read(languagePreferenceProvider)
        .preference;
    final String initialLocaleCode =
        languagePreference == OpenfinLanguagePreference.french ? 'fr' : 'en';

    final CompanionOnboardingCapabilities capabilities =
        CompanionOnboardingCapabilities(
          isWireguardEnabled: _isFlagActiveOrFallback(
            flagsState,
            FeatureFlagIds.capabilityVpnWireguardEnabled,
            fallback: transportState.isWireguardCapabilityEnabled,
          ),
          isJellyfinEnabled: _isFlagActiveOrFallback(
            flagsState,
            FeatureFlagIds.settingsIntegrationJellyfin,
            fallback: true,
          ),
          isSeerrEnabled: _isFlagActiveOrFallback(
            flagsState,
            FeatureFlagIds.settingsIntegrationSeerr,
            fallback: true,
          ),
          initialLocaleCode: initialLocaleCode,
        );

    final WireguardTunnelService wireguardTunnelService = ref.read(
      wireguardTunnelServiceProvider,
    );
    final CompanionOnboardingServerService serverService = ref.read(
      companionOnboardingServerServiceProvider,
    );

    final ObjectResult<CompanionOnboardingSession> startResult =
        await serverService.startSession(
          StartCompanionOnboardingRequest(
            capabilities: capabilities,
            sessionTtl: sessionTtl,
            existingWireguardAllowedIpBlocks: transportState.allowedIpBlocks,
            wireguardConfigValidator: wireguardTunnelService.parseConfig,
          ),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    final CompanionOnboardingSession? startedSession = startResult.data;
    if (startResult.isFailure || startedSession == null) {
      state = CompanionOnboardingViewState(
        phase: CompanionOnboardingPhase.error,
        lastError:
            startResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.companionOnboardingServerStartFailed,
              localizationKey: OpenfinErrorLocalizationKeys
                  .companionOnboardingServerStartFailed,
              technicalMessage:
                  'Failed to start the Phone Companion LAN onboarding server.',
            ),
      );
      return;
    }

    final int remainingSeconds = startedSession.expiresAtUtc
        .difference(DateTime.now().toUtc())
        .inSeconds
        .clamp(1, sessionTtl.inSeconds);

    state = CompanionOnboardingViewState(
      phase: CompanionOnboardingPhase.waitingForPhone,
      session: startedSession,
      remainingSeconds: remainingSeconds,
    );
    _startCountdownTimer(activeEpoch);
  }

  /// Stops any active Phone Companion LAN server immediately, revokes the
  /// 256-bit token, cancels timers, and resets state to `idle`.
  Future<void> cancelSession({String reason = 'user_cancelled'}) async {
    _sessionEpoch++;
    _cancelCountdownTimer();
    final CompanionOnboardingServerService serverService = ref.read(
      companionOnboardingServerServiceProvider,
    );
    await serverService.stopSession(
      StopCompanionOnboardingRequest(reason: reason),
    );
    if (ref.mounted) {
      state = CompanionOnboardingViewState();
    }
  }

  /// Tears down any active pairing listener immediately when the host app
  /// moves to the background (`AppLifecycleState.paused`/`detached`).
  Future<void> handleAppBackgrounded() async {
    if (state.phase == CompanionOnboardingPhase.idle &&
        ref.read(companionOnboardingServerServiceProvider).activeSession ==
            null) {
      return;
    }
    await cancelSession(reason: 'app_backgrounded');
  }

  void _startCountdownTimer(int activeEpoch) {
    _cancelCountdownTimer();
    _countdownTimer = Timer.periodic(countdownTickInterval, (_) {
      if (!ref.mounted || activeEpoch != _sessionEpoch) {
        _cancelCountdownTimer();
        return;
      }
      if (state.phase != CompanionOnboardingPhase.waitingForPhone) {
        _cancelCountdownTimer();
        return;
      }
      final int nextRemaining = state.remainingSeconds - 1;
      if (nextRemaining <= 0) {
        _cancelCountdownTimer();
        state = state.copyWith(
          phase: CompanionOnboardingPhase.expired,
          remainingSeconds: 0,
          clearSession: true,
          lastError: const OpenfinError(
            code: OpenfinErrorCodes.companionOnboardingSessionExpired,
            localizationKey:
                OpenfinErrorLocalizationKeys.companionOnboardingSessionExpired,
            technicalMessage: 'Phone Companion pairing session expired.',
          ),
        );
        return;
      }
      state = state.copyWith(remainingSeconds: nextRemaining);
    });
  }

  void _handleServerEvent(CompanionOnboardingServerEvent event) {
    if (!ref.mounted) {
      return;
    }
    final String? activeSessionId = state.session?.sessionId;
    if (activeSessionId != null && event.sessionId != activeSessionId) {
      return;
    }

    switch (event) {
      case CompanionPayloadSubmittedEvent():
        _cancelCountdownTimer();
        final int activeEpoch = _sessionEpoch;
        final CompanionOnboardingApplyCoordinator coordinator =
            CompanionOnboardingApplyCoordinator(
              ref: ref,
              isSessionStillActive: () =>
                  ref.mounted && activeEpoch == _sessionEpoch,
              publishProgress:
                  ({
                    required String sessionId,
                    required CompanionApplyPhase phase,
                    required List<CompanionApplyStepSnapshot> steps,
                    required bool hasStagedJellyfinForQuickConnect,
                  }) => _publishProgress(
                    activeEpoch: activeEpoch,
                    sessionId: sessionId,
                    phase: phase,
                    steps: steps,
                    hasStagedJellyfinForQuickConnect:
                        hasStagedJellyfinForQuickConnect,
                  ),
            );
        unawaited(
          coordinator.applyPayload(
            sessionId: event.sessionId,
            payload: event.payload,
          ),
        );
      case CompanionSessionExpiredEvent():
      case CompanionAttemptLimitExceededEvent():
        _cancelCountdownTimer();
        state = state.copyWith(
          phase: CompanionOnboardingPhase.expired,
          remainingSeconds: 0,
          clearSession: true,
          lastError: const OpenfinError(
            code: OpenfinErrorCodes.companionOnboardingSessionExpired,
            localizationKey:
                OpenfinErrorLocalizationKeys.companionOnboardingSessionExpired,
            technicalMessage:
                'Phone Companion pairing session expired or reached its '
                'invalid attempt limit.',
          ),
        );
      case CompanionServerStoppedEvent():
        // Preserve terminal completed/expired/networkChanged UI summaries so
        // the TV user can read the final results and tap Quick Connect / Done.
        if (state.phase == CompanionOnboardingPhase.waitingForPhone) {
          _cancelCountdownTimer();
        }
    }
  }

  void _handleConnectivityEvent(NetworkConnectivityEvent event) {
    if (!ref.mounted) {
      return;
    }
    final bool isActivelyWaiting =
        state.phase == CompanionOnboardingPhase.starting ||
        state.phase == CompanionOnboardingPhase.waitingForPhone;
    if (!isActivelyWaiting) {
      return;
    }

    // WHY: A LAN IP change or Wi-Fi disconnect invalidates the QR code's
    // `http://<LAN_IP>:<PORT>/pair/<TOKEN>` URL immediately. Tear down the
    // stale socket right away and prompt the user to regenerate a fresh QR.
    _sessionEpoch++;
    _cancelCountdownTimer();
    final CompanionOnboardingServerService serverService = ref.read(
      companionOnboardingServerServiceProvider,
    );
    unawaited(
      serverService.stopSession(
        const StopCompanionOnboardingRequest(reason: 'network_changed'),
      ),
    );
    state = CompanionOnboardingViewState(
      phase: CompanionOnboardingPhase.networkChanged,
      lastError: const OpenfinError(
        code: OpenfinErrorCodes.companionOnboardingNetworkChanged,
        localizationKey:
            OpenfinErrorLocalizationKeys.companionOnboardingNetworkChanged,
        technicalMessage:
            'Local network changed while Phone Companion pairing was active.',
      ),
    );
  }

  void _handlePhoneCompanionFlagChanged(
    bool? previousEnabled,
    bool nextEnabled,
  ) {
    if (!nextEnabled &&
        (state.phase != CompanionOnboardingPhase.idle ||
            ref.read(companionOnboardingServerServiceProvider).activeSession !=
                null)) {
      unawaited(cancelSession(reason: 'feature_flag_disabled'));
    }
  }

  Future<void> _publishProgress({
    required int activeEpoch,
    required String sessionId,
    required CompanionApplyPhase phase,
    required List<CompanionApplyStepSnapshot> steps,
    required bool hasStagedJellyfinForQuickConnect,
  }) async {
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    final CompanionApplyProgressSnapshot snapshot =
        CompanionApplyProgressSnapshot(
          phase: phase,
          steps: steps,
          hasStagedJellyfinForQuickConnect: hasStagedJellyfinForQuickConnect,
        );
    final CompanionOnboardingPhase viewPhase =
        phase == CompanionApplyPhase.completed
        ? CompanionOnboardingPhase.completed
        : CompanionOnboardingPhase.applying;

    state = state.copyWith(
      phase: viewPhase,
      steps: steps,
      hasStagedJellyfinForQuickConnect: hasStagedJellyfinForQuickConnect,
      clearSession: phase == CompanionApplyPhase.completed,
      clearError: true,
    );

    final CompanionOnboardingServerService serverService = ref.read(
      companionOnboardingServerServiceProvider,
    );
    await serverService.updateApplyProgress(
      UpdateCompanionApplyProgressRequest(
        sessionId: sessionId,
        progressSnapshot: snapshot,
      ),
    );
  }

  void _cancelCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  static bool _resolvePhoneCompanionFlagEnabled(
    FeatureFlagsViewState flagsState,
  ) {
    final bool hasFlagInCatalog = flagsState.flags.any(
      (FeatureFlagState flag) =>
          flag.definition.id ==
          FeatureFlagIds.capabilityOnboardingPhoneCompanion,
    );
    if (!hasFlagInCatalog) {
      return true;
    }
    return flagsState.isEffectiveEnabled(
      FeatureFlagIds.capabilityOnboardingPhoneCompanion,
    );
  }

  static bool _isFlagActiveOrFallback(
    FeatureFlagsViewState flagsState,
    String flagId, {
    required bool fallback,
  }) {
    final bool hasFlagInCatalog = flagsState.flags.any(
      (FeatureFlagState flag) => flag.definition.id == flagId,
    );
    if (!hasFlagInCatalog) {
      return fallback;
    }
    return flagsState.isEffectiveEnabled(flagId);
  }
}
