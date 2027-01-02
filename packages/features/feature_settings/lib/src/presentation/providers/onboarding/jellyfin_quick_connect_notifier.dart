import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../../domain/models/jellyfin_quick_connect_code_formatter.dart';
import '../../state/feature_flags_view_state.dart';
import '../../state/jellyfin_quick_connect_phase.dart';
import '../../state/jellyfin_quick_connect_view_state.dart';
import '../feature_flags/feature_flags_notifier.dart';
import '../integrations/jellyfin_connection_notifier.dart';
import '../integrations/jellyfin_connection_service_provider.dart';

/// Riverpod provider exposing reactive [JellyfinQuickConnectViewState] and
/// passwordless 6-digit Jellyfin Quick Connect pairing orchestration via
/// [JellyfinQuickConnectNotifier].
final NotifierProvider<
  JellyfinQuickConnectNotifier,
  JellyfinQuickConnectViewState
>
jellyfinQuickConnectProvider =
    NotifierProvider<
      JellyfinQuickConnectNotifier,
      JellyfinQuickConnectViewState
    >(JellyfinQuickConnectNotifier.new);

/// Riverpod notifier orchestrating the Jellyfin Quick Connect lifecycle:
/// 1. Validates dual Web/VPN endpoints and enforces the fail-closed VPN gate.
/// 2. Initiates Quick Connect (`System/Info/Public` → `QuickConnect/Enabled` →
///    `QuickConnect/Initiate`) using the stable installation `DeviceId`.
/// 3. Keeps the ephemeral Quick Connect `Secret` strictly in private volatile
///    memory (never exposed in UI state or persisted to storage).
/// 4. Polls `QuickConnect/Connect` every 3 seconds (tolerating up to 3
///    consecutive transient offline/timeout errors) under a 5-minute TTL.
/// 5. Exchanges the approved `Secret` via `Users/AuthenticateWithQuickConnect`,
///    persists passwordless credentials with canonical logical URLs into the
///    encrypted vault, and wipes `_activeSecret` immediately.
/// 6. Cancels timers and wipes `_activeSecret` on live feature-flag `OFF`,
///    user cancellation, expiry, app backgrounding, or provider disposal.
final class JellyfinQuickConnectNotifier
    extends Notifier<JellyfinQuickConnectViewState> {
  /// Creates a [JellyfinQuickConnectNotifier] with optional test-overridable
  /// polling and TTL intervals.
  JellyfinQuickConnectNotifier({
    this.pollInterval = defaultPollInterval,
    this.sessionTtl = defaultSessionTtl,
    this.countdownTickInterval = defaultCountdownTickInterval,
    this.maxConsecutiveTransientPollErrors =
        defaultMaxConsecutiveTransientPollErrors,
  });

  /// Standard Jellyfin Quick Connect polling interval (`3 s`).
  static const Duration defaultPollInterval = Duration(seconds: 3);

  /// Hard local pairing TTL (`5 min`) matching Jellyfin Quick Connect lifetime.
  static const Duration defaultSessionTtl = Duration(minutes: 5);

  /// UI countdown tick cadence (`1 s`).
  static const Duration defaultCountdownTickInterval = Duration(seconds: 1);

  /// Consecutive transient `ResultStatus.offline` poll failures tolerated
  /// before failing the session cleanly.
  static const int defaultMaxConsecutiveTransientPollErrors = 3;

  /// Interval between `GET QuickConnect/Connect` polls.
  final Duration pollInterval;

  /// Total duration before local countdown expiration stops polling.
  final Duration sessionTtl;

  /// Interval between UI countdown decrements.
  final Duration countdownTickInterval;

  /// Maximum consecutive transient network poll failures tolerated.
  final int maxConsecutiveTransientPollErrors;

  /// Generation epoch incremented on every start, cancel, expiry, or flag
  /// disable so stale in-flight HTTP responses are discarded immediately.
  int _sessionEpoch = 0;
  Timer? _pollTimer;
  Timer? _countdownTimer;
  bool _isPollInFlight = false;
  int _consecutiveTransientErrors = 0;

  // Strictly volatile in-memory Quick Connect context — wiped on exit/expiry/
  // completion/backgrounding/flag-disable and never surfaced in view state.
  String? _activeSecret;
  String? _activeWireBaseUrl;
  String? _activeDeviceId;
  String? _activeNormalizedWebUrl;
  String? _activeNormalizedVpnUrl;
  bool _activeUseSameUrlForVpn = true;

  // Non-sensitive endpoint inputs preserved only so "Generate New Code" or
  // "Retry" can re-initiate against the same target URLs cleanly.
  String _lastRawWebServerUrl = '';
  String? _lastRawVpnServerUrl;
  bool _lastUseSameUrlForVpn = true;

  /// Exposes whether an ephemeral Quick Connect `Secret` is currently held in
  /// memory, strictly for deterministic security unit tests.
  @visibleForTesting
  bool get hasActiveSecretInMemory => _activeSecret != null;

  @override
  JellyfinQuickConnectViewState build() {
    ref.listen<bool>(
      featureFlagsProvider.select(_resolveQuickConnectFlagEnabled),
      _handleQuickConnectFlagChanged,
    );
    ref.onDispose(() {
      _sessionEpoch++;
      _cancelTimers();
      _wipeSensitiveMemory();
    });
    return const JellyfinQuickConnectViewState();
  }

  /// Starts a new Jellyfin Quick Connect pairing session targeting
  /// [rawWebServerUrl] and optional [rawVpnServerUrl].
  Future<void> startQuickConnect({
    required String rawWebServerUrl,
    String? rawVpnServerUrl,
    bool useSameUrlForVpn = true,
  }) async {
    final bool isFlagEnabled = _resolveQuickConnectFlagEnabled(
      ref.read(featureFlagsProvider),
    );
    if (!isFlagEnabled) {
      cancelSession(reason: 'feature_flag_disabled');
      return;
    }

    final int activeEpoch = ++_sessionEpoch;
    _cancelTimers();
    _wipeSensitiveMemory();
    _consecutiveTransientErrors = 0;
    _lastRawWebServerUrl = rawWebServerUrl;
    _lastRawVpnServerUrl = rawVpnServerUrl;
    _lastUseSameUrlForVpn = useSameUrlForVpn;

    state = const JellyfinQuickConnectViewState(
      phase: JellyfinQuickConnectPhase.initiating,
    );

    final ({
      String? wireBaseUrl,
      String normalizedWebUrl,
      String? normalizedVpnUrl,
      bool effectiveUseSameUrlForVpn,
      String? deviceId,
      NetworkTransportMode activeTransportMode,
      bool isVpnDisconnected,
      OpenfinError? error,
    })
    preparedContext = await ref
        .read(jellyfinConnectionProvider.notifier)
        .prepareQuickConnectContext(
          rawWebServerUrl: rawWebServerUrl,
          rawVpnServerUrl: rawVpnServerUrl,
          useSameUrlForVpn: useSameUrlForVpn,
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    if (preparedContext.isVpnDisconnected) {
      state = JellyfinQuickConnectViewState(
        phase: JellyfinQuickConnectPhase.error,
        activeTransportMode: preparedContext.activeTransportMode,
        isVpnNotConnected: true,
        lastError: preparedContext.error,
      );
      return;
    }

    final String? wireBaseUrl = preparedContext.wireBaseUrl;
    final String? deviceId = preparedContext.deviceId;
    if (preparedContext.error != null ||
        wireBaseUrl == null ||
        deviceId == null) {
      state = JellyfinQuickConnectViewState(
        phase: JellyfinQuickConnectPhase.error,
        activeTransportMode: preparedContext.activeTransportMode,
        lastError:
            preparedContext.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.jellyfinQuickConnectFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.jellyfinQuickConnectFailed,
              technicalMessage:
                  'Unable to prepare Quick Connect transport context.',
            ),
      );
      return;
    }

    final JellyfinConnectionService connectionService = ref.read(
      jellyfinConnectionServiceProvider,
    );
    final ObjectResult<JellyfinQuickConnectInitiation> initiateResult =
        await connectionService.initiateQuickConnect(
          InitiateJellyfinQuickConnectRequest(
            rawServerUrl: wireBaseUrl,
            deviceId: deviceId,
          ),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    final JellyfinQuickConnectInitiation? initiation = initiateResult.data;
    if (initiateResult.isFailure || initiation == null) {
      final OpenfinError effectiveError =
          initiateResult.error ??
          const OpenfinError(
            code: OpenfinErrorCodes.jellyfinQuickConnectFailed,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinQuickConnectFailed,
            technicalMessage: 'Jellyfin Quick Connect initiation failed.',
          );
      final JellyfinQuickConnectPhase failurePhase =
          effectiveError.code == OpenfinErrorCodes.jellyfinQuickConnectDisabled
          ? JellyfinQuickConnectPhase.disabledOnServer
          : JellyfinQuickConnectPhase.error;
      state = JellyfinQuickConnectViewState(
        phase: failurePhase,
        activeTransportMode: preparedContext.activeTransportMode,
        lastError: effectiveError,
      );
      return;
    }

    _activeSecret = initiation.secret;
    _activeWireBaseUrl = wireBaseUrl;
    _activeDeviceId = deviceId;
    _activeNormalizedWebUrl = preparedContext.normalizedWebUrl;
    _activeNormalizedVpnUrl = preparedContext.normalizedVpnUrl;
    _activeUseSameUrlForVpn = preparedContext.effectiveUseSameUrlForVpn;

    final String formattedCode =
        JellyfinQuickConnectCodeFormatter.formatForDisplay(initiation.code);

    if (initiation.isAuthenticated) {
      state = JellyfinQuickConnectViewState(
        phase: JellyfinQuickConnectPhase.authenticating,
        formattedCode: formattedCode,
        serverName: initiation.serverInfo.serverName,
        activeTransportMode: preparedContext.activeTransportMode,
        remainingSeconds: sessionTtl.inSeconds,
      );
      await _exchangeApprovedSecret(activeEpoch);
      return;
    }

    state = JellyfinQuickConnectViewState(
      phase: JellyfinQuickConnectPhase.waitingForApproval,
      formattedCode: formattedCode,
      serverName: initiation.serverInfo.serverName,
      activeTransportMode: preparedContext.activeTransportMode,
      remainingSeconds: sessionTtl.inSeconds,
    );

    _startCountdownAndPolling(activeEpoch);
  }

  /// Generates a fresh Quick Connect code or retries initiation against the
  /// last requested server URLs.
  Future<void> retryOrRegenerate() async {
    await startQuickConnect(
      rawWebServerUrl: _lastRawWebServerUrl,
      rawVpnServerUrl: _lastRawVpnServerUrl,
      useSameUrlForVpn: _lastUseSameUrlForVpn,
    );
  }

  /// Immediately stops polling, wipes the in-memory Quick Connect `Secret`,
  /// and resets presentation state to [JellyfinQuickConnectPhase.idle].
  void cancelSession({String reason = 'user_cancelled'}) {
    _sessionEpoch++;
    _cancelTimers();
    _wipeSensitiveMemory();
    _consecutiveTransientErrors = 0;
    if (ref.mounted && state.phase != JellyfinQuickConnectPhase.idle) {
      state = const JellyfinQuickConnectViewState();
    }
  }

  /// Invoked when the application enters the background (`paused`/`detached`)
  /// so no Quick Connect secret lingers in memory or polls in the background.
  void handleAppBackgrounded() {
    if (state.phase == JellyfinQuickConnectPhase.idle) {
      return;
    }
    cancelSession(reason: 'app_backgrounded');
  }

  void _startCountdownAndPolling(int activeEpoch) {
    _cancelTimers();
    _countdownTimer = Timer.periodic(countdownTickInterval, (_) {
      if (!ref.mounted || activeEpoch != _sessionEpoch) {
        _cancelTimers();
        return;
      }
      final int nextRemaining = state.remainingSeconds - 1;
      if (nextRemaining <= 0) {
        _transitionToExpired(activeEpoch);
        return;
      }
      state = state.copyWith(remainingSeconds: nextRemaining);
    });

    _pollTimer = Timer.periodic(pollInterval, (_) {
      unawaited(_pollOnce(activeEpoch));
    });
  }

  Future<void> _pollOnce(int activeEpoch) async {
    if (_isPollInFlight ||
        !ref.mounted ||
        activeEpoch != _sessionEpoch ||
        state.phase != JellyfinQuickConnectPhase.waitingForApproval) {
      return;
    }
    final String? activeSecret = _activeSecret;
    final String? wireBaseUrl = _activeWireBaseUrl;
    final String? deviceId = _activeDeviceId;
    if (activeSecret == null || wireBaseUrl == null || deviceId == null) {
      return;
    }

    _isPollInFlight = true;
    final ObjectResult<JellyfinQuickConnectPollState> pollResult;
    try {
      final JellyfinConnectionService connectionService = ref.read(
        jellyfinConnectionServiceProvider,
      );
      pollResult = await connectionService.pollQuickConnect(
        PollJellyfinQuickConnectRequest(
          rawServerUrl: wireBaseUrl,
          secret: activeSecret,
          deviceId: deviceId,
        ),
      );
    } finally {
      _isPollInFlight = false;
    }

    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    final JellyfinQuickConnectPollState? pollState = pollResult.data;
    if (pollResult.isSuccess && pollState != null) {
      _consecutiveTransientErrors = 0;
      if (pollState.isAuthenticated) {
        _cancelTimers();
        state = state.copyWith(
          phase: JellyfinQuickConnectPhase.authenticating,
          isTransientPollRetrying: false,
          clearError: true,
        );
        await _exchangeApprovedSecret(activeEpoch);
        return;
      }
      if (state.isTransientPollRetrying) {
        state = state.copyWith(isTransientPollRetrying: false);
      }
      return;
    }

    final OpenfinError? pollError = pollResult.error;
    if (pollResult.status == ResultStatus.notFound ||
        pollError?.code == OpenfinErrorCodes.jellyfinQuickConnectExpired) {
      _transitionToExpired(activeEpoch);
      return;
    }

    if (pollError?.code == OpenfinErrorCodes.jellyfinQuickConnectDisabled) {
      _cancelTimers();
      _wipeSensitiveMemory();
      state = state.copyWith(
        phase: JellyfinQuickConnectPhase.disabledOnServer,
        isTransientPollRetrying: false,
        lastError: pollError,
      );
      return;
    }

    // WHY: Transient Wi-Fi or VPN hiccups during 3-second polling should not
    // immediately invalidate a valid 6-digit code the user is typing on their
    // phone; tolerate up to `maxConsecutiveTransientPollErrors` consecutive
    // offline responses before failing cleanly.
    if (pollResult.status == ResultStatus.offline) {
      _consecutiveTransientErrors++;
      if (_consecutiveTransientErrors <= maxConsecutiveTransientPollErrors) {
        state = state.copyWith(isTransientPollRetrying: true);
        return;
      }
    }

    _cancelTimers();
    _wipeSensitiveMemory();
    state = state.copyWith(
      phase: JellyfinQuickConnectPhase.error,
      isTransientPollRetrying: false,
      lastError:
          pollError ??
          const OpenfinError(
            code: OpenfinErrorCodes.jellyfinQuickConnectFailed,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinQuickConnectFailed,
            technicalMessage: 'Jellyfin Quick Connect polling failed.',
          ),
    );
  }

  Future<void> _exchangeApprovedSecret(int activeEpoch) async {
    final String? secretToExchange = _activeSecret;
    final String? wireBaseUrl = _activeWireBaseUrl;
    final String? deviceId = _activeDeviceId;
    final String normalizedWebUrl = _activeNormalizedWebUrl ?? '';
    final String? normalizedVpnUrl = _activeNormalizedVpnUrl;
    final bool useSameUrlForVpn = _activeUseSameUrlForVpn;

    if (secretToExchange == null || wireBaseUrl == null || deviceId == null) {
      return;
    }

    final ObjectResult<JellyfinAuthenticationResult> authResult;
    try {
      final JellyfinConnectionService connectionService = ref.read(
        jellyfinConnectionServiceProvider,
      );
      authResult = await connectionService.authenticateWithQuickConnect(
        AuthenticateJellyfinQuickConnectRequest(
          rawServerUrl: wireBaseUrl,
          secret: secretToExchange,
          deviceId: deviceId,
        ),
      );
    } finally {
      // WHY: Always wipe the single-use Quick Connect secret from memory
      // immediately after attempting exchange, whether it succeeded or failed.
      _wipeSensitiveMemory();
    }

    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    final JellyfinAuthenticationResult? authPayload = authResult.data;
    if (authResult.isFailure || authPayload == null) {
      final OpenfinError? authError = authResult.error;
      if (authResult.status == ResultStatus.notFound ||
          authError?.code == OpenfinErrorCodes.jellyfinQuickConnectExpired) {
        _transitionToExpired(activeEpoch);
        return;
      }
      state = state.copyWith(
        phase: JellyfinQuickConnectPhase.error,
        lastError:
            authError ??
            const OpenfinError(
              code: OpenfinErrorCodes.jellyfinQuickConnectFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.jellyfinQuickConnectFailed,
              technicalMessage:
                  'Failed to exchange approved Quick Connect secret.',
            ),
      );
      return;
    }

    final ({bool didSucceed, OpenfinError? error}) vaultOutcome = await ref
        .read(jellyfinConnectionProvider.notifier)
        .completeQuickConnectAuthentication(
          authResult: authPayload,
          normalizedWebUrl: normalizedWebUrl,
          normalizedVpnUrl: normalizedVpnUrl,
          useSameUrlForVpn: useSameUrlForVpn,
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    if (!vaultOutcome.didSucceed) {
      state = state.copyWith(
        phase: JellyfinQuickConnectPhase.error,
        lastError: vaultOutcome.error,
      );
      return;
    }

    state = state.copyWith(
      phase: JellyfinQuickConnectPhase.succeeded,
      clearError: true,
    );
  }

  void _transitionToExpired(int activeEpoch) {
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }
    _cancelTimers();
    _wipeSensitiveMemory();
    state = state.copyWith(
      phase: JellyfinQuickConnectPhase.expired,
      remainingSeconds: 0,
      isTransientPollRetrying: false,
      lastError: const OpenfinError(
        code: OpenfinErrorCodes.jellyfinQuickConnectExpired,
        localizationKey:
            OpenfinErrorLocalizationKeys.jellyfinQuickConnectExpired,
        technicalMessage: 'Jellyfin Quick Connect pairing code expired.',
      ),
    );
  }

  void _handleQuickConnectFlagChanged(bool? previousEnabled, bool nextEnabled) {
    if (!nextEnabled && state.phase != JellyfinQuickConnectPhase.idle) {
      cancelSession(reason: 'feature_flag_disabled');
    }
  }

  void _cancelTimers() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  void _wipeSensitiveMemory() {
    _activeSecret = null;
    _activeWireBaseUrl = null;
    _activeDeviceId = null;
    _activeNormalizedWebUrl = null;
    _activeNormalizedVpnUrl = null;
    _activeUseSameUrlForVpn = true;
  }

  static bool _resolveQuickConnectFlagEnabled(
    FeatureFlagsViewState flagsState,
  ) {
    final bool hasFlagInCatalog = flagsState.flags.any(
      (FeatureFlagState flag) =>
          flag.definition.id == FeatureFlagIds.capabilityJellyfinQuickConnect,
    );
    if (!hasFlagInCatalog) {
      return true;
    }
    return flagsState.isEffectiveEnabled(
      FeatureFlagIds.capabilityJellyfinQuickConnect,
    );
  }
}
