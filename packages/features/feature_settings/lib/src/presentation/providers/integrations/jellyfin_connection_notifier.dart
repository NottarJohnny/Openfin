import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../../domain/models/staged_server_endpoints.dart';
import '../../state/jellyfin_connection_view_state.dart';
import '../../state/network_transport_view_state.dart';
import '../storage/server_credentials_vault_service_provider.dart';
import 'jellyfin_connection_service_provider.dart';
import 'jellyfin_device_id_service_provider.dart';
import 'network_transport_notifier.dart';

/// Riverpod provider exposing reactive [JellyfinConnectionViewState] and live
/// Jellyfin authentication, session restoration, dual-URL endpoint editing,
/// health check, and disconnect orchestration via [JellyfinConnectionNotifier].
final NotifierProvider<JellyfinConnectionNotifier, JellyfinConnectionViewState>
jellyfinConnectionProvider =
    NotifierProvider<JellyfinConnectionNotifier, JellyfinConnectionViewState>(
      JellyfinConnectionNotifier.new,
    );

/// Riverpod notifier orchestrating Jellyfin authentication, automatic startup
/// session restoration from [ServerCredentialsVaultService], fail-closed VPN
/// transport gating, dual Web/VPN endpoint persistence, stable `DeviceId`
/// reuse, and atomic sign-out.
final class JellyfinConnectionNotifier
    extends Notifier<JellyfinConnectionViewState> {
  /// Monotonically increasing generation counter incremented at the start of
  /// every async lifecycle transition (`restoreSession`, `connect`,
  /// `updateServerEndpoints`, `testConnection`, and `disconnect`).
  ///
  /// WHY: A user can tap **Disconnect** or toggle `Web <-> VPN` while an
  /// automatic startup restoration or **Test Connection** request is still in
  /// flight. Comparing `activeEpoch` against `_sessionEpoch` after every
  /// `await` guarantees stale responses are discarded.
  int _sessionEpoch = 0;
  int _stagedRevision = 0;

  @override
  JellyfinConnectionViewState build() {
    ref.listen<NetworkTransportViewState>(
      networkTransportProvider,
      _handleNetworkTransportChanged,
    );
    // Hydrate persisted Jellyfin credentials immediately after synchronous
    // construction without blocking Frame 1 paint.
    unawaited(Future<void>.microtask(restoreSession));
    return const JellyfinConnectionViewState();
  }

  /// Reads persisted Jellyfin credentials from [ServerCredentialsVaultService]
  /// and validates the session against `GET /Users/Me` and
  /// `GET /System/Info/Public` strictly over the active transport's verified
  /// wire URL.
  Future<void> restoreSession() async {
    final int activeEpoch = ++_sessionEpoch;
    final ServerCredentialsVaultService vaultService = ref.read(
      serverCredentialsVaultServiceProvider,
    );

    final ObjectResult<JellyfinSessionCredentials?> vaultResult =
        await vaultService.getJellyfinCredentials(
          const GetJellyfinCredentialsRequest(),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    if (!vaultResult.isSuccess) {
      // Never fall back to cleartext storage when the OS keyring is locked or
      // the encrypted record is corrupted; surface a recoverable vaultError.
      state = state.copyWith(
        status: JellyfinConnectionStatus.vaultError,
        clearCredentials: true,
        clearServerInfo: true,
        clearUserProfile: true,
        lastError:
            vaultResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.secureStorageReadFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.secureStorageReadFailed,
              technicalMessage:
                  'Failed to read Jellyfin credentials from encrypted vault.',
            ),
        isActionInFlight: false,
        hasHydrated: true,
      );
      return;
    }

    final JellyfinSessionCredentials? storedCredentials = vaultResult.data;
    if (storedCredentials == null) {
      // Zero Jellyfin network calls when no session has been configured yet.
      state = JellyfinConnectionViewState(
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

  /// Authenticates against Jellyfin using [rawServerUrl] (and optional dual
  /// [rawVpnServerUrl] when [useSameUrlForVpn] is `false`), [username], and
  /// transient [password], persisting only passwordless logical credentials in
  /// [ServerCredentialsVaultService].
  ///
  /// Returns `true` when authentication and encrypted persistence both succeed.
  Future<bool> connect({
    required String rawServerUrl,
    required String username,
    required String password,
    String? rawVpnServerUrl,
    bool useSameUrlForVpn = true,
  }) async {
    final int activeEpoch = ++_sessionEpoch;
    final JellyfinConnectionStatus previousStatus = state.status;
    final String? existingDeviceId = state.credentials?.deviceId.trim();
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
        status: previousStatus == JellyfinConnectionStatus.connecting
            ? JellyfinConnectionStatus.unconfigured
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

    final String resolvedDeviceId;
    if (existingDeviceId != null && existingDeviceId.isNotEmpty) {
      resolvedDeviceId = existingDeviceId;
    } else {
      final JellyfinDeviceIdService deviceIdService = ref.read(
        jellyfinDeviceIdServiceProvider,
      );
      final ObjectResult<String> deviceIdResult = await deviceIdService
          .getOrCreateDeviceId(const GetOrCreateJellyfinDeviceIdRequest());
      if (!ref.mounted || activeEpoch != _sessionEpoch) {
        return false;
      }

      final String? persistedDeviceId = deviceIdResult.data;
      if (!deviceIdResult.isSuccess ||
          persistedDeviceId == null ||
          persistedDeviceId.trim().isEmpty) {
        state = state.copyWith(
          status: previousStatus == JellyfinConnectionStatus.connecting
              ? JellyfinConnectionStatus.unconfigured
              : previousStatus,
          lastError:
              deviceIdResult.error ??
              const OpenfinError(
                code: OpenfinErrorCodes.unexpected,
                localizationKey: OpenfinErrorLocalizationKeys.unexpected,
                technicalMessage:
                    'Unable to resolve a stable Jellyfin DeviceId.',
              ),
          isActionInFlight: false,
          hasHydrated: true,
        );
        return false;
      }
      resolvedDeviceId = persistedDeviceId.trim();
    }

    final JellyfinConnectionService connectionService = ref.read(
      jellyfinConnectionServiceProvider,
    );
    final ObjectResult<JellyfinAuthenticationResult> authResult =
        await connectionService.authenticate(
          AuthenticateJellyfinRequest(
            rawServerUrl: wireBaseUrl,
            username: username,
            password: password,
            deviceId: resolvedDeviceId,
          ),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return false;
    }

    final JellyfinAuthenticationResult? authPayload = authResult.data;
    if (!authResult.isSuccess || authPayload == null) {
      state = state.copyWith(
        status: previousStatus == JellyfinConnectionStatus.connecting
            ? JellyfinConnectionStatus.unconfigured
            : previousStatus,
        lastError:
            authResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.unexpected,
              localizationKey: OpenfinErrorLocalizationKeys.unexpected,
              technicalMessage:
                  'Jellyfin authentication failed without a structured error.',
            ),
        isActionInFlight: false,
        hasHydrated: true,
      );
      return false;
    }

    // WHY: In VPN mode, `wireBaseUrl` is an ephemeral `127.0.0.1` capability
    // bridge URL whose 256-bit token rotates on every session. Persist only
    // canonical logical Web and VPN server URLs inside the encrypted vault.
    final JellyfinSessionCredentials logicalCredentials = authPayload
        .credentials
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
    final ObjectResult<JellyfinSessionCredentials> saveResult =
        await vaultService.saveJellyfinCredentials(
          SaveJellyfinCredentialsRequest(credentials: logicalCredentials),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return false;
    }

    if (!saveResult.isSuccess) {
      state = state.copyWith(
        status: JellyfinConnectionStatus.vaultError,
        lastError:
            saveResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.secureStorageWriteFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
              technicalMessage:
                  'Failed to persist Jellyfin session credentials in vault.',
            ),
        isActionInFlight: false,
        hasHydrated: true,
      );
      return false;
    }

    state = JellyfinConnectionViewState(
      status: JellyfinConnectionStatus.connected,
      credentials: saveResult.data ?? logicalCredentials,
      serverInfo: authPayload.serverInfo,
      userProfile: authPayload.userProfile,
      hasHydrated: true,
    );
    return true;
  }

  /// Non-destructively updates the Web and/or VPN server endpoints of an
  /// existing Jellyfin session without requiring the user's password or losing
  /// the stored `accessToken`.
  Future<bool> updateServerEndpoints({
    required String rawWebServerUrl,
    required String? rawVpnServerUrl,
    required bool useSameUrlForVpn,
  }) async {
    final JellyfinSessionCredentials? currentCredentials = state.credentials;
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

    final JellyfinSessionCredentials updatedCredentials = currentCredentials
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
    final ObjectResult<JellyfinSessionCredentials> saveResult =
        await vaultService.saveJellyfinCredentials(
          SaveJellyfinCredentialsRequest(credentials: updatedCredentials),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return false;
    }

    if (saveResult.isFailure) {
      state = state.copyWith(
        status: JellyfinConnectionStatus.vaultError,
        lastError: saveResult.error,
        isActionInFlight: false,
      );
      return false;
    }

    final JellyfinSessionCredentials persistedCredentials =
        saveResult.data ?? updatedCredentials;
    await _validateStoredCredentialsForEpoch(
      activeEpoch: activeEpoch,
      storedCredentials: persistedCredentials,
    );
    return true;
  }

  /// Runs an on-demand health and session validation check against the active
  /// Jellyfin server over the current transport mode's wire URL.
  Future<void> testConnection() async {
    final JellyfinSessionCredentials? currentCredentials = state.credentials;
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

  /// Invalidates any in-flight Jellyfin requests, sends a best-effort server
  /// logout (`POST /Sessions/Logout`) when the active transport permits
  /// outbound traffic, and atomically deletes only the Jellyfin entry from
  /// [ServerCredentialsVaultService].
  Future<void> disconnect() async {
    final int activeEpoch = ++_sessionEpoch;
    final JellyfinSessionCredentials? activeCredentials = state.credentials;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    if (activeCredentials != null) {
      final NetworkTransportViewState transportState = ref.read(
        networkTransportProvider,
      );
      final String? wireBaseUrl = transportState.resolveWireBaseUrl(
        slot: VpnOriginSlot.jellyfin,
        logicalServerUrl: activeCredentials.resolveLogicalServerUrl(
          transportState.effectiveMode,
        ),
      );
      // WHY: Enforce fail-closed VPN gating even during sign-out. If VPN mode
      // is active and disconnected, `wireBaseUrl` is `null`, so we skip the
      // remote HTTP logout rather than leaking a packet outside the tunnel.
      if (wireBaseUrl != null) {
        final JellyfinConnectionService connectionService = ref.read(
          jellyfinConnectionServiceProvider,
        );
        await connectionService.logout(
          LogoutJellyfinRequest(
            serverUrl: wireBaseUrl,
            accessToken: activeCredentials.accessToken,
            deviceId: activeCredentials.deviceId,
          ),
        );
        if (!ref.mounted || activeEpoch != _sessionEpoch) {
          return;
        }
      }
      await ref
          .read(networkTransportProvider.notifier)
          .registerAllowedOrigin(
            slot: VpnOriginSlot.jellyfin,
            logicalServerUrl: null,
          );
      if (!ref.mounted || activeEpoch != _sessionEpoch) {
        return;
      }
    }

    final ServerCredentialsVaultService vaultService = ref.read(
      serverCredentialsVaultServiceProvider,
    );
    final ActionResult clearResult = await vaultService
        .clearJellyfinCredentials(const ClearJellyfinCredentialsRequest());
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    if (!clearResult.isSuccess) {
      state = state.copyWith(
        status: JellyfinConnectionStatus.vaultError,
        lastError:
            clearResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.secureStorageWriteFailed,
              localizationKey:
                  OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
              technicalMessage:
                  'Failed to clear Jellyfin credentials from encrypted vault.',
            ),
        isActionInFlight: false,
        hasHydrated: true,
      );
      return;
    }

    state = const JellyfinConnectionViewState(hasHydrated: true);
  }

  /// Clears the currently displayed inline diagnostic error banner.
  void dismissError() {
    state = state.copyWith(clearError: true);
  }

  /// Stages validated Jellyfin Web and/or VPN server endpoints strictly in
  /// memory (never writing fake or blank credentials to the encrypted vault)
  /// so the sign-in form and Quick Connect flow pre-fill seamlessly.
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

  /// Validates [rawWebServerUrl] / [rawVpnServerUrl], enforces the fail-closed
  /// VPN gate when `VPN` transport mode is active, registers the Jellyfin
  /// loopback bridge origin if needed, and resolves the stable `DeviceId` prior
  /// to initiating Jellyfin Quick Connect.
  Future<
    ({
      String? wireBaseUrl,
      String normalizedWebUrl,
      String? normalizedVpnUrl,
      bool effectiveUseSameUrlForVpn,
      String? deviceId,
      NetworkTransportMode activeTransportMode,
      bool isVpnDisconnected,
      OpenfinError? error,
    })
  >
  prepareQuickConnectContext({
    required String rawWebServerUrl,
    required bool useSameUrlForVpn,
    String? rawVpnServerUrl,
  }) async {
    final NetworkTransportViewState initialTransport = ref.read(
      networkTransportProvider,
    );
    final NetworkTransportMode activeMode = initialTransport.effectiveMode;
    final bool effectiveSameUrl =
        !initialTransport.isWireguardCapabilityEnabled || useSameUrlForVpn;

    final ({
      String normalizedWebUrl,
      String? normalizedVpnUrl,
      OpenfinError? error,
    })
    endpointValidation = _validateDualServerEndpoints(
      rawWebServerUrl: rawWebServerUrl,
      rawVpnServerUrl: rawVpnServerUrl,
      useSameUrlForVpn: effectiveSameUrl,
    );
    if (endpointValidation.error != null) {
      return (
        wireBaseUrl: null,
        normalizedWebUrl: endpointValidation.normalizedWebUrl,
        normalizedVpnUrl: endpointValidation.normalizedVpnUrl,
        effectiveUseSameUrlForVpn: effectiveSameUrl,
        deviceId: null,
        activeTransportMode: activeMode,
        isVpnDisconnected: false,
        error: endpointValidation.error,
      );
    }

    String? resolvedWireBaseUrl;
    if (activeMode == NetworkTransportMode.web) {
      if (endpointValidation.normalizedWebUrl.isEmpty) {
        return (
          wireBaseUrl: null,
          normalizedWebUrl: endpointValidation.normalizedWebUrl,
          normalizedVpnUrl: endpointValidation.normalizedVpnUrl,
          effectiveUseSameUrlForVpn: effectiveSameUrl,
          deviceId: null,
          activeTransportMode: activeMode,
          isVpnDisconnected: false,
          error: const OpenfinError(
            code: OpenfinErrorCodes.missingWebModeServerUrl,
            localizationKey:
                OpenfinErrorLocalizationKeys.missingWebModeServerUrl,
            technicalMessage:
                'Cannot start Quick Connect in Web mode without a Web Mode '
                'Server URL.',
          ),
        );
      }
      resolvedWireBaseUrl = endpointValidation.normalizedWebUrl;
    } else {
      // WHY: Enforce Openfin's fail-closed VPN gate before issuing any Quick
      // Connect HTTP probe. Zero packets may leave on the public host network
      // when VPN mode is active and the WireGuard tunnel is disconnected.
      if (!initialTransport.isTunnelConnected) {
        final bool hasProfile = initialTransport.hasStoredProfile;
        return (
          wireBaseUrl: null,
          normalizedWebUrl: endpointValidation.normalizedWebUrl,
          normalizedVpnUrl: endpointValidation.normalizedVpnUrl,
          effectiveUseSameUrlForVpn: effectiveSameUrl,
          deviceId: null,
          activeTransportMode: activeMode,
          isVpnDisconnected: true,
          error: OpenfinError(
            code: hasProfile
                ? OpenfinErrorCodes.wireguardNotConnected
                : OpenfinErrorCodes.wireguardProfileNotConfigured,
            localizationKey: hasProfile
                ? OpenfinErrorLocalizationKeys.wireguardNotConnected
                : OpenfinErrorLocalizationKeys.wireguardProfileNotConfigured,
            technicalMessage:
                'Fail-closed VPN gate blocked Quick Connect while WireGuard '
                'tunnel is not connected.',
          ),
        );
      }

      final String logicalVpnUrl = effectiveSameUrl
          ? endpointValidation.normalizedWebUrl
          : (endpointValidation.normalizedVpnUrl ?? '');
      await ref
          .read(networkTransportProvider.notifier)
          .registerAllowedOrigin(
            slot: VpnOriginSlot.jellyfin,
            logicalServerUrl: logicalVpnUrl,
          );
      if (!ref.mounted) {
        return (
          wireBaseUrl: null,
          normalizedWebUrl: endpointValidation.normalizedWebUrl,
          normalizedVpnUrl: endpointValidation.normalizedVpnUrl,
          effectiveUseSameUrlForVpn: effectiveSameUrl,
          deviceId: null,
          activeTransportMode: activeMode,
          isVpnDisconnected: false,
          error: null,
        );
      }

      final NetworkTransportViewState refreshedTransport = ref.read(
        networkTransportProvider,
      );
      resolvedWireBaseUrl = refreshedTransport.resolveWireBaseUrl(
        slot: VpnOriginSlot.jellyfin,
        logicalServerUrl: logicalVpnUrl,
      );
      if (resolvedWireBaseUrl == null) {
        return (
          wireBaseUrl: null,
          normalizedWebUrl: endpointValidation.normalizedWebUrl,
          normalizedVpnUrl: endpointValidation.normalizedVpnUrl,
          effectiveUseSameUrlForVpn: effectiveSameUrl,
          deviceId: null,
          activeTransportMode: activeMode,
          isVpnDisconnected: !refreshedTransport.isTunnelConnected,
          error: const OpenfinError(
            code: OpenfinErrorCodes.disallowedVpnServerUrl,
            localizationKey:
                OpenfinErrorLocalizationKeys.disallowedVpnServerUrl,
            technicalMessage:
                'Unable to register Jellyfin VPN origin for Quick Connect.',
          ),
        );
      }
    }

    final String? existingDeviceId = state.credentials?.deviceId.trim();
    final String resolvedDeviceId;
    if (existingDeviceId != null && existingDeviceId.isNotEmpty) {
      resolvedDeviceId = existingDeviceId;
    } else {
      final JellyfinDeviceIdService deviceIdService = ref.read(
        jellyfinDeviceIdServiceProvider,
      );
      final ObjectResult<String> deviceIdResult = await deviceIdService
          .getOrCreateDeviceId(const GetOrCreateJellyfinDeviceIdRequest());
      final String? persistedDeviceId = deviceIdResult.data?.trim();
      if (!deviceIdResult.isSuccess ||
          persistedDeviceId == null ||
          persistedDeviceId.isEmpty) {
        return (
          wireBaseUrl: null,
          normalizedWebUrl: endpointValidation.normalizedWebUrl,
          normalizedVpnUrl: endpointValidation.normalizedVpnUrl,
          effectiveUseSameUrlForVpn: effectiveSameUrl,
          deviceId: null,
          activeTransportMode: activeMode,
          isVpnDisconnected: false,
          error:
              deviceIdResult.error ??
              const OpenfinError(
                code: OpenfinErrorCodes.unexpected,
                localizationKey: OpenfinErrorLocalizationKeys.unexpected,
                technicalMessage:
                    'Unable to resolve a stable Jellyfin DeviceId for Quick '
                    'Connect.',
              ),
        );
      }
      resolvedDeviceId = persistedDeviceId;
    }

    return (
      wireBaseUrl: resolvedWireBaseUrl,
      normalizedWebUrl: endpointValidation.normalizedWebUrl,
      normalizedVpnUrl: endpointValidation.normalizedVpnUrl,
      effectiveUseSameUrlForVpn: effectiveSameUrl,
      deviceId: resolvedDeviceId,
      activeTransportMode: activeMode,
      isVpnDisconnected: false,
      error: null,
    );
  }

  /// Persists passwordless [JellyfinSessionCredentials] obtained via Quick
  /// Connect using canonical logical Web/VPN URLs (never ephemeral `127.0.0.1`
  /// bridge URLs), clears any staged URLs, and transitions Jellyfin to
  /// [JellyfinConnectionStatus.connected].
  Future<({bool didSucceed, OpenfinError? error})>
  completeQuickConnectAuthentication({
    required JellyfinAuthenticationResult authResult,
    required String normalizedWebUrl,
    required String? normalizedVpnUrl,
    required bool useSameUrlForVpn,
  }) async {
    final int activeEpoch = ++_sessionEpoch;
    final JellyfinSessionCredentials logicalCredentials = authResult.credentials
        .copyWith(
          serverUrl: normalizedWebUrl,
          vpnServerUrl: useSameUrlForVpn ? null : normalizedVpnUrl,
          clearVpnServerUrl: useSameUrlForVpn,
          useSameUrlForVpn: useSameUrlForVpn,
        );

    final ServerCredentialsVaultService vaultService = ref.read(
      serverCredentialsVaultServiceProvider,
    );
    final ObjectResult<JellyfinSessionCredentials> saveResult =
        await vaultService.saveJellyfinCredentials(
          SaveJellyfinCredentialsRequest(credentials: logicalCredentials),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return (didSucceed: false, error: null);
    }

    if (!saveResult.isSuccess) {
      final OpenfinError vaultError =
          saveResult.error ??
          const OpenfinError(
            code: OpenfinErrorCodes.secureStorageWriteFailed,
            localizationKey:
                OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
            technicalMessage:
                'Failed to persist Jellyfin Quick Connect credentials in vault.',
          );
      state = state.copyWith(
        status: JellyfinConnectionStatus.vaultError,
        lastError: vaultError,
        isActionInFlight: false,
        hasHydrated: true,
      );
      return (didSucceed: false, error: vaultError);
    }

    state = JellyfinConnectionViewState(
      status: JellyfinConnectionStatus.connected,
      credentials: saveResult.data ?? logicalCredentials,
      serverInfo: authResult.serverInfo,
      userProfile: authResult.userProfile,
      hasHydrated: true,
    );
    return (didSucceed: true, error: null);
  }

  Future<void> _validateStoredCredentialsForEpoch({
    required int activeEpoch,
    required JellyfinSessionCredentials storedCredentials,
  }) async {
    NetworkTransportViewState transportState = ref.read(
      networkTransportProvider,
    );
    final NetworkTransportMode activeMode = transportState.effectiveMode;

    if (storedCredentials.isMissingUrlForMode(activeMode)) {
      final bool missingWebUrl = activeMode == NetworkTransportMode.web;
      state = JellyfinConnectionViewState(
        status: JellyfinConnectionStatus.offline,
        credentials: storedCredentials,
        serverInfo: state.serverInfo,
        userProfile: state.userProfile,
        lastError: OpenfinError(
          code: missingWebUrl
              ? OpenfinErrorCodes.missingWebModeServerUrl
              : OpenfinErrorCodes.missingVpnModeServerUrl,
          localizationKey: missingWebUrl
              ? OpenfinErrorLocalizationKeys.missingWebModeServerUrl
              : OpenfinErrorLocalizationKeys.missingVpnModeServerUrl,
          technicalMessage:
              'Jellyfin session has no configured server URL for $activeMode.',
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
            slot: VpnOriginSlot.jellyfin,
            logicalServerUrl: logicalUrl,
          );
      if (!ref.mounted || activeEpoch != _sessionEpoch) {
        return;
      }
      transportState = ref.read(networkTransportProvider);
      if (!transportState.isTunnelConnected) {
        // Fail-closed: preserve stored credentials and zero network packets
        // while the WireGuard tunnel is unconfigured, connecting, or stopped.
        state = JellyfinConnectionViewState(
          status: JellyfinConnectionStatus.offline,
          credentials: storedCredentials,
          serverInfo: state.serverInfo,
          userProfile: state.userProfile,
          hasHydrated: true,
        );
        return;
      }
    }

    final String? wireBaseUrl = transportState.resolveWireBaseUrl(
      slot: VpnOriginSlot.jellyfin,
      logicalServerUrl: logicalUrl,
    );
    if (wireBaseUrl == null) {
      state = JellyfinConnectionViewState(
        status: JellyfinConnectionStatus.offline,
        credentials: storedCredentials,
        serverInfo: state.serverInfo,
        userProfile: state.userProfile,
        lastError: const OpenfinError(
          code: OpenfinErrorCodes.disallowedVpnServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.disallowedVpnServerUrl,
          technicalMessage:
              'Configured Jellyfin server URL could not be resolved into a '
              'verified wire URL for the active transport mode.',
        ),
        hasHydrated: true,
      );
      return;
    }

    state = JellyfinConnectionViewState(
      status: JellyfinConnectionStatus.connecting,
      credentials: storedCredentials,
      serverInfo: state.serverInfo,
      userProfile: state.userProfile,
      isActionInFlight: true,
      hasHydrated: true,
    );

    final JellyfinConnectionService connectionService = ref.read(
      jellyfinConnectionServiceProvider,
    );
    final ObjectResult<JellyfinSessionValidationResult> validationResult =
        await connectionService.validateSession(
          ValidateJellyfinSessionRequest(
            serverUrl: wireBaseUrl,
            accessToken: storedCredentials.accessToken,
            deviceId: storedCredentials.deviceId,
          ),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    _applyValidationResult(
      storedCredentials: storedCredentials,
      validationResult: validationResult,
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
    required JellyfinConnectionStatus previousStatus,
  }) async {
    NetworkTransportViewState transportState = ref.read(
      networkTransportProvider,
    );
    if (transportState.effectiveMode == NetworkTransportMode.web) {
      if (normalizedWebUrl.isEmpty) {
        state = state.copyWith(
          status: previousStatus == JellyfinConnectionStatus.connecting
              ? JellyfinConnectionStatus.unconfigured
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
        status: previousStatus == JellyfinConnectionStatus.connecting
            ? JellyfinConnectionStatus.unconfigured
            : previousStatus,
        lastError: OpenfinError(
          code: hasProfile
              ? OpenfinErrorCodes.wireguardNotConnected
              : OpenfinErrorCodes.wireguardProfileNotConfigured,
          localizationKey: hasProfile
              ? OpenfinErrorLocalizationKeys.wireguardNotConnected
              : OpenfinErrorLocalizationKeys.wireguardProfileNotConfigured,
          technicalMessage:
              'Fail-closed VPN gate blocked Jellyfin sign-in while WireGuard '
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
          slot: VpnOriginSlot.jellyfin,
          logicalServerUrl: logicalVpnUrl,
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return null;
    }

    transportState = ref.read(networkTransportProvider);
    final String? wireBaseUrl = transportState.resolveWireBaseUrl(
      slot: VpnOriginSlot.jellyfin,
      logicalServerUrl: logicalVpnUrl,
    );
    if (wireBaseUrl == null) {
      state = state.copyWith(
        status: previousStatus == JellyfinConnectionStatus.connecting
            ? JellyfinConnectionStatus.unconfigured
            : previousStatus,
        lastError: const OpenfinError(
          code: OpenfinErrorCodes.disallowedVpnServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.disallowedVpnServerUrl,
          technicalMessage:
              'Unable to register Jellyfin VPN origin on loopback bridge.',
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
    final JellyfinSessionCredentials? currentCredentials = state.credentials;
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
    required JellyfinSessionCredentials storedCredentials,
    required ObjectResult<JellyfinSessionValidationResult> validationResult,
  }) {
    final JellyfinSessionValidationResult? payload = validationResult.data;
    if (validationResult.isSuccess && payload != null) {
      state = JellyfinConnectionViewState(
        status: JellyfinConnectionStatus.connected,
        credentials: storedCredentials,
        serverInfo: payload.serverInfo,
        userProfile: payload.userProfile,
        hasHydrated: true,
      );
      return;
    }

    final OpenfinError effectiveError =
        validationResult.error ??
        const OpenfinError(
          code: OpenfinErrorCodes.jellyfinServerUnreachable,
          localizationKey:
              OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
          technicalMessage: 'Jellyfin session validation failed.',
        );

    if (effectiveError.code == OpenfinErrorCodes.jellyfinSessionExpired) {
      state = state.copyWith(
        status: JellyfinConnectionStatus.sessionExpired,
        credentials: storedCredentials,
        lastError: effectiveError,
        isActionInFlight: false,
        hasHydrated: true,
      );
      return;
    }

    if (effectiveError.code ==
        OpenfinErrorCodes.jellyfinInsufficientPermissions) {
      state = state.copyWith(
        status: JellyfinConnectionStatus.connected,
        credentials: storedCredentials,
        lastError: effectiveError,
        isActionInFlight: false,
        hasHydrated: true,
      );
      return;
    }

    state = state.copyWith(
      status: JellyfinConnectionStatus.offline,
      credentials: storedCredentials,
      lastError: effectiveError,
      isActionInFlight: false,
      hasHydrated: true,
    );
  }
}
