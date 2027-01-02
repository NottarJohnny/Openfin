import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../../domain/models/staged_server_endpoints.dart';
import '../../state/network_transport_view_state.dart';
import '../../state/seerr_connection_view_state.dart';
import '../storage/server_credentials_vault_service_provider.dart';
import 'network_transport_notifier.dart';
import 'seerr_connection_service_provider.dart';

/// Riverpod provider exposing reactive [SeerrConnectionViewState] and live
/// Seerr authentication, session restoration, dual-URL endpoint editing,
/// health check, and disconnect orchestration via [SeerrConnectionNotifier].
final NotifierProvider<SeerrConnectionNotifier, SeerrConnectionViewState>
seerrConnectionProvider =
    NotifierProvider<SeerrConnectionNotifier, SeerrConnectionViewState>(
      SeerrConnectionNotifier.new,
    );

/// Riverpod notifier orchestrating Seerr authentication, automatic startup
/// session restoration from [ServerCredentialsVaultService], fail-closed VPN
/// transport gating, dual Web/VPN endpoint persistence, and atomic sign-out.
final class SeerrConnectionNotifier extends Notifier<SeerrConnectionViewState> {
  /// Monotonically increasing generation counter incremented at the start of
  /// every async lifecycle transition (`restoreSession`, `connect`,
  /// `updateServerEndpoints`, `testConnection`, and `disconnect`).
  int _sessionEpoch = 0;
  int _stagedRevision = 0;

  @override
  SeerrConnectionViewState build() {
    ref.listen<NetworkTransportViewState>(
      networkTransportProvider,
      _handleNetworkTransportChanged,
    );
    // Hydrate persisted Seerr credentials immediately after synchronous
    // construction without blocking Frame 1 paint.
    unawaited(Future<void>.microtask(restoreSession));
    return const SeerrConnectionViewState();
  }

  /// Reads persisted Seerr credentials from [ServerCredentialsVaultService] and
  /// validates the session against `GET /api/v1/auth/me` strictly over the
  /// active transport's verified wire URL.
  Future<void> restoreSession() async {
    final int activeEpoch = ++_sessionEpoch;
    final ServerCredentialsVaultService vaultService = ref.read(
      serverCredentialsVaultServiceProvider,
    );

    final ObjectResult<SeerrSessionCredentials?> vaultResult =
        await vaultService.getSeerrCredentials(
          const GetSeerrCredentialsRequest(),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    if (!vaultResult.isSuccess) {
      state = state.copyWith(
        status: SeerrConnectionStatus.vaultError,
        clearCredentials: true,
        clearServerStatus: true,
        clearUserProfile: true,
        lastError:
            vaultResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.secureStorageReadFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.secureStorageReadFailed,
              technicalMessage:
                  'Failed to read Seerr credentials from encrypted vault.',
            ),
        isActionInFlight: false,
        hasHydrated: true,
      );
      return;
    }

    final SeerrSessionCredentials? storedCredentials = vaultResult.data;
    if (storedCredentials == null) {
      state = SeerrConnectionViewState(
        stagedEndpoints: state.stagedEndpoints,
        hasHydrated: true,
      );
      return;
    }

    await _validateStoredCredentialsForEpoch(
      activeEpoch: activeEpoch,
      storedCredentials: storedCredentials,
    );
  }

  /// Authenticates against Seerr using [rawServerUrl] (and optional dual
  /// [rawVpnServerUrl] when [useSameUrlForVpn] is `false`), [authMode],
  /// [accountIdentifier], and transient [password], persisting only logical
  /// passwordless session credentials in [ServerCredentialsVaultService].
  ///
  /// Returns `true` when authentication and encrypted persistence both succeed.
  Future<bool> connect({
    required String rawServerUrl,
    required SeerrAuthMode authMode,
    required String accountIdentifier,
    required String password,
    String? rawVpnServerUrl,
    bool useSameUrlForVpn = true,
  }) async {
    final int activeEpoch = ++_sessionEpoch;
    final SeerrConnectionStatus previousStatus = state.status;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    final ({
      String normalizedWebUrl,
      String? normalizedVpnUrl,
      OpenfinError? error,
    })
    endpointValidation = _validateDualServerEndpoints(
      rawWebServerUrl: rawServerUrl,
      rawVpnServerUrl: rawVpnServerUrl,
      useSameUrlForVpn: useSameUrlForVpn,
    );
    if (endpointValidation.error != null) {
      state = state.copyWith(
        status: previousStatus == SeerrConnectionStatus.connecting
            ? SeerrConnectionStatus.unconfigured
            : previousStatus,
        lastError: endpointValidation.error,
        isActionInFlight: false,
        hasHydrated: true,
      );
      return false;
    }

    final String? wireBaseUrl = await _resolveActiveWireUrlForConnect(
      activeEpoch: activeEpoch,
      normalizedWebUrl: endpointValidation.normalizedWebUrl,
      normalizedVpnUrl: endpointValidation.normalizedVpnUrl,
      useSameUrlForVpn: useSameUrlForVpn,
      previousStatus: previousStatus,
    );
    if (wireBaseUrl == null || !ref.mounted || activeEpoch != _sessionEpoch) {
      return false;
    }

    final SeerrConnectionService connectionService = ref.read(
      seerrConnectionServiceProvider,
    );
    final ObjectResult<SeerrAuthenticationResult> authResult =
        await connectionService.authenticate(
          AuthenticateSeerrRequest(
            rawServerUrl: wireBaseUrl,
            authMode: authMode,
            accountIdentifier: accountIdentifier,
            password: password,
          ),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return false;
    }

    final SeerrAuthenticationResult? authPayload = authResult.data;
    if (!authResult.isSuccess || authPayload == null) {
      state = state.copyWith(
        status: previousStatus == SeerrConnectionStatus.connecting
            ? SeerrConnectionStatus.unconfigured
            : previousStatus,
        lastError:
            authResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.unexpected,
              localizationKey: OpenfinErrorLocalizationKeys.unexpected,
              technicalMessage:
                  'Seerr authentication failed without a structured error.',
            ),
        isActionInFlight: false,
        hasHydrated: true,
      );
      return false;
    }

    // WHY: Never persist ephemeral `127.0.0.1` loopback bridge URLs into the
    // encrypted vault; store canonical logical Web and VPN server endpoints.
    final SeerrSessionCredentials logicalCredentials = authPayload.credentials
        .copyWith(
          serverUrl: endpointValidation.normalizedWebUrl,
          vpnServerUrl: useSameUrlForVpn
              ? null
              : endpointValidation.normalizedVpnUrl,
          clearVpnServerUrl: useSameUrlForVpn,
          useSameUrlForVpn: useSameUrlForVpn,
        );

    final ServerCredentialsVaultService vaultService = ref.read(
      serverCredentialsVaultServiceProvider,
    );
    final ObjectResult<SeerrSessionCredentials> saveResult = await vaultService
        .saveSeerrCredentials(
          SaveSeerrCredentialsRequest(credentials: logicalCredentials),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return false;
    }

    if (!saveResult.isSuccess) {
      state = state.copyWith(
        status: SeerrConnectionStatus.vaultError,
        lastError:
            saveResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.secureStorageWriteFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
              technicalMessage:
                  'Failed to persist Seerr session credentials in vault.',
            ),
        isActionInFlight: false,
        hasHydrated: true,
      );
      return false;
    }

    state = SeerrConnectionViewState(
      status: SeerrConnectionStatus.connected,
      credentials: saveResult.data ?? logicalCredentials,
      serverStatus: authPayload.serverStatus,
      userProfile: authPayload.userProfile,
      hasHydrated: true,
    );
    return true;
  }

  /// Non-destructively updates the Web and/or VPN server endpoints of an
  /// existing Seerr session without requiring the user's password or losing
  /// the stored `connect.sid` session cookie.
  Future<bool> updateServerEndpoints({
    required String rawWebServerUrl,
    required String? rawVpnServerUrl,
    required bool useSameUrlForVpn,
  }) async {
    final SeerrSessionCredentials? currentCredentials = state.credentials;
    if (currentCredentials == null) {
      return false;
    }

    final int activeEpoch = ++_sessionEpoch;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    final ({
      String normalizedWebUrl,
      String? normalizedVpnUrl,
      OpenfinError? error,
    })
    endpointValidation = _validateDualServerEndpoints(
      rawWebServerUrl: rawWebServerUrl,
      rawVpnServerUrl: rawVpnServerUrl,
      useSameUrlForVpn: useSameUrlForVpn,
    );
    if (endpointValidation.error != null) {
      state = state.copyWith(
        lastError: endpointValidation.error,
        isActionInFlight: false,
      );
      return false;
    }

    final SeerrSessionCredentials updatedCredentials = currentCredentials
        .copyWith(
          serverUrl: endpointValidation.normalizedWebUrl,
          vpnServerUrl: useSameUrlForVpn
              ? null
              : endpointValidation.normalizedVpnUrl,
          clearVpnServerUrl: useSameUrlForVpn,
          useSameUrlForVpn: useSameUrlForVpn,
        );

    final ServerCredentialsVaultService vaultService = ref.read(
      serverCredentialsVaultServiceProvider,
    );
    final ObjectResult<SeerrSessionCredentials> saveResult = await vaultService
        .saveSeerrCredentials(
          SaveSeerrCredentialsRequest(credentials: updatedCredentials),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return false;
    }

    if (saveResult.isFailure) {
      state = state.copyWith(
        status: SeerrConnectionStatus.vaultError,
        lastError: saveResult.error,
        isActionInFlight: false,
      );
      return false;
    }

    final SeerrSessionCredentials persistedCredentials =
        saveResult.data ?? updatedCredentials;
    await _validateStoredCredentialsForEpoch(
      activeEpoch: activeEpoch,
      storedCredentials: persistedCredentials,
    );
    return true;
  }

  /// Runs an on-demand health and session validation check against the active
  /// Seerr server over the current transport mode's wire URL.
  Future<void> testConnection() async {
    final SeerrSessionCredentials? currentCredentials = state.credentials;
    if (currentCredentials == null) {
      await restoreSession();
      return;
    }

    final int activeEpoch = ++_sessionEpoch;
    await _validateStoredCredentialsForEpoch(
      activeEpoch: activeEpoch,
      storedCredentials: currentCredentials,
    );
  }

  /// Invalidates any in-flight Seerr requests, sends a best-effort server
  /// logout (`POST /api/v1/auth/logout`) when the active transport permits
  /// outbound traffic, and atomically deletes only the Seerr entry from
  /// [ServerCredentialsVaultService].
  Future<void> disconnect() async {
    final int activeEpoch = ++_sessionEpoch;
    final SeerrSessionCredentials? activeCredentials = state.credentials;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    if (activeCredentials != null) {
      final NetworkTransportViewState transportState = ref.read(
        networkTransportProvider,
      );
      final String? wireBaseUrl = transportState.resolveWireBaseUrl(
        slot: VpnOriginSlot.seerr,
        logicalServerUrl: activeCredentials.resolveLogicalServerUrl(
          transportState.effectiveMode,
        ),
      );
      if (wireBaseUrl != null) {
        final SeerrConnectionService connectionService = ref.read(
          seerrConnectionServiceProvider,
        );
        await connectionService.logout(
          LogoutSeerrRequest(
            serverUrl: wireBaseUrl,
            sessionCredential: activeCredentials.sessionCredential,
          ),
        );
        if (!ref.mounted || activeEpoch != _sessionEpoch) {
          return;
        }
      }
      await ref
          .read(networkTransportProvider.notifier)
          .registerAllowedOrigin(
            slot: VpnOriginSlot.seerr,
            logicalServerUrl: null,
          );
      if (!ref.mounted || activeEpoch != _sessionEpoch) {
        return;
      }
    }

    final ServerCredentialsVaultService vaultService = ref.read(
      serverCredentialsVaultServiceProvider,
    );
    final ActionResult clearResult = await vaultService.clearSeerrCredentials(
      const ClearSeerrCredentialsRequest(),
    );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    if (!clearResult.isSuccess) {
      state = state.copyWith(
        status: SeerrConnectionStatus.vaultError,
        lastError:
            clearResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.secureStorageWriteFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
              technicalMessage:
                  'Failed to clear Seerr credentials from encrypted vault.',
            ),
        isActionInFlight: false,
        hasHydrated: true,
      );
      return;
    }

    state = const SeerrConnectionViewState(hasHydrated: true);
  }

  /// Clears the currently displayed inline diagnostic error banner.
  void dismissError() {
    state = state.copyWith(clearError: true);
  }

  /// Stages validated Seerr Web and/or VPN server endpoints strictly in memory
  /// (never persisting fake credentials to the encrypted vault) so the Seerr
  /// sign-in form pre-fills cleanly after Phone Companion onboarding.
  void stageOnboardingEndpoints({
    required String webServerUrl,
    required bool useSameUrlForVpn,
    String? vpnServerUrl,
  }) {
    state = state.copyWith(
      stagedEndpoints: StagedServerEndpoints(
        webServerUrl: webServerUrl.trim(),
        vpnServerUrl: useSameUrlForVpn ? null : vpnServerUrl?.trim(),
        useSameUrlForVpn: useSameUrlForVpn,
        revision: ++_stagedRevision,
      ),
      clearError: true,
    );
  }

  /// Clears any in-memory staged onboarding endpoints.
  void clearStagedEndpoints() {
    state = state.copyWith(clearStagedEndpoints: true);
  }

  Future<void> _validateStoredCredentialsForEpoch({
    required int activeEpoch,
    required SeerrSessionCredentials storedCredentials,
  }) async {
    NetworkTransportViewState transportState = ref.read(
      networkTransportProvider,
    );
    final NetworkTransportMode activeMode = transportState.effectiveMode;

    if (storedCredentials.isMissingUrlForMode(activeMode)) {
      final bool missingWebUrl = activeMode == NetworkTransportMode.web;
      state = SeerrConnectionViewState(
        status: SeerrConnectionStatus.offline,
        credentials: storedCredentials,
        serverStatus: state.serverStatus,
        userProfile: state.userProfile,
        lastError: OpenfinError(
          code: missingWebUrl
              ? OpenfinErrorCodes.missingWebModeServerUrl
              : OpenfinErrorCodes.missingVpnModeServerUrl,
          localizationKey: missingWebUrl
              ? OpenfinErrorLocalizationKeys.missingWebModeServerUrl
              : OpenfinErrorLocalizationKeys.missingVpnModeServerUrl,
          technicalMessage:
              'Seerr session has no configured server URL for $activeMode.',
        ),
        hasHydrated: true,
      );
      return;
    }

    final String? logicalUrl = storedCredentials.resolveLogicalServerUrl(
      activeMode,
    );

    if (activeMode == NetworkTransportMode.vpn) {
      await ref
          .read(networkTransportProvider.notifier)
          .registerAllowedOrigin(
            slot: VpnOriginSlot.seerr,
            logicalServerUrl: logicalUrl,
          );
      if (!ref.mounted || activeEpoch != _sessionEpoch) {
        return;
      }
      transportState = ref.read(networkTransportProvider);
      if (!transportState.isTunnelConnected) {
        // Fail-closed: preserve stored credentials and zero network packets
        // while the WireGuard tunnel is unconfigured, connecting, or stopped.
        state = SeerrConnectionViewState(
          status: SeerrConnectionStatus.offline,
          credentials: storedCredentials,
          serverStatus: state.serverStatus,
          userProfile: state.userProfile,
          hasHydrated: true,
        );
        return;
      }
    }

    final String? wireBaseUrl = transportState.resolveWireBaseUrl(
      slot: VpnOriginSlot.seerr,
      logicalServerUrl: logicalUrl,
    );
    if (wireBaseUrl == null) {
      state = SeerrConnectionViewState(
        status: SeerrConnectionStatus.offline,
        credentials: storedCredentials,
        serverStatus: state.serverStatus,
        userProfile: state.userProfile,
        lastError: const OpenfinError(
          code: OpenfinErrorCodes.disallowedVpnServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.disallowedVpnServerUrl,
          technicalMessage:
              'Configured Seerr server URL could not be resolved into a '
              'verified wire URL for the active transport mode.',
        ),
        hasHydrated: true,
      );
      return;
    }

    state = SeerrConnectionViewState(
      status: SeerrConnectionStatus.connecting,
      credentials: storedCredentials,
      serverStatus: state.serverStatus,
      userProfile: state.userProfile,
      isActionInFlight: true,
      hasHydrated: true,
    );

    final SeerrConnectionService connectionService = ref.read(
      seerrConnectionServiceProvider,
    );
    final ObjectResult<SeerrSessionValidationResult> validationResult =
        await connectionService.validateSession(
          ValidateSeerrSessionRequest(
            serverUrl: wireBaseUrl,
            sessionCredential: storedCredentials.sessionCredential,
          ),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    _applyValidationResult(
      storedCredentials: storedCredentials,
      validationResult: validationResult,
      activeEpoch: activeEpoch,
    );
  }

  ({String normalizedWebUrl, String? normalizedVpnUrl, OpenfinError? error})
  _validateDualServerEndpoints({
    required String rawWebServerUrl,
    required String? rawVpnServerUrl,
    required bool useSameUrlForVpn,
  }) {
    final NetworkTransportViewState transportState = ref.read(
      networkTransportProvider,
    );
    final String trimmedWebUrl = rawWebServerUrl.trim();

    if (useSameUrlForVpn) {
      if (OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(trimmedWebUrl)) {
        return (
          normalizedWebUrl: '',
          normalizedVpnUrl: null,
          error: const OpenfinError(
            code: OpenfinErrorCodes.insecureHttpUrlRejected,
            localizationKey:
                OpenfinErrorLocalizationKeys.insecureHttpUrlRejected,
            technicalMessage:
                'Web Mode Server URL rejected explicit cleartext http://.',
          ),
        );
      }
      final String? normalizedWeb =
          OpenfinServerUrlValidator.tryNormalizeUserInputUrl(trimmedWebUrl);
      if (normalizedWeb == null) {
        return (
          normalizedWebUrl: '',
          normalizedVpnUrl: null,
          error: const OpenfinError(
            code: OpenfinErrorCodes.invalidServerUrl,
            localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
            technicalMessage: 'Web Mode Server URL is blank or invalid.',
          ),
        );
      }
      return (
        normalizedWebUrl: normalizedWeb,
        normalizedVpnUrl: null,
        error: null,
      );
    }

    String normalizedWeb = '';
    if (trimmedWebUrl.isNotEmpty) {
      if (OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(trimmedWebUrl)) {
        return (
          normalizedWebUrl: '',
          normalizedVpnUrl: null,
          error: const OpenfinError(
            code: OpenfinErrorCodes.insecureHttpUrlRejected,
            localizationKey:
                OpenfinErrorLocalizationKeys.insecureHttpUrlRejected,
            technicalMessage:
                'Web Mode Server URL rejected explicit cleartext http://.',
          ),
        );
      }
      final String? parsedWeb =
          OpenfinServerUrlValidator.tryNormalizeUserInputUrl(trimmedWebUrl);
      if (parsedWeb == null) {
        return (
          normalizedWebUrl: '',
          normalizedVpnUrl: null,
          error: const OpenfinError(
            code: OpenfinErrorCodes.invalidServerUrl,
            localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
            technicalMessage: 'Optional Web Mode Server URL is malformed.',
          ),
        );
      }
      normalizedWeb = parsedWeb;
    }

    final String trimmedVpnUrl = (rawVpnServerUrl ?? '').trim();
    if (trimmedVpnUrl.isEmpty) {
      return (
        normalizedWebUrl: normalizedWeb,
        normalizedVpnUrl: null,
        error: const OpenfinError(
          code: OpenfinErrorCodes.missingVpnModeServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.missingVpnModeServerUrl,
          technicalMessage:
              'VPN Mode Server URL is required when useSameUrlForVpn is false.',
        ),
      );
    }

    final String? normalizedVpn =
        OpenfinServerUrlValidator.tryNormalizeVpnUserInputUrl(
          trimmedVpnUrl,
          allowedIpBlocks: transportState.allowedIpBlocks,
        );
    if (normalizedVpn == null) {
      return (
        normalizedWebUrl: normalizedWeb,
        normalizedVpnUrl: null,
        error: const OpenfinError(
          code: OpenfinErrorCodes.disallowedVpnServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.disallowedVpnServerUrl,
          technicalMessage:
              'VPN Mode Server URL must be HTTPS or an RFC1918/CGNAT/ULA/'
              'AllowedIPs/tunnel-DNS private host.',
        ),
      );
    }

    return (
      normalizedWebUrl: normalizedWeb,
      normalizedVpnUrl: normalizedVpn,
      error: null,
    );
  }

  Future<String?> _resolveActiveWireUrlForConnect({
    required int activeEpoch,
    required String normalizedWebUrl,
    required String? normalizedVpnUrl,
    required bool useSameUrlForVpn,
    required SeerrConnectionStatus previousStatus,
  }) async {
    NetworkTransportViewState transportState = ref.read(
      networkTransportProvider,
    );
    if (transportState.effectiveMode == NetworkTransportMode.web) {
      if (normalizedWebUrl.isEmpty) {
        state = state.copyWith(
          status: previousStatus == SeerrConnectionStatus.connecting
              ? SeerrConnectionStatus.unconfigured
              : previousStatus,
          lastError: const OpenfinError(
            code: OpenfinErrorCodes.missingWebModeServerUrl,
            localizationKey:
                OpenfinErrorLocalizationKeys.missingWebModeServerUrl,
            technicalMessage:
                'Cannot connect in Web mode without a Web Mode Server URL.',
          ),
          isActionInFlight: false,
          hasHydrated: true,
        );
        return null;
      }
      return normalizedWebUrl;
    }

    if (!transportState.isTunnelConnected) {
      final bool hasProfile = transportState.hasStoredProfile;
      state = state.copyWith(
        status: previousStatus == SeerrConnectionStatus.connecting
            ? SeerrConnectionStatus.unconfigured
            : previousStatus,
        lastError: OpenfinError(
          code: hasProfile
              ? OpenfinErrorCodes.wireguardNotConnected
              : OpenfinErrorCodes.wireguardProfileNotConfigured,
          localizationKey: hasProfile
              ? OpenfinErrorLocalizationKeys.wireguardNotConnected
              : OpenfinErrorLocalizationKeys.wireguardProfileNotConfigured,
          technicalMessage:
              'Fail-closed VPN gate blocked Seerr sign-in while WireGuard '
              'tunnel is not connected.',
        ),
        isActionInFlight: false,
        hasHydrated: true,
      );
      return null;
    }

    final String logicalVpnUrl = useSameUrlForVpn
        ? normalizedWebUrl
        : (normalizedVpnUrl ?? '');
    await ref
        .read(networkTransportProvider.notifier)
        .registerAllowedOrigin(
          slot: VpnOriginSlot.seerr,
          logicalServerUrl: logicalVpnUrl,
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return null;
    }

    transportState = ref.read(networkTransportProvider);
    final String? wireBaseUrl = transportState.resolveWireBaseUrl(
      slot: VpnOriginSlot.seerr,
      logicalServerUrl: logicalVpnUrl,
    );
    if (wireBaseUrl == null) {
      state = state.copyWith(
        status: previousStatus == SeerrConnectionStatus.connecting
            ? SeerrConnectionStatus.unconfigured
            : previousStatus,
        lastError: const OpenfinError(
          code: OpenfinErrorCodes.disallowedVpnServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.disallowedVpnServerUrl,
          technicalMessage:
              'Unable to register Seerr VPN origin on loopback bridge.',
        ),
        isActionInFlight: false,
        hasHydrated: true,
      );
      return null;
    }
    return wireBaseUrl;
  }

  void _handleNetworkTransportChanged(
    NetworkTransportViewState? previousTransport,
    NetworkTransportViewState nextTransport,
  ) {
    final bool modeChanged =
        previousTransport?.effectiveMode != nextTransport.effectiveMode;
    final bool tunnelStateChanged =
        previousTransport?.isTunnelConnected != nextTransport.isTunnelConnected;
    final bool bridgeTokenRotated =
        previousTransport?.telemetry.loopbackBridgeBaseUrl !=
        nextTransport.telemetry.loopbackBridgeBaseUrl;

    if (!modeChanged && !tunnelStateChanged && !bridgeTokenRotated) {
      return;
    }
    final SeerrSessionCredentials? currentCredentials = state.credentials;
    if (!state.hasHydrated || currentCredentials == null) {
      return;
    }
    final int activeEpoch = ++_sessionEpoch;
    unawaited(
      _validateStoredCredentialsForEpoch(
        activeEpoch: activeEpoch,
        storedCredentials: currentCredentials,
      ),
    );
  }

  void _applyValidationResult({
    required SeerrSessionCredentials storedCredentials,
    required ObjectResult<SeerrSessionValidationResult> validationResult,
    required int activeEpoch,
  }) {
    final SeerrSessionValidationResult? payload = validationResult.data;
    if (validationResult.isSuccess && payload != null) {
      final String hydratedUserId = payload.userProfile.userId.trim();
      final int? parsedHydratedUserId = int.tryParse(hydratedUserId);
      final int? parsedStoredUserId = int.tryParse(
        storedCredentials.userId.trim(),
      );
      final bool shouldPersistHydratedUserId =
          parsedHydratedUserId != null &&
          parsedHydratedUserId > 0 &&
          (parsedStoredUserId == null ||
              parsedStoredUserId <= 0 ||
              storedCredentials.userId != hydratedUserId);

      final SeerrSessionCredentials effectiveCredentials =
          shouldPersistHydratedUserId
          ? storedCredentials.copyWith(userId: hydratedUserId)
          : storedCredentials;

      state = SeerrConnectionViewState(
        status: SeerrConnectionStatus.connected,
        credentials: effectiveCredentials,
        serverStatus: payload.serverStatus,
        userProfile: payload.userProfile,
        hasHydrated: true,
      );

      if (shouldPersistHydratedUserId) {
        unawaited(
          _persistHydratedCredentials(
            updatedCredentials: effectiveCredentials,
            activeEpoch: activeEpoch,
          ),
        );
      }
      return;
    }

    final OpenfinError effectiveError =
        validationResult.error ??
        const OpenfinError(
          code: OpenfinErrorCodes.seerrServerUnreachable,
          localizationKey: OpenfinErrorLocalizationKeys.seerrServerUnreachable,
          technicalMessage: 'Seerr session validation failed.',
        );

    if (effectiveError.code == OpenfinErrorCodes.seerrSessionExpired) {
      state = state.copyWith(
        status: SeerrConnectionStatus.sessionExpired,
        credentials: storedCredentials,
        lastError: effectiveError,
        isActionInFlight: false,
        hasHydrated: true,
      );
      return;
    }

    if (effectiveError.code == OpenfinErrorCodes.seerrInsufficientPermissions) {
      state = state.copyWith(
        status: SeerrConnectionStatus.connected,
        credentials: storedCredentials,
        lastError: effectiveError,
        isActionInFlight: false,
        hasHydrated: true,
      );
      return;
    }

    state = state.copyWith(
      status: SeerrConnectionStatus.offline,
      credentials: storedCredentials,
      lastError: effectiveError,
      isActionInFlight: false,
      hasHydrated: true,
    );
  }

  Future<void> _persistHydratedCredentials({
    required SeerrSessionCredentials updatedCredentials,
    required int activeEpoch,
  }) async {
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }
    final ServerCredentialsVaultService vaultService = ref.read(
      serverCredentialsVaultServiceProvider,
    );
    final ObjectResult<SeerrSessionCredentials> saveResult = await vaultService
        .saveSeerrCredentials(
          SaveSeerrCredentialsRequest(credentials: updatedCredentials),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }
    if (saveResult.isSuccess && saveResult.data != null) {
      state = state.copyWith(credentials: saveResult.data);
    }
  }
}
