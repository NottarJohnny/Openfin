import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../state/feature_flags_view_state.dart';
import '../../state/network_transport_view_state.dart';
import '../bootstrap/startup_preferences_snapshot_provider.dart';
import '../feature_flags/feature_flags_notifier.dart';
import '../storage/server_credentials_vault_service_provider.dart';
import 'network_transport_preferences_service_provider.dart';
import 'wireguard_profile_import_service_provider.dart';
import 'wireguard_profile_vault_service_provider.dart';
import 'wireguard_tunnel_service_provider.dart';

/// Riverpod provider exposing reactive [NetworkTransportViewState] and live
/// `Web` vs `VPN` transport orchestration via [NetworkTransportNotifier].
final NotifierProvider<NetworkTransportNotifier, NetworkTransportViewState>
networkTransportProvider =
    NotifierProvider<NetworkTransportNotifier, NetworkTransportViewState>(
      NetworkTransportNotifier.new,
    );

/// Riverpod notifier orchestrating pre-Frame-1 fail-closed VPN gating,
/// `Web ↔ VPN` transport mode selection, encrypted WireGuard profile import /
/// manual creation / secret-preserving edit, handshake-verified tunnel
/// lifecycle, origin allowlist synchronization, app-resume reconnection, and
/// live `capability.vpn.wireguard.enabled` hot-toggles.
final class NetworkTransportNotifier
    extends Notifier<NetworkTransportViewState> {
  final Map<VpnOriginSlot, String> _desiredOriginsBySlot =
      <VpnOriginSlot, String>{};
  StreamSubscription<WireguardTunnelTelemetry>? _telemetrySubscription;
  int _operationEpoch = 0;

  @override
  NetworkTransportViewState build() {
    final WireguardTunnelService tunnelService = ref.watch(
      wireguardTunnelServiceProvider,
    );
    final StartupPreferencesSnapshot? startupSnapshot = ref.watch(
      startupPreferencesSnapshotProvider,
    );

    _telemetrySubscription?.cancel();
    _telemetrySubscription = tunnelService.telemetryStream.listen(
      _handleTelemetryStreamEmission,
    );
    ref.onDispose(() {
      _telemetrySubscription?.cancel();
      _telemetrySubscription = null;
    });

    final FeatureFlagsViewState initialFlags = ref.read(featureFlagsProvider);
    final bool initialCapabilityEnabled = _resolveWireguardCapabilityEnabled(
      initialFlags,
    );

    ref.listen<FeatureFlagsViewState>(
      featureFlagsProvider,
      _handleFeatureFlagsChanged,
    );

    // WHY: When `startupPreferencesSnapshotProvider` is pre-hydrated prior to
    // `runApp`, seeding `effectiveMode` synchronously on Frame 1 guarantees
    // `isFailClosedGateBlocking` is already `true` before
    // `JellyfinConnectionNotifier.restoreSession()` or
    // `SeerrConnectionNotifier.restoreSession()` executes a single microtask.
    if (startupSnapshot != null) {
      final NetworkTransportMode hydratedMode =
          startupSnapshot.networkTransportMode;
      final NetworkTransportMode effectiveMode = initialCapabilityEnabled
          ? hydratedMode
          : NetworkTransportMode.web;
      unawaited(Future<void>.microtask(_hydrateVaultProfileAndConnectIfNeeded));
      return NetworkTransportViewState(
        persistedMode: hydratedMode,
        effectiveMode: effectiveMode,
        isWireguardCapabilityEnabled: initialCapabilityEnabled,
        telemetry: tunnelService.currentTelemetry,
        lastError: startupSnapshot.networkTransportRecoveryError,
      );
    }

    unawaited(Future<void>.microtask(hydrate));
    return NetworkTransportViewState(
      isWireguardCapabilityEnabled: initialCapabilityEnabled,
      telemetry: tunnelService.currentTelemetry,
    );
  }

  /// Hydrates both the persisted [NetworkTransportMode] and encrypted
  /// [WireguardTunnelProfile], automatically initiating a handshake-verified
  /// tunnel connection when `effectiveMode == NetworkTransportMode.vpn`.
  Future<void> hydrate() async {
    final int activeEpoch = ++_operationEpoch;
    final NetworkTransportPreferencesService preferencesService = ref.read(
      networkTransportPreferencesServiceProvider,
    );
    final ObjectResult<NetworkTransportMode> modeResult =
        await preferencesService.getTransportMode(
          const GetNetworkTransportModeRequest(),
        );
    if (!ref.mounted || activeEpoch != _operationEpoch) {
      return;
    }

    final NetworkTransportMode persistedMode =
        modeResult.data ?? NetworkTransportMode.web;
    final bool capabilityEnabled = _resolveWireguardCapabilityEnabled(
      ref.read(featureFlagsProvider),
    );
    final NetworkTransportMode effectiveMode = capabilityEnabled
        ? persistedMode
        : NetworkTransportMode.web;

    state = state.copyWith(
      persistedMode: persistedMode,
      effectiveMode: effectiveMode,
      isWireguardCapabilityEnabled: capabilityEnabled,
      lastError: modeResult.error,
      clearError: modeResult.error == null,
    );

    await _loadVaultProfileForEpoch(activeEpoch);
  }

  /// Switches the user's active transport mode between [NetworkTransportMode.web]
  /// and [NetworkTransportMode.vpn] non-destructively.
  Future<void> selectTransportMode(NetworkTransportMode targetMode) async {
    if (!state.isWireguardCapabilityEnabled &&
        targetMode == NetworkTransportMode.vpn) {
      return;
    }

    final int activeEpoch = ++_operationEpoch;
    final NetworkTransportPreferencesService preferencesService = ref.read(
      networkTransportPreferencesServiceProvider,
    );

    // Arm the fail-closed VPN gate immediately in memory before awaiting disk
    // persistence so zero concurrent connector requests can slip out over the
    // host network during a `Web -> VPN` transition.
    final NetworkTransportMode nextEffectiveMode =
        state.isWireguardCapabilityEnabled
        ? targetMode
        : NetworkTransportMode.web;
    state = state.copyWith(
      persistedMode: targetMode,
      effectiveMode: nextEffectiveMode,
      isActionInFlight: true,
      clearError: true,
    );

    final ObjectResult<NetworkTransportMode> saveModeResult =
        await preferencesService.setTransportMode(
          SetNetworkTransportModeRequest(mode: targetMode),
        );
    if (!ref.mounted || activeEpoch != _operationEpoch) {
      return;
    }

    if (saveModeResult.isFailure && saveModeResult.error != null) {
      state = state.copyWith(
        lastError: saveModeResult.error,
        isActionInFlight: false,
      );
      return;
    }

    if (nextEffectiveMode == NetworkTransportMode.web) {
      final WireguardTunnelService tunnelService = ref.read(
        wireguardTunnelServiceProvider,
      );
      await tunnelService.disconnectTunnel(
        const DisconnectWireguardTunnelRequest(),
      );
      if (!ref.mounted || activeEpoch != _operationEpoch) {
        return;
      }
      state = state.copyWith(
        telemetry: _buildIdleTelemetryForProfile(state.storedProfile),
        isActionInFlight: false,
      );
      return;
    }

    if (state.storedProfile == null) {
      state = state.copyWith(
        telemetry: WireguardTunnelTelemetry.unconfigured,
        isActionInFlight: false,
      );
      return;
    }

    await _connectTunnelForEpoch(
      activeEpoch: activeEpoch,
      profile: state.storedProfile!,
      isReconnect: false,
    );
  }

  /// Opens the structured WireGuard form in first-time **Manual Entry** mode.
  void openManualForm() {
    state = state.copyWith(
      isManualFormOpen: true,
      isEditingProfile: false,
      clearError: true,
    );
  }

  /// Opens the structured WireGuard form in **Edit Profile** mode pre-filled
  /// with non-secret metadata from [NetworkTransportViewState.storedProfile].
  void openEditProfileForm() {
    if (state.storedProfile == null) {
      return;
    }
    state = state.copyWith(
      isEditingProfile: true,
      isManualFormOpen: false,
      clearError: true,
    );
  }

  /// Closes the manual entry or profile edit form without altering stored keys.
  void closeProfileForm() {
    state = state.copyWith(
      isManualFormOpen: false,
      isEditingProfile: false,
      clearError: true,
    );
  }

  /// Imports a standard `wg-quick` `.conf` file into memory via
  /// [WireguardProfileImportService], encrypts it inside the vault, and
  /// initiates a handshake-verified connection when in VPN mode.
  Future<bool> importFromConfigFile() async {
    final int activeEpoch = ++_operationEpoch;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    final WireguardProfileImportService importService = ref.read(
      wireguardProfileImportServiceProvider,
    );
    final ObjectResult<ImportedWireguardConfigPayload> pickResult =
        await importService.pickConfigurationFile(
          const PickWireguardConfigFileRequest(),
        );
    if (!ref.mounted || activeEpoch != _operationEpoch) {
      return false;
    }

    final ImportedWireguardConfigPayload? payload = pickResult.data;
    if (pickResult.isFailure || payload == null) {
      final bool wasCancelled =
          pickResult.status == ResultStatus.cancelled ||
          pickResult.error?.code == OpenfinErrorCodes.wireguardImportCancelled;
      state = state.copyWith(
        isActionInFlight: false,
        lastError: wasCancelled ? null : pickResult.error,
        clearError: wasCancelled,
      );
      return false;
    }

    return _parseSaveAndConnectForEpoch(
      activeEpoch: activeEpoch,
      rawConfigText: payload.rawConfigText,
      suggestedProfileName: payload.suggestedProfileName,
    );
  }

  /// Launches the camera QR scanner via [WireguardProfileImportService],
  /// parses and encrypts the decoded WireGuard configuration, and connects.
  Future<bool> importFromQrCode() async {
    final int activeEpoch = ++_operationEpoch;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    final WireguardProfileImportService importService = ref.read(
      wireguardProfileImportServiceProvider,
    );
    final ObjectResult<ImportedWireguardConfigPayload> scanResult =
        await importService.scanQrCode(const ScanWireguardQrCodeRequest());
    if (!ref.mounted || activeEpoch != _operationEpoch) {
      return false;
    }

    final ImportedWireguardConfigPayload? payload = scanResult.data;
    if (scanResult.isFailure || payload == null) {
      final bool wasCancelled =
          scanResult.status == ResultStatus.cancelled ||
          scanResult.error?.code == OpenfinErrorCodes.wireguardImportCancelled;
      state = state.copyWith(
        isActionInFlight: false,
        lastError: wasCancelled ? null : scanResult.error,
        clearError: wasCancelled,
      );
      return false;
    }

    return _parseSaveAndConnectForEpoch(
      activeEpoch: activeEpoch,
      rawConfigText: payload.rawConfigText,
      suggestedProfileName: WireguardTunnelProfile.defaultProfileName,
    );
  }

  /// Parses a pasted `wg-quick` `.conf` text buffer, encrypts the validated
  /// profile in the secure vault, and connects when VPN mode is active.
  Future<bool> importFromPastedConfig({
    required String rawConfigText,
    String? suggestedProfileName,
  }) async {
    final int activeEpoch = ++_operationEpoch;
    state = state.copyWith(isActionInFlight: true, clearError: true);
    return _parseSaveAndConnectForEpoch(
      activeEpoch: activeEpoch,
      rawConfigText: rawConfigText,
      suggestedProfileName: suggestedProfileName,
    );
  }

  /// Validates, encrypts, and activates a manually entered or partially edited
  /// [WireguardTunnelProfile].
  ///
  /// ### Partial Secret Edit Invariant
  /// When editing an existing [NetworkTransportViewState.storedProfile], leaving
  /// [rawPrivateKey] blank (or leaving [rawPresharedKey] blank while
  /// [clearStoredPresharedKey] is `false`) preserves the existing secret stored
  /// in `SecureKeyValueStore` without ever exposing it to UI text controllers.
  Future<bool> saveManualOrEditedProfile({
    required String profileName,
    required String rawPrivateKey,
    required List<String> rawAddresses,
    required List<String> rawDnsServers,
    required int mtu,
    required String rawPeerPublicKey,
    required String? rawPresharedKey,
    required String rawEndpoint,
    required List<String> rawAllowedIps,
    required int? persistentKeepaliveSeconds,
    bool clearStoredPresharedKey = false,
  }) async {
    final int activeEpoch = ++_operationEpoch;
    final WireguardTunnelProfile? existingProfile = state.storedProfile;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    final String effectivePrivateKey =
        rawPrivateKey.trim().isEmpty && existingProfile != null
        ? existingProfile.interfaceConfig.privateKey
        : rawPrivateKey.trim();

    final String? effectivePresharedKey;
    if (clearStoredPresharedKey) {
      effectivePresharedKey = null;
    } else if ((rawPresharedKey == null || rawPresharedKey.trim().isEmpty) &&
        existingProfile != null) {
      effectivePresharedKey = existingProfile.peerConfig.presharedKey;
    } else {
      final String trimmedPsk = (rawPresharedKey ?? '').trim();
      effectivePresharedKey = trimmedPsk.isEmpty ? null : trimmedPsk;
    }

    final WireguardTunnelProfile candidateProfile = WireguardTunnelProfile(
      profileName: profileName,
      interfaceConfig: WireguardInterfaceConfig(
        privateKey: effectivePrivateKey,
        addresses: rawAddresses,
        dnsServers: rawDnsServers,
        mtu: mtu,
      ),
      peerConfig: WireguardPeerConfig(
        publicKey: rawPeerPublicKey,
        presharedKey: effectivePresharedKey,
        endpoint: rawEndpoint,
        allowedIps: rawAllowedIps,
        persistentKeepaliveSeconds: persistentKeepaliveSeconds,
      ),
    );

    final ObjectResult<WireguardTunnelProfile> validationResult =
        WireguardProfileValidator.validateAndNormalize(candidateProfile);
    final WireguardTunnelProfile? validatedProfile = validationResult.data;
    if (validationResult.isFailure || validatedProfile == null) {
      state = state.copyWith(
        isActionInFlight: false,
        lastError: validationResult.error,
      );
      return false;
    }

    return _persistAndConnectForEpoch(
      activeEpoch: activeEpoch,
      validatedProfile: validatedProfile,
    );
  }

  /// Connects (or re-handshakes when already active) the stored WireGuard
  /// profile and verifies `lastHandshakeTime > 0`.
  Future<bool> connectOrReconnect({bool isReconnect = false}) async {
    final int activeEpoch = ++_operationEpoch;
    WireguardTunnelProfile? profile = state.storedProfile;
    if (profile == null) {
      final WireguardProfileVaultService vaultService = ref.read(
        wireguardProfileVaultServiceProvider,
      );
      final ObjectResult<WireguardTunnelProfile?> vaultResult =
          await vaultService.getProfile(const GetWireguardProfileRequest());
      if (!ref.mounted || activeEpoch != _operationEpoch) {
        return false;
      }
      if (vaultResult.isFailure) {
        state = state.copyWith(
          telemetry: WireguardTunnelTelemetry(
            status: WireguardConnectionStatus.vaultError,
            lastError: vaultResult.error,
          ),
          lastError: vaultResult.error,
          isActionInFlight: false,
          hasHydrated: true,
        );
        return false;
      }
      profile = vaultResult.data;
    }

    if (profile == null) {
      state = state.copyWith(
        telemetry: WireguardTunnelTelemetry.unconfigured,
        lastError: const OpenfinError(
          code: OpenfinErrorCodes.wireguardProfileNotConfigured,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardProfileNotConfigured,
          technicalMessage:
              'Cannot connect WireGuard tunnel because no profile is stored.',
        ),
        isActionInFlight: false,
      );
      return false;
    }

    return _connectTunnelForEpoch(
      activeEpoch: activeEpoch,
      profile: profile,
      isReconnect: isReconnect || state.isTunnelConnected,
    );
  }

  /// Disconnects the active userspace WireGuard tunnel and rotates/invalidates
  /// the loopback capability token while keeping the stored encrypted profile
  /// and fail-closed VPN mode armed.
  Future<void> disconnect() async {
    final int activeEpoch = ++_operationEpoch;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    final WireguardTunnelService tunnelService = ref.read(
      wireguardTunnelServiceProvider,
    );
    final ActionResult disconnectResult = await tunnelService.disconnectTunnel(
      const DisconnectWireguardTunnelRequest(),
    );
    if (!ref.mounted || activeEpoch != _operationEpoch) {
      return;
    }

    state = state.copyWith(
      telemetry: _buildIdleTelemetryForProfile(state.storedProfile),
      lastError: disconnectResult.isFailure ? disconnectResult.error : null,
      clearError: disconnectResult.isSuccess,
      isActionInFlight: false,
    );
  }

  /// Permanently removes the encrypted WireGuard profile from
  /// [WireguardProfileVaultService] after stopping any active tunnel session,
  /// leaving Jellyfin and Seerr credentials untouched.
  Future<bool> deleteProfile() async {
    final int activeEpoch = ++_operationEpoch;
    state = state.copyWith(isActionInFlight: true, clearError: true);

    final WireguardTunnelService tunnelService = ref.read(
      wireguardTunnelServiceProvider,
    );
    await tunnelService.disconnectTunnel(
      const DisconnectWireguardTunnelRequest(),
    );
    if (!ref.mounted || activeEpoch != _operationEpoch) {
      return false;
    }

    final WireguardProfileVaultService vaultService = ref.read(
      wireguardProfileVaultServiceProvider,
    );
    final ActionResult clearResult = await vaultService.clearProfile(
      const ClearWireguardProfileRequest(),
    );
    if (!ref.mounted || activeEpoch != _operationEpoch) {
      return false;
    }

    if (clearResult.isFailure) {
      state = state.copyWith(
        telemetry: WireguardTunnelTelemetry(
          status: WireguardConnectionStatus.vaultError,
          lastError: clearResult.error,
        ),
        lastError: clearResult.error,
        isActionInFlight: false,
      );
      return false;
    }

    state = state.copyWith(
      clearStoredProfile: true,
      telemetry: WireguardTunnelTelemetry.unconfigured,
      isEditingProfile: false,
      isManualFormOpen: false,
      isActionInFlight: false,
      clearError: true,
    );
    return true;
  }

  /// Registers or clears the upstream canonical server origin for [slot] on the
  /// loopback capability bridge's anti-SSRF allowlist.
  Future<void> registerAllowedOrigin({
    required VpnOriginSlot slot,
    required String? logicalServerUrl,
  }) async {
    final String? normalizedVpnUrl = logicalServerUrl == null
        ? null
        : OpenfinServerUrlValidator.tryNormalizeVpnServerUrl(
            logicalServerUrl,
            allowedIpBlocks: state.allowedIpBlocks,
          );
    final String? canonicalOrigin = normalizedVpnUrl == null
        ? null
        : OpenfinServerUrlValidator.extractCanonicalOrigin(normalizedVpnUrl);

    if (canonicalOrigin == null) {
      _desiredOriginsBySlot.remove(slot);
    } else {
      _desiredOriginsBySlot[slot] = canonicalOrigin;
    }

    if (!state.isTunnelConnected) {
      return;
    }

    final WireguardTunnelService tunnelService = ref.read(
      wireguardTunnelServiceProvider,
    );
    final ObjectResult<WireguardTunnelTelemetry> updateResult =
        await tunnelService.updateAllowedOrigins(
          UpdateWireguardAllowedOriginsRequest(
            allowedOriginsBySlot: Map<VpnOriginSlot, String>.unmodifiable(
              _desiredOriginsBySlot,
            ),
          ),
        );
    if (!ref.mounted) {
      return;
    }
    if (updateResult.isSuccess && updateResult.data != null) {
      state = state.copyWith(telemetry: updateResult.data);
    }
  }

  /// Refreshes live RX/TX byte counters and peer handshake timestamps from
  /// [WireguardTunnelService].
  Future<void> refreshTelemetry() async {
    if (!state.isTunnelConnected) {
      return;
    }
    final WireguardTunnelService tunnelService = ref.read(
      wireguardTunnelServiceProvider,
    );
    final ObjectResult<WireguardTunnelTelemetry> telemetryResult =
        await tunnelService.getTelemetry(
          const GetWireguardTunnelTelemetryRequest(),
        );
    if (!ref.mounted) {
      return;
    }
    if (telemetryResult.isSuccess && telemetryResult.data != null) {
      state = state.copyWith(telemetry: telemetryResult.data);
    }
  }

  /// Re-verifies the WireGuard UDP tunnel when the application returns to the
  /// foreground (`AppLifecycleState.resumed`) while VPN mode is active so
  /// Wi-Fi ↔ cellular roaming recovers seamlessly (`Reconnecting -> Connected`).
  Future<void> handleAppResumed() async {
    if (state.effectiveMode != NetworkTransportMode.vpn ||
        state.storedProfile == null ||
        state.isActionInFlight) {
      return;
    }
    await connectOrReconnect(isReconnect: true);
  }

  /// Dismisses the currently displayed diagnostic error banner.
  void dismissError() {
    state = state.copyWith(clearError: true);
  }

  Future<void> _hydrateVaultProfileAndConnectIfNeeded() async {
    final int activeEpoch = ++_operationEpoch;
    await _loadVaultProfileForEpoch(activeEpoch);
  }

  Future<void> _loadVaultProfileForEpoch(int activeEpoch) async {
    final WireguardProfileVaultService vaultService = ref.read(
      wireguardProfileVaultServiceProvider,
    );
    final ObjectResult<WireguardTunnelProfile?> profileResult =
        await vaultService.getProfile(const GetWireguardProfileRequest());
    if (!ref.mounted || activeEpoch != _operationEpoch) {
      return;
    }

    if (profileResult.isFailure) {
      state = state.copyWith(
        clearStoredProfile: true,
        telemetry: WireguardTunnelTelemetry(
          status: WireguardConnectionStatus.vaultError,
          lastError: profileResult.error,
        ),
        lastError: profileResult.error,
        isActionInFlight: false,
        hasHydrated: true,
      );
      return;
    }

    final WireguardTunnelProfile? profile = profileResult.data;
    if (profile == null) {
      state = state.copyWith(
        clearStoredProfile: true,
        telemetry: WireguardTunnelTelemetry.unconfigured,
        isActionInFlight: false,
        hasHydrated: true,
      );
      return;
    }

    state = state.copyWith(
      storedProfile: profile,
      telemetry: _buildIdleTelemetryForProfile(profile),
      hasHydrated: true,
    );

    if (state.effectiveMode == NetworkTransportMode.vpn) {
      await _connectTunnelForEpoch(
        activeEpoch: activeEpoch,
        profile: profile,
        isReconnect: false,
      );
    }
  }

  Future<bool> _parseSaveAndConnectForEpoch({
    required int activeEpoch,
    required String rawConfigText,
    required String? suggestedProfileName,
  }) async {
    final WireguardTunnelService tunnelService = ref.read(
      wireguardTunnelServiceProvider,
    );
    final ObjectResult<WireguardTunnelProfile> parseResult = await tunnelService
        .parseConfig(
          ParseWireguardConfigRequest(
            rawConfigText: rawConfigText,
            suggestedProfileName: suggestedProfileName,
          ),
        );
    if (!ref.mounted || activeEpoch != _operationEpoch) {
      return false;
    }

    final WireguardTunnelProfile? parsedProfile = parseResult.data;
    if (parseResult.isFailure || parsedProfile == null) {
      state = state.copyWith(
        isActionInFlight: false,
        lastError: parseResult.error,
      );
      return false;
    }

    return _persistAndConnectForEpoch(
      activeEpoch: activeEpoch,
      validatedProfile: parsedProfile,
    );
  }

  Future<bool> _persistAndConnectForEpoch({
    required int activeEpoch,
    required WireguardTunnelProfile validatedProfile,
  }) async {
    final WireguardProfileVaultService vaultService = ref.read(
      wireguardProfileVaultServiceProvider,
    );
    final ObjectResult<WireguardTunnelProfile> saveResult = await vaultService
        .saveProfile(SaveWireguardProfileRequest(profile: validatedProfile));
    if (!ref.mounted || activeEpoch != _operationEpoch) {
      return false;
    }

    final WireguardTunnelProfile? persistedProfile = saveResult.data;
    if (saveResult.isFailure || persistedProfile == null) {
      state = state.copyWith(
        telemetry: WireguardTunnelTelemetry(
          status: WireguardConnectionStatus.vaultError,
          lastError: saveResult.error,
        ),
        lastError: saveResult.error,
        isActionInFlight: false,
      );
      return false;
    }

    state = state.copyWith(
      storedProfile: persistedProfile,
      isEditingProfile: false,
      isManualFormOpen: false,
      hasHydrated: true,
      clearError: true,
    );

    if (state.effectiveMode != NetworkTransportMode.vpn) {
      state = state.copyWith(
        telemetry: _buildIdleTelemetryForProfile(persistedProfile),
        isActionInFlight: false,
      );
      return true;
    }

    return _connectTunnelForEpoch(
      activeEpoch: activeEpoch,
      profile: persistedProfile,
      isReconnect: false,
    );
  }

  Future<bool> _connectTunnelForEpoch({
    required int activeEpoch,
    required WireguardTunnelProfile profile,
    required bool isReconnect,
  }) async {
    await _seedDesiredOriginsFromVaultIfEmpty(profile);
    if (!ref.mounted || activeEpoch != _operationEpoch) {
      return false;
    }

    state = state.copyWith(
      storedProfile: profile,
      telemetry: WireguardTunnelTelemetry(
        status: isReconnect
            ? WireguardConnectionStatus.reconnecting
            : WireguardConnectionStatus.connecting,
        profileName: profile.profileName,
        peerEndpoint: profile.peerConfig.endpoint,
        clientTunnelAddresses: profile.interfaceConfig.addresses,
      ),
      isActionInFlight: true,
      clearError: true,
    );

    final WireguardTunnelService tunnelService = ref.read(
      wireguardTunnelServiceProvider,
    );
    final Map<VpnOriginSlot, String> originsSnapshot =
        Map<VpnOriginSlot, String>.unmodifiable(_desiredOriginsBySlot);

    final ObjectResult<WireguardTunnelTelemetry> connectResult = isReconnect
        ? await tunnelService.reconnectTunnel(
            ReconnectWireguardTunnelRequest(
              profile: profile,
              allowedOriginsBySlot: originsSnapshot,
            ),
          )
        : await tunnelService.connectTunnel(
            ConnectWireguardTunnelRequest(
              profile: profile,
              allowedOriginsBySlot: originsSnapshot,
            ),
          );
    if (!ref.mounted || activeEpoch != _operationEpoch) {
      return false;
    }

    final WireguardTunnelTelemetry resolvedTelemetry =
        connectResult.data ?? tunnelService.currentTelemetry;
    if (connectResult.isSuccess && resolvedTelemetry.hasVerifiedConnection) {
      state = state.copyWith(
        telemetry: resolvedTelemetry,
        isActionInFlight: false,
        clearError: true,
      );
      return true;
    }

    final OpenfinError effectiveError =
        connectResult.error ??
        resolvedTelemetry.lastError ??
        const OpenfinError(
          code: OpenfinErrorCodes.wireguardHandshakeTimeout,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardHandshakeTimeout,
          technicalMessage:
              'WireGuard tunnel failed handshake verification within timeout.',
        );
    final WireguardConnectionStatus failedStatus =
        effectiveError.code == OpenfinErrorCodes.wireguardHandshakeTimeout
        ? WireguardConnectionStatus.handshakeFailed
        : WireguardConnectionStatus.disconnected;
    state = state.copyWith(
      telemetry: WireguardTunnelTelemetry(
        status: failedStatus,
        profileName: profile.profileName,
        peerEndpoint: profile.peerConfig.endpoint,
        clientTunnelAddresses: profile.interfaceConfig.addresses,
        lastError: effectiveError,
      ),
      lastError: effectiveError,
      isActionInFlight: false,
    );
    return false;
  }

  Future<void> _seedDesiredOriginsFromVaultIfEmpty(
    WireguardTunnelProfile profile,
  ) async {
    final ServerCredentialsVaultService credentialsVault = ref.read(
      serverCredentialsVaultServiceProvider,
    );
    final List<IpCidrBlock> allowedBlocks = profile.parsedAllowedIpBlocks;

    if (!_desiredOriginsBySlot.containsKey(VpnOriginSlot.jellyfin)) {
      final ObjectResult<JellyfinSessionCredentials?> jellyfinResult =
          await credentialsVault.getJellyfinCredentials(
            const GetJellyfinCredentialsRequest(),
          );
      final String? logicalUrl = jellyfinResult.data?.resolveLogicalServerUrl(
        NetworkTransportMode.vpn,
      );
      final String? normalizedUrl = logicalUrl == null
          ? null
          : OpenfinServerUrlValidator.tryNormalizeVpnServerUrl(
              logicalUrl,
              allowedIpBlocks: allowedBlocks,
            );
      final String? origin = normalizedUrl == null
          ? null
          : OpenfinServerUrlValidator.extractCanonicalOrigin(normalizedUrl);
      if (origin != null) {
        _desiredOriginsBySlot[VpnOriginSlot.jellyfin] = origin;
      }
    }

    if (!_desiredOriginsBySlot.containsKey(VpnOriginSlot.seerr)) {
      final ObjectResult<SeerrSessionCredentials?> seerrResult =
          await credentialsVault.getSeerrCredentials(
            const GetSeerrCredentialsRequest(),
          );
      final String? logicalUrl = seerrResult.data?.resolveLogicalServerUrl(
        NetworkTransportMode.vpn,
      );
      final String? normalizedUrl = logicalUrl == null
          ? null
          : OpenfinServerUrlValidator.tryNormalizeVpnServerUrl(
              logicalUrl,
              allowedIpBlocks: allowedBlocks,
            );
      final String? origin = normalizedUrl == null
          ? null
          : OpenfinServerUrlValidator.extractCanonicalOrigin(normalizedUrl);
      if (origin != null) {
        _desiredOriginsBySlot[VpnOriginSlot.seerr] = origin;
      }
    }
  }

  void _handleTelemetryStreamEmission(WireguardTunnelTelemetry nextTelemetry) {
    if (!ref.mounted) {
      return;
    }
    state = state.copyWith(telemetry: nextTelemetry);
  }

  void _handleFeatureFlagsChanged(
    FeatureFlagsViewState? previousFlags,
    FeatureFlagsViewState nextFlags,
  ) {
    final bool nextCapabilityEnabled = _resolveWireguardCapabilityEnabled(
      nextFlags,
    );
    if (nextCapabilityEnabled == state.isWireguardCapabilityEnabled) {
      return;
    }

    final int activeEpoch = ++_operationEpoch;
    if (!nextCapabilityEnabled) {
      // WHY: Hot-toggling `capability.vpn.wireguard.enabled` OFF must tear down
      // the active userspace tunnel and loopback token immediately and fall
      // back non-destructively to `Web` mode without erasing the user's
      // encrypted WireGuard profile or persisted `persistedMode`.
      final WireguardTunnelService tunnelService = ref.read(
        wireguardTunnelServiceProvider,
      );
      unawaited(
        tunnelService.disconnectTunnel(
          const DisconnectWireguardTunnelRequest(),
        ),
      );
      state = state.copyWith(
        isWireguardCapabilityEnabled: false,
        effectiveMode: NetworkTransportMode.web,
        telemetry: _buildIdleTelemetryForProfile(state.storedProfile),
        isActionInFlight: false,
        clearError: true,
      );
      return;
    }

    // Re-enabling `capability.vpn.wireguard.enabled` restores the persisted
    // transport mode and auto-connects when `vpn` + stored profile exist.
    final NetworkTransportMode restoredMode = state.persistedMode;
    state = state.copyWith(
      isWireguardCapabilityEnabled: true,
      effectiveMode: restoredMode,
      clearError: true,
    );
    if (restoredMode == NetworkTransportMode.vpn &&
        state.storedProfile != null) {
      unawaited(
        _connectTunnelForEpoch(
          activeEpoch: activeEpoch,
          profile: state.storedProfile!,
          isReconnect: false,
        ),
      );
    }
  }

  static bool _resolveWireguardCapabilityEnabled(
    FeatureFlagsViewState flagsState,
  ) {
    final bool hasFlagInCatalog = flagsState.flags.any(
      (FeatureFlagState flag) =>
          flag.definition.id == FeatureFlagIds.capabilityVpnWireguardEnabled,
    );
    if (!hasFlagInCatalog) {
      return !kIsWeb;
    }
    return flagsState.isEffectiveEnabled(
      FeatureFlagIds.capabilityVpnWireguardEnabled,
    );
  }

  static WireguardTunnelTelemetry _buildIdleTelemetryForProfile(
    WireguardTunnelProfile? profile,
  ) {
    if (profile == null) {
      return WireguardTunnelTelemetry.unconfigured;
    }
    return WireguardTunnelTelemetry(
      status: WireguardConnectionStatus.disconnected,
      profileName: profile.profileName,
      peerEndpoint: profile.peerConfig.endpoint,
      clientTunnelAddresses: profile.interfaceConfig.addresses,
    );
  }
}
