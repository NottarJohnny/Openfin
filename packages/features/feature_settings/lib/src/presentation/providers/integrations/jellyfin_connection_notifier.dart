import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../state/jellyfin_connection_view_state.dart';
import '../storage/server_credentials_vault_service_provider.dart';
import 'jellyfin_connection_service_provider.dart';
import 'jellyfin_device_id_service_provider.dart';

/// Riverpod provider exposing reactive [JellyfinConnectionViewState] and live
/// Jellyfin authentication, session restoration, health check, and disconnect
/// orchestration via [JellyfinConnectionNotifier].
final NotifierProvider<JellyfinConnectionNotifier, JellyfinConnectionViewState>
jellyfinConnectionProvider =
    NotifierProvider<JellyfinConnectionNotifier, JellyfinConnectionViewState>(
      JellyfinConnectionNotifier.new,
    );

/// Riverpod notifier orchestrating Jellyfin authentication, automatic startup
/// session restoration from [ServerCredentialsVaultService], on-demand health
/// checks, stable `DeviceId` reuse, and atomic sign-out.
final class JellyfinConnectionNotifier
    extends Notifier<JellyfinConnectionViewState> {
  /// Monotonically increasing generation counter incremented at the start of
  /// every async lifecycle transition (`restoreSession`, `connect`,
  /// `testConnection`, and `disconnect`).
  ///
  /// WHY: A user can tap **Disconnect** while an automatic startup restoration
  /// or **Test Connection** request is still in flight over a slow network.
  /// Comparing the captured `activeEpoch` against `_sessionEpoch` after every
  /// `await` guarantees that stale responses are discarded and can never
  /// overwrite `JellyfinConnectionStatus.unconfigured` or re-persist
  /// credentials.
  int _sessionEpoch = 0;

  @override
  JellyfinConnectionViewState build() {
    // Hydrate persisted Jellyfin credentials immediately after synchronous
    // construction without blocking Frame 1 paint.
    unawaited(Future<void>.microtask(restoreSession));
    return const JellyfinConnectionViewState();
  }

  /// Reads persisted Jellyfin credentials from [ServerCredentialsVaultService]
  /// and validates the session against `GET /Users/Me` and
  /// `GET /System/Info/Public` when present.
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
      state = const JellyfinConnectionViewState(hasHydrated: true);
      return;
    }

    state = JellyfinConnectionViewState(
      status: JellyfinConnectionStatus.connecting,
      credentials: storedCredentials,
      isActionInFlight: true,
      hasHydrated: true,
    );

    final JellyfinConnectionService connectionService = ref.read(
      jellyfinConnectionServiceProvider,
    );
    final ObjectResult<JellyfinSessionValidationResult> validationResult =
        await connectionService.validateSession(
          ValidateJellyfinSessionRequest(
            serverUrl: storedCredentials.serverUrl,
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

  /// Authenticates against Jellyfin using [rawServerUrl], [username], and
  /// transient [password], reusing Openfin's stable per-installation `DeviceId`
  /// and persisting only passwordless credentials in
  /// [ServerCredentialsVaultService].
  ///
  /// Returns `true` when authentication and encrypted persistence both succeed.
  Future<bool> connect({
    required String rawServerUrl,
    required String username,
    required String password,
  }) async {
    final int activeEpoch = ++_sessionEpoch;
    final JellyfinConnectionStatus previousStatus = state.status;
    final String? existingDeviceId = state.credentials?.deviceId.trim();
    state = state.copyWith(isActionInFlight: true, clearError: true);

    // Reuse the existing session's `DeviceId` when re-authenticating an expired
    // session; otherwise fetch or generate the stable installation `DeviceId`.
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
            rawServerUrl: rawServerUrl,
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

    final ServerCredentialsVaultService vaultService = ref.read(
      serverCredentialsVaultServiceProvider,
    );
    final ObjectResult<JellyfinSessionCredentials> saveResult =
        await vaultService.saveJellyfinCredentials(
          SaveJellyfinCredentialsRequest(credentials: authPayload.credentials),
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
      credentials: saveResult.data ?? authPayload.credentials,
      serverInfo: authPayload.serverInfo,
      userProfile: authPayload.userProfile,
      hasHydrated: true,
    );
    return true;
  }

  /// Runs an on-demand health and session validation check against the active
  /// Jellyfin server while preserving the current UI state non-blockingly.
  Future<void> testConnection() async {
    final JellyfinSessionCredentials? currentCredentials = state.credentials;
    if (currentCredentials == null) {
      await restoreSession();
      return;
    }

    final int activeEpoch = ++_sessionEpoch;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    final JellyfinConnectionService connectionService = ref.read(
      jellyfinConnectionServiceProvider,
    );
    final ObjectResult<JellyfinSessionValidationResult> validationResult =
        await connectionService.validateSession(
          ValidateJellyfinSessionRequest(
            serverUrl: currentCredentials.serverUrl,
            accessToken: currentCredentials.accessToken,
            deviceId: currentCredentials.deviceId,
          ),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    _applyValidationResult(
      storedCredentials: currentCredentials,
      validationResult: validationResult,
    );
  }

  /// Invalidates any in-flight Jellyfin requests, sends a best-effort server
  /// logout (`POST /Sessions/Logout`), and atomically deletes only the Jellyfin
  /// entry from [ServerCredentialsVaultService] without touching Seerr
  /// credentials, user preferences, or the persisted `DeviceId`.
  Future<void> disconnect() async {
    // Advance the epoch immediately so any in-flight startup restoration or
    // health check cannot overwrite the unconfigured state once it resolves.
    final int activeEpoch = ++_sessionEpoch;
    final JellyfinSessionCredentials? activeCredentials = state.credentials;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    if (activeCredentials != null) {
      final JellyfinConnectionService connectionService = ref.read(
        jellyfinConnectionServiceProvider,
      );
      // Best-effort remote sign-out: ignore offline/network errors because
      // local vault erasure must still succeed when the server is unreachable.
      await connectionService.logout(
        LogoutJellyfinRequest(
          serverUrl: activeCredentials.serverUrl,
          accessToken: activeCredentials.accessToken,
          deviceId: activeCredentials.deviceId,
        ),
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
      // Preserve `storedCredentials` metadata so Settings → Integrations can
      // pre-fill server URL and username and reuse `deviceId` on reconnect.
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
      // Preserve the valid session without misclassifying 403 as expiry.
      state = state.copyWith(
        status: JellyfinConnectionStatus.connected,
        credentials: storedCredentials,
        lastError: effectiveError,
        isActionInFlight: false,
        hasHydrated: true,
      );
      return;
    }

    // Offline, timeout, TLS, or unexpected 5xx: preserve stored credentials so
    // the user can tap Retry once connectivity recovers.
    state = state.copyWith(
      status: JellyfinConnectionStatus.offline,
      credentials: storedCredentials,
      lastError: effectiveError,
      isActionInFlight: false,
      hasHydrated: true,
    );
  }
}
