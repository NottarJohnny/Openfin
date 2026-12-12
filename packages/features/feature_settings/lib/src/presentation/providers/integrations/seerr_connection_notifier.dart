import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../state/seerr_connection_view_state.dart';
import '../storage/server_credentials_vault_service_provider.dart';
import 'seerr_connection_service_provider.dart';

/// Riverpod provider exposing reactive [SeerrConnectionViewState] and live
/// Seerr authentication, session restoration, health check, and disconnect
/// orchestration via [SeerrConnectionNotifier].
final NotifierProvider<SeerrConnectionNotifier, SeerrConnectionViewState>
seerrConnectionProvider =
    NotifierProvider<SeerrConnectionNotifier, SeerrConnectionViewState>(
      SeerrConnectionNotifier.new,
    );

/// Riverpod notifier orchestrating Seerr authentication, automatic startup
/// session restoration from [ServerCredentialsVaultService], on-demand health
/// checks, and atomic sign-out.
final class SeerrConnectionNotifier extends Notifier<SeerrConnectionViewState> {
  /// Monotonically increasing generation counter incremented at the start of
  /// every async lifecycle transition (`restoreSession`, `connect`,
  /// `testConnection`, and `disconnect`).
  ///
  /// WHY: A user can tap **Disconnect** while an automatic startup restoration
  /// or **Test Connection** request is still in flight over a slow network.
  /// Comparing the captured `activeEpoch` against `_sessionEpoch` after every
  /// `await` guarantees that stale responses are discarded and can never
  /// overwrite `SeerrConnectionStatus.unconfigured` or re-persist credentials.
  int _sessionEpoch = 0;

  @override
  SeerrConnectionViewState build() {
    // Hydrate persisted Seerr credentials immediately after synchronous
    // construction without blocking Frame 1 paint.
    unawaited(Future<void>.microtask(restoreSession));
    return const SeerrConnectionViewState();
  }

  /// Reads persisted Seerr credentials from [ServerCredentialsVaultService] and
  /// validates the session against `GET /api/v1/auth/me` when present.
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
      // Never fall back to cleartext storage when the OS keyring is locked or
      // the encrypted record is corrupted; surface a recoverable vaultError.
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
      // Zero Seerr network calls when no session has been configured yet.
      state = const SeerrConnectionViewState(hasHydrated: true);
      return;
    }

    state = SeerrConnectionViewState(
      status: SeerrConnectionStatus.connecting,
      credentials: storedCredentials,
      isActionInFlight: true,
      hasHydrated: true,
    );

    final SeerrConnectionService connectionService = ref.read(
      seerrConnectionServiceProvider,
    );
    final ObjectResult<SeerrSessionValidationResult> validationResult =
        await connectionService.validateSession(
          ValidateSeerrSessionRequest(
            serverUrl: storedCredentials.serverUrl,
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

  /// Authenticates against Seerr using [rawServerUrl], [authMode],
  /// [accountIdentifier], and transient [password], persisting only the
  /// resulting passwordless session cookie in [ServerCredentialsVaultService].
  ///
  /// Returns `true` when authentication and encrypted persistence both succeed.
  Future<bool> connect({
    required String rawServerUrl,
    required SeerrAuthMode authMode,
    required String accountIdentifier,
    required String password,
  }) async {
    final int activeEpoch = ++_sessionEpoch;
    final SeerrConnectionStatus previousStatus = state.status;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    final SeerrConnectionService connectionService = ref.read(
      seerrConnectionServiceProvider,
    );
    final ObjectResult<SeerrAuthenticationResult> authResult =
        await connectionService.authenticate(
          AuthenticateSeerrRequest(
            rawServerUrl: rawServerUrl,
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

    final ServerCredentialsVaultService vaultService = ref.read(
      serverCredentialsVaultServiceProvider,
    );
    final ObjectResult<SeerrSessionCredentials> saveResult = await vaultService
        .saveSeerrCredentials(
          SaveSeerrCredentialsRequest(credentials: authPayload.credentials),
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
      credentials: saveResult.data ?? authPayload.credentials,
      serverStatus: authPayload.serverStatus,
      userProfile: authPayload.userProfile,
      hasHydrated: true,
    );
    return true;
  }

  /// Runs an on-demand health and session validation check against the active
  /// Seerr server while preserving the current UI state non-blockingly.
  Future<void> testConnection() async {
    final SeerrSessionCredentials? currentCredentials = state.credentials;
    if (currentCredentials == null) {
      await restoreSession();
      return;
    }

    final int activeEpoch = ++_sessionEpoch;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    final SeerrConnectionService connectionService = ref.read(
      seerrConnectionServiceProvider,
    );
    final ObjectResult<SeerrSessionValidationResult> validationResult =
        await connectionService.validateSession(
          ValidateSeerrSessionRequest(
            serverUrl: currentCredentials.serverUrl,
            sessionCredential: currentCredentials.sessionCredential,
          ),
        );
    if (!ref.mounted || activeEpoch != _sessionEpoch) {
      return;
    }

    _applyValidationResult(
      storedCredentials: currentCredentials,
      validationResult: validationResult,
      activeEpoch: activeEpoch,
    );
  }

  /// Invalidates any in-flight Seerr requests, sends a best-effort server
  /// logout (`POST /api/v1/auth/logout`), and atomically deletes only the Seerr
  /// entry from [ServerCredentialsVaultService].
  Future<void> disconnect() async {
    // Advance the epoch immediately so any in-flight startup restoration or
    // health check cannot overwrite the unconfigured state once it resolves.
    final int activeEpoch = ++_sessionEpoch;
    final SeerrSessionCredentials? activeCredentials = state.credentials;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    if (activeCredentials != null) {
      final SeerrConnectionService connectionService = ref.read(
        seerrConnectionServiceProvider,
      );
      // Best-effort remote sign-out: ignore offline/network errors because
      // local vault erasure must still succeed when the server is unreachable.
      await connectionService.logout(
        LogoutSeerrRequest(
          serverUrl: activeCredentials.serverUrl,
          sessionCredential: activeCredentials.sessionCredential,
        ),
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

      // WHY: Legacy or partially migrated vault entries may store an empty,
      // non-numeric, or stale `userId`. Re-hydrating `userId` from
      // `GET /api/v1/auth/me` immediately unlocks user-scoped endpoints such as
      // "My Recent Requests" and "My Watchlist", and persists the repaired
      // value back to the encrypted vault in the background.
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
      // Preserve `storedCredentials` metadata so Settings → Integrations can
      // pre-fill server URL, auth mode, and username for fast reconnection.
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
      // Preserve the valid session without misclassifying 403 as expiry.
      state = state.copyWith(
        status: SeerrConnectionStatus.connected,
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
    // WHY: Vault persistence of a hydrated `userId` is a best-effort repair.
    // The active in-memory session is already valid, so a transient keyring
    // write failure must not demote `connected` state into `vaultError`.
    if (saveResult.isSuccess && saveResult.data != null) {
      state = state.copyWith(credentials: saveResult.data);
    }
  }
}
