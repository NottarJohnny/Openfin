import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../state/jellyfin_connection_view_state.dart';
import '../../state/network_transport_view_state.dart';
import '../../state/seerr_connection_view_state.dart';
import '../integrations/jellyfin_connection_notifier.dart';
import '../integrations/network_transport_notifier.dart';
import '../integrations/seerr_connection_notifier.dart';

/// Deterministic coordinator executing the automated Phone Companion Apply &
/// Connect sequence on behalf of `CompanionOnboardingNotifier`:
/// 1. WireGuard `.conf` import → `VPN` transport activation → `Noise_IKpsk2`
///    handshake verification (or activation of an existing profile for
///    VPN-only endpoints).
/// 2. Fail-closed VPN gate evaluation preventing public-network leaks if
///    `VPN` mode is active without a connected tunnel.
/// 3. Jellyfin credential sign-in, active-session endpoint update, or volatile
///    in-memory endpoint staging for passwordless Quick Connect handoff.
/// 4. Seerr credential sign-in, active-session endpoint update, or volatile
///    in-memory endpoint staging.
/// 5. Terminal `completed` snapshot publication for both TV UI and phone
///    browser live progress polling.
final class CompanionOnboardingApplyCoordinator {
  /// Creates a [CompanionOnboardingApplyCoordinator].
  const CompanionOnboardingApplyCoordinator({
    required Ref ref,
    required bool Function() isSessionStillActive,
    required Future<void> Function({
      required String sessionId,
      required CompanionApplyPhase phase,
      required List<CompanionApplyStepSnapshot> steps,
      required bool hasStagedJellyfinForQuickConnect,
    })
    publishProgress,
  }) : _ref = ref,
       _isSessionStillActive = isSessionStillActive,
       _publishProgress = publishProgress;

  final Ref _ref;
  final bool Function() _isSessionStillActive;
  final Future<void> Function({
    required String sessionId,
    required CompanionApplyPhase phase,
    required List<CompanionApplyStepSnapshot> steps,
    required bool hasStagedJellyfinForQuickConnect,
  })
  _publishProgress;

  /// Runs the end-to-end automated Apply & Connect pipeline for [payload] under
  /// [sessionId], aborting cleanly if the parent pairing session is superseded
  /// or cancelled mid-flight.
  Future<void> applyPayload({
    required String sessionId,
    required CompanionSubmittedPayload payload,
  }) async {
    final bool needsWireguardStep =
        payload.wireguard != null || payload.hasAnyVpnOnlyEndpoint;
    final List<CompanionApplyStepSnapshot> stepSnapshots =
        <CompanionApplyStepSnapshot>[
          if (needsWireguardStep)
            const CompanionApplyStepSnapshot(
              stepId: CompanionApplyStepId.wireguard,
              status: CompanionApplyStepStatus.pending,
              messageKey: 'companionOnboardingStepPending',
            ),
          if (payload.jellyfin != null)
            const CompanionApplyStepSnapshot(
              stepId: CompanionApplyStepId.jellyfin,
              status: CompanionApplyStepStatus.pending,
              messageKey: 'companionOnboardingStepPending',
            ),
          if (payload.seerr != null)
            const CompanionApplyStepSnapshot(
              stepId: CompanionApplyStepId.seerr,
              status: CompanionApplyStepStatus.pending,
              messageKey: 'companionOnboardingStepPending',
            ),
        ];

    await _publishProgress(
      sessionId: sessionId,
      phase: CompanionApplyPhase.applying,
      steps: stepSnapshots,
      hasStagedJellyfinForQuickConnect: false,
    );
    if (!_isSessionStillActive()) {
      return;
    }

    if (needsWireguardStep) {
      await _applyWireguardStep(
        sessionId: sessionId,
        wireguardSubmission: payload.wireguard,
        stepSnapshots: stepSnapshots,
      );
      if (!_isSessionStillActive()) {
        return;
      }
    }

    // Re-evaluate fail-closed VPN gate after Step 1 before touching Jellyfin
    // or Seerr over the network.
    final NetworkTransportViewState currentTransport = _ref.read(
      networkTransportProvider,
    );
    final bool isFailClosedVpnBlocked =
        currentTransport.effectiveMode == NetworkTransportMode.vpn &&
        !currentTransport.isTunnelConnected;

    bool hasStagedJellyfinForQuickConnect = false;
    final CompanionJellyfinSubmission? jellyfinSubmission = payload.jellyfin;
    if (jellyfinSubmission != null) {
      hasStagedJellyfinForQuickConnect = await _applyJellyfinStep(
        sessionId: sessionId,
        submission: jellyfinSubmission,
        isFailClosedVpnBlocked: isFailClosedVpnBlocked,
        stepSnapshots: stepSnapshots,
      );
      if (!_isSessionStillActive()) {
        return;
      }
    }

    final CompanionSeerrSubmission? seerrSubmission = payload.seerr;
    if (seerrSubmission != null) {
      await _applySeerrStep(
        sessionId: sessionId,
        submission: seerrSubmission,
        isFailClosedVpnBlocked: isFailClosedVpnBlocked,
        hasStagedJellyfinForQuickConnect: hasStagedJellyfinForQuickConnect,
        stepSnapshots: stepSnapshots,
      );
      if (!_isSessionStillActive()) {
        return;
      }
    }

    await _publishProgress(
      sessionId: sessionId,
      phase: CompanionApplyPhase.completed,
      steps: stepSnapshots,
      hasStagedJellyfinForQuickConnect: hasStagedJellyfinForQuickConnect,
    );
  }

  Future<void> _applyWireguardStep({
    required String sessionId,
    required CompanionWireguardSubmission? wireguardSubmission,
    required List<CompanionApplyStepSnapshot> stepSnapshots,
  }) async {
    _replaceStep(
      stepSnapshots,
      const CompanionApplyStepSnapshot(
        stepId: CompanionApplyStepId.wireguard,
        status: CompanionApplyStepStatus.inProgress,
        messageKey: 'companionOnboardingStepInProgress',
      ),
    );
    await _publishProgress(
      sessionId: sessionId,
      phase: CompanionApplyPhase.applying,
      steps: stepSnapshots,
      hasStagedJellyfinForQuickConnect: false,
    );
    if (!_isSessionStillActive()) {
      return;
    }

    final NetworkTransportNotifier transportNotifier = _ref.read(
      networkTransportProvider.notifier,
    );
    final ({bool didSucceed, OpenfinError? error}) vpnOutcome =
        wireguardSubmission != null
        ? await transportNotifier.importAndActivateVpnForCompanion(
            rawConfigText: wireguardSubmission.rawConfigText,
            suggestedProfileName: wireguardSubmission.profileName,
          )
        : await transportNotifier.ensureVpnConnectedForCompanion();
    if (!_isSessionStillActive()) {
      return;
    }

    _replaceStep(
      stepSnapshots,
      vpnOutcome.didSucceed
          ? const CompanionApplyStepSnapshot(
              stepId: CompanionApplyStepId.wireguard,
              status: CompanionApplyStepStatus.succeeded,
              messageKey: 'companionOnboardingStepConnected',
            )
          : CompanionApplyStepSnapshot(
              stepId: CompanionApplyStepId.wireguard,
              status: CompanionApplyStepStatus.failed,
              messageKey: 'companionOnboardingStepFailed',
              errorLocalizationKey: vpnOutcome.error?.localizationKey,
            ),
    );
    await _publishProgress(
      sessionId: sessionId,
      phase: CompanionApplyPhase.applying,
      steps: stepSnapshots,
      hasStagedJellyfinForQuickConnect: false,
    );
  }

  Future<bool> _applyJellyfinStep({
    required String sessionId,
    required CompanionJellyfinSubmission submission,
    required bool isFailClosedVpnBlocked,
    required List<CompanionApplyStepSnapshot> stepSnapshots,
  }) async {
    final JellyfinConnectionNotifier jellyfinNotifier = _ref.read(
      jellyfinConnectionProvider.notifier,
    );
    final String webUrl = submission.webServerUrl ?? '';
    final String? vpnUrl = submission.vpnServerUrl;
    final bool useSameUrl = _resolveEffectiveUseSameUrlForVpn(
      webServerUrl: webUrl,
      vpnServerUrl: vpnUrl,
      requestedUseSameUrlForVpn: submission.useSameUrlForVpn,
    );
    bool hasStagedJellyfinForQuickConnect = false;

    if (isFailClosedVpnBlocked) {
      jellyfinNotifier.stageOnboardingEndpoints(
        webServerUrl: webUrl,
        vpnServerUrl: vpnUrl,
        useSameUrlForVpn: useSameUrl,
      );
      _replaceStep(
        stepSnapshots,
        const CompanionApplyStepSnapshot(
          stepId: CompanionApplyStepId.jellyfin,
          status: CompanionApplyStepStatus.skipped,
          messageKey: 'companionOnboardingStepSkippedVpn',
        ),
      );
    } else if (submission.hasCredentials) {
      _replaceStep(
        stepSnapshots,
        const CompanionApplyStepSnapshot(
          stepId: CompanionApplyStepId.jellyfin,
          status: CompanionApplyStepStatus.inProgress,
          messageKey: 'companionOnboardingStepInProgress',
        ),
      );
      await _publishProgress(
        sessionId: sessionId,
        phase: CompanionApplyPhase.applying,
        steps: stepSnapshots,
        hasStagedJellyfinForQuickConnect: false,
      );
      if (!_isSessionStillActive()) {
        return false;
      }

      final bool didAuthenticate = await jellyfinNotifier.connect(
        rawServerUrl: webUrl,
        rawVpnServerUrl: vpnUrl,
        useSameUrlForVpn: useSameUrl,
        username: submission.username!,
        password: submission.password!,
      );
      if (!_isSessionStillActive()) {
        return false;
      }

      if (didAuthenticate) {
        _replaceStep(
          stepSnapshots,
          const CompanionApplyStepSnapshot(
            stepId: CompanionApplyStepId.jellyfin,
            status: CompanionApplyStepStatus.succeeded,
            messageKey: 'companionOnboardingStepConnected',
          ),
        );
      } else {
        // WHY: Preserve validated URLs in memory even when credentials fail so
        // the TV user never has to re-type server addresses with the D-Pad.
        jellyfinNotifier.stageOnboardingEndpoints(
          webServerUrl: webUrl,
          vpnServerUrl: vpnUrl,
          useSameUrlForVpn: useSameUrl,
        );
        final OpenfinError? latestError = _ref
            .read(jellyfinConnectionProvider)
            .lastError;
        _replaceStep(
          stepSnapshots,
          CompanionApplyStepSnapshot(
            stepId: CompanionApplyStepId.jellyfin,
            status: CompanionApplyStepStatus.failed,
            messageKey: 'companionOnboardingStepFailed',
            errorLocalizationKey: latestError?.localizationKey,
          ),
        );
      }
    } else {
      final JellyfinConnectionViewState currentJellyfin = _ref.read(
        jellyfinConnectionProvider,
      );
      final bool isAlreadyAuthenticated =
          currentJellyfin.credentials != null &&
          currentJellyfin.status != JellyfinConnectionStatus.unconfigured &&
          currentJellyfin.status != JellyfinConnectionStatus.sessionExpired;
      if (isAlreadyAuthenticated) {
        _replaceStep(
          stepSnapshots,
          const CompanionApplyStepSnapshot(
            stepId: CompanionApplyStepId.jellyfin,
            status: CompanionApplyStepStatus.inProgress,
            messageKey: 'companionOnboardingStepInProgress',
          ),
        );
        await _publishProgress(
          sessionId: sessionId,
          phase: CompanionApplyPhase.applying,
          steps: stepSnapshots,
          hasStagedJellyfinForQuickConnect: false,
        );
        if (!_isSessionStillActive()) {
          return false;
        }

        final bool didUpdate = await jellyfinNotifier.updateServerEndpoints(
          rawWebServerUrl: webUrl,
          rawVpnServerUrl: vpnUrl,
          useSameUrlForVpn: useSameUrl,
        );
        if (!_isSessionStillActive()) {
          return false;
        }

        _replaceStep(
          stepSnapshots,
          didUpdate
              ? const CompanionApplyStepSnapshot(
                  stepId: CompanionApplyStepId.jellyfin,
                  status: CompanionApplyStepStatus.succeeded,
                  messageKey: 'companionOnboardingStepConnected',
                )
              : CompanionApplyStepSnapshot(
                  stepId: CompanionApplyStepId.jellyfin,
                  status: CompanionApplyStepStatus.failed,
                  messageKey: 'companionOnboardingStepFailed',
                  errorLocalizationKey: _ref
                      .read(jellyfinConnectionProvider)
                      .lastError
                      ?.localizationKey,
                ),
        );
      } else {
        // WHY: URL-only submission without credentials must never persist a
        // synthetic blank token; stage endpoints strictly in memory and surface
        // the primary Quick Connect handoff button.
        jellyfinNotifier.stageOnboardingEndpoints(
          webServerUrl: webUrl,
          vpnServerUrl: vpnUrl,
          useSameUrlForVpn: useSameUrl,
        );
        hasStagedJellyfinForQuickConnect = true;
        _replaceStep(
          stepSnapshots,
          const CompanionApplyStepSnapshot(
            stepId: CompanionApplyStepId.jellyfin,
            status: CompanionApplyStepStatus.stagedAwaitingSignIn,
            messageKey: 'companionOnboardingStepStagedQuickConnect',
          ),
        );
      }
    }

    await _publishProgress(
      sessionId: sessionId,
      phase: CompanionApplyPhase.applying,
      steps: stepSnapshots,
      hasStagedJellyfinForQuickConnect: hasStagedJellyfinForQuickConnect,
    );
    return hasStagedJellyfinForQuickConnect;
  }

  Future<void> _applySeerrStep({
    required String sessionId,
    required CompanionSeerrSubmission submission,
    required bool isFailClosedVpnBlocked,
    required bool hasStagedJellyfinForQuickConnect,
    required List<CompanionApplyStepSnapshot> stepSnapshots,
  }) async {
    final SeerrConnectionNotifier seerrNotifier = _ref.read(
      seerrConnectionProvider.notifier,
    );
    final String webUrl = submission.webServerUrl ?? '';
    final String? vpnUrl = submission.vpnServerUrl;
    final bool useSameUrl = _resolveEffectiveUseSameUrlForVpn(
      webServerUrl: webUrl,
      vpnServerUrl: vpnUrl,
      requestedUseSameUrlForVpn: submission.useSameUrlForVpn,
    );

    if (isFailClosedVpnBlocked) {
      seerrNotifier.stageOnboardingEndpoints(
        webServerUrl: webUrl,
        vpnServerUrl: vpnUrl,
        useSameUrlForVpn: useSameUrl,
      );
      _replaceStep(
        stepSnapshots,
        const CompanionApplyStepSnapshot(
          stepId: CompanionApplyStepId.seerr,
          status: CompanionApplyStepStatus.skipped,
          messageKey: 'companionOnboardingStepSkippedVpn',
        ),
      );
      return;
    }

    if (submission.hasCredentials) {
      _replaceStep(
        stepSnapshots,
        const CompanionApplyStepSnapshot(
          stepId: CompanionApplyStepId.seerr,
          status: CompanionApplyStepStatus.inProgress,
          messageKey: 'companionOnboardingStepInProgress',
        ),
      );
      await _publishProgress(
        sessionId: sessionId,
        phase: CompanionApplyPhase.applying,
        steps: stepSnapshots,
        hasStagedJellyfinForQuickConnect: hasStagedJellyfinForQuickConnect,
      );
      if (!_isSessionStillActive()) {
        return;
      }

      final bool didAuthenticate = await seerrNotifier.connect(
        rawServerUrl: webUrl,
        rawVpnServerUrl: vpnUrl,
        useSameUrlForVpn: useSameUrl,
        authMode: submission.authMode!,
        accountIdentifier: submission.identifier!,
        password: submission.password!,
      );
      if (!_isSessionStillActive()) {
        return;
      }

      if (didAuthenticate) {
        _replaceStep(
          stepSnapshots,
          const CompanionApplyStepSnapshot(
            stepId: CompanionApplyStepId.seerr,
            status: CompanionApplyStepStatus.succeeded,
            messageKey: 'companionOnboardingStepConnected',
          ),
        );
      } else {
        seerrNotifier.stageOnboardingEndpoints(
          webServerUrl: webUrl,
          vpnServerUrl: vpnUrl,
          useSameUrlForVpn: useSameUrl,
        );
        final OpenfinError? latestError = _ref
            .read(seerrConnectionProvider)
            .lastError;
        _replaceStep(
          stepSnapshots,
          CompanionApplyStepSnapshot(
            stepId: CompanionApplyStepId.seerr,
            status: CompanionApplyStepStatus.failed,
            messageKey: 'companionOnboardingStepFailed',
            errorLocalizationKey: latestError?.localizationKey,
          ),
        );
      }
      return;
    }

    final SeerrConnectionViewState currentSeerr = _ref.read(
      seerrConnectionProvider,
    );
    final bool isAlreadyAuthenticated =
        currentSeerr.credentials != null &&
        currentSeerr.status != SeerrConnectionStatus.unconfigured &&
        currentSeerr.status != SeerrConnectionStatus.sessionExpired;
    if (isAlreadyAuthenticated) {
      _replaceStep(
        stepSnapshots,
        const CompanionApplyStepSnapshot(
          stepId: CompanionApplyStepId.seerr,
          status: CompanionApplyStepStatus.inProgress,
          messageKey: 'companionOnboardingStepInProgress',
        ),
      );
      await _publishProgress(
        sessionId: sessionId,
        phase: CompanionApplyPhase.applying,
        steps: stepSnapshots,
        hasStagedJellyfinForQuickConnect: hasStagedJellyfinForQuickConnect,
      );
      if (!_isSessionStillActive()) {
        return;
      }

      final bool didUpdate = await seerrNotifier.updateServerEndpoints(
        rawWebServerUrl: webUrl,
        rawVpnServerUrl: vpnUrl,
        useSameUrlForVpn: useSameUrl,
      );
      if (!_isSessionStillActive()) {
        return;
      }

      _replaceStep(
        stepSnapshots,
        didUpdate
            ? const CompanionApplyStepSnapshot(
                stepId: CompanionApplyStepId.seerr,
                status: CompanionApplyStepStatus.succeeded,
                messageKey: 'companionOnboardingStepConnected',
              )
            : CompanionApplyStepSnapshot(
                stepId: CompanionApplyStepId.seerr,
                status: CompanionApplyStepStatus.failed,
                messageKey: 'companionOnboardingStepFailed',
                errorLocalizationKey: _ref
                    .read(seerrConnectionProvider)
                    .lastError
                    ?.localizationKey,
              ),
      );
    } else {
      seerrNotifier.stageOnboardingEndpoints(
        webServerUrl: webUrl,
        vpnServerUrl: vpnUrl,
        useSameUrlForVpn: useSameUrl,
      );
      _replaceStep(
        stepSnapshots,
        const CompanionApplyStepSnapshot(
          stepId: CompanionApplyStepId.seerr,
          status: CompanionApplyStepStatus.stagedAwaitingSignIn,
          messageKey: 'companionOnboardingStepStagedSignIn',
        ),
      );
    }
  }

  /// Defensive normalization matching `CompanionSubmissionValidator`: a
  /// Web-only submission with a blank VPN URL reuses the Web URL over VPN so
  /// downstream dual-endpoint validation never rejects with
  /// `OPENFIN_MISSING_VPN_MODE_SERVER_URL`.
  static bool _resolveEffectiveUseSameUrlForVpn({
    required String webServerUrl,
    required String? vpnServerUrl,
    required bool requestedUseSameUrlForVpn,
  }) {
    final bool hasWebUrl = webServerUrl.trim().isNotEmpty;
    final bool hasVpnUrl =
        vpnServerUrl != null && vpnServerUrl.trim().isNotEmpty;
    return requestedUseSameUrlForVpn || (hasWebUrl && !hasVpnUrl);
  }

  static void _replaceStep(
    List<CompanionApplyStepSnapshot> steps,
    CompanionApplyStepSnapshot updatedStep,
  ) {
    final int targetIndex = steps.indexWhere(
      (CompanionApplyStepSnapshot step) => step.stepId == updatedStep.stepId,
    );
    if (targetIndex >= 0) {
      steps[targetIndex] = updatedStep;
    } else {
      steps.add(updatedStep);
    }
  }
}
