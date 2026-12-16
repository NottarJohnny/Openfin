# Implementation Plan — Isolated Userspace WireGuard VPN Client & Selectable Web vs VPN Transport (#51)

> Linked GitHub Issue: **#51** (`feat(vpn): add isolated WireGuard VPN client and selectable Web vs VPN transport`)

---

## 1. Architectural Impact & Dependencies

### Packages Created
- **`packages/openfin_tunnel_wireguard`** *(New Pure-Dart Isolated Tunnel Package)*:
  - Encapsulates the pure-Dart `wg-quick` `.conf` parser, UAPI configuration builder, hardened `127.0.0.1:<ephemeral_port>` loopback capability bridge (`dart:io` `HttpServer`), HLS `.m3u8` playlist URI rewriter, FFI native engine boundary (`WireguardNativeEngine` + `FfiWireguardNativeEngine`), and embedded official Go userspace `wireguard-go` + `gVisor netstack` native library source (`native/openfin_wg_netstack/go.mod`, `main.go`).
  - Registered in the root `pubspec.yaml` `workspace:` list (`- packages/openfin_tunnel_wireguard`).

### Packages Modified
- **`packages/openfin_core`**:
  - Adds pure-Dart transport mode (`NetworkTransportMode`), WireGuard profile/interface/peer/telemetry models, RFC 7748 Curve25519 client public-key derivation (`Curve25519PublicKeyDeriver`) & 32-byte base64 key validator, pure-Dart IPv4/IPv6 CIDR parser & subnet matcher (`IpCidrBlock`, `IpCidrValidator`), dual-URL extension on `JellyfinSessionCredentials` & `SeerrSessionCredentials` (100% backward-compatible with saved v1 vault JSON), VPN private-subnet & verified `127.0.0.1` loopback-bridge URL validation on `OpenfinServerUrlValidator`, encrypted WireGuard profile vault persistence (`EncryptedWireguardProfileVaultService`), pre-Frame-1 transport-mode hydration in `LocalStartupPreferencesHydrationService` & `StartupPreferencesSnapshot`, and pure-Dart contracts (`WireguardTunnelService`, `WireguardProfileVaultService`, `NetworkTransportPreferencesService`, `WireguardProfileImportService`) with typed `BaseRequest` / `BaseResult` subclasses.
- **`packages/openfin_design_system`**:
  - Adds domain-agnostic zero-blur Glass components (`GlassActionTileWidget` for setup/import action cards and `GlassStatusActionBannerWidget` for compact contextual status strips with trailing CTA) and extends `GlassTextFieldWidget` with optional `minLines` / `maxLines` support for multiline `.conf` paste dialogs.
- **`packages/openfin_connector_jellyfin` & `packages/openfin_connector_seerr`**:
  - Updates `JellyfinDioClientFactory`, `SeerrDioClientFactory`, all `DioJellyfin*Service` / `DioSeerr*Service` URL validators, `JellyfinPlaybackInfoMapper` (`resolveSubpathSafeUrl` & `_appendApiKeyIfMissing`), and Seerr self-hosted `/imageproxy/` / `/avatarproxy/` image URL resolution to accept verified `http://127.0.0.1:<port>/t/<64-hex-token>/<origin_slot>[/<subpath>]` loopback capability-bridge wire base URLs alongside canonical `https://` Web base URLs, while continuing to reject all unverified or non-loopback `http://` URLs on raw OS sockets.
  - Zero WireGuard, FFI, or `openfin_tunnel_wireguard` imports.
- **`packages/openfin_player` & `packages/features/feature_player`**:
  - Updates `DirectTrailerStreamResolverService` and `PlayerLaunchBackdropUrlBuilder` to accept verified loopback capability-bridge stream/artwork URLs alongside `https://` URLs (keeping `PlayerCastArtworkUrlBuilder` strictly `https://`-only so loopback URLs can never leak to LAN receivers).
  - Updates `MediaKitPlayerEngine.sanitizeDiagnosticMessage` to redact `/t/<64-hex-token>/` capability tokens as `/t/<redacted-bridge-token>/`.
  - Extends `PlayerFeatureFlagsState`, `PlayerSessionViewState`, `PlayerTransientNoticeKind`, `PlayerHudContractMapper`, and `PlayerSessionNotifier` so tapping Chromecast/AirPlay in VPN mode displays a localized Glass explanation notice without transmitting private/loopback URLs, and switching `Web → VPN` mid-Cast cleanly disconnects the active Cast session and resumes playback locally at the exact remote timestamp.
- **`packages/features/feature_settings`**:
  - Registers `capability.vpn.wireguard.enabled` and `section.settings.network_transport.enabled` (`UiSlotIds.settingsIntegrations`, **Tab #1, `priority: 5`**) in `SettingsModuleManifest`.
  - Adds `NetworkTransportNotifier` orchestrating pre-Frame-1 fail-closed gating, auto-connect with cryptographic `Noise_IKpsk2` handshake verification, live RX/TX & handshake telemetry polling, app-resume/network-roaming `Reconnecting → Connected` recovery, and live feature-flag teardown/resume.
  - Adds `NetworkTransportIntegrationSectionWidget` (4 setup modes: `.conf` file import, `.conf` text paste, QR scan, manual/edit form preserving masked vault secrets, and connected telemetry summary), `IntegrationActiveTransportBannerWidget` on Jellyfin & Seerr tabs with one-tap jump to `Network & VPN`, `DualServerUrlFieldsWidget` & `ServerEndpointEditDialogWidget` for dual Web/VPN server URLs, and query/deep-link tab targeting (`initialIntegrationTab: 'network'`) on `SettingsModulePage` → `SettingsCategoryDetailPaneWidget` → `SettingsIntegrationsDetailView`.
- **`packages/features/feature_library` & `packages/features/feature_catalogue`**:
  - Extends `LibraryJellyfinSessionState` and `CatalogueSeerrSessionState` with transport-gating status flags (`isVpnSetupRequired`, `isVpnDisconnected`, `isVpnConnecting`, `isMissingActiveModeUrl`) so content modules show accurate localized VPN recovery states and deep-link directly to `/settings/integrations?tab=network` when VPN mode is active and unconfigured or disconnected.
- **`apps/openfin_mobile`**:
  - Wires `UserspaceWireguardTunnelService`, `EncryptedWireguardProfileVaultService`, `PersistentNetworkTransportPreferencesService`, `MobileWireguardProfileImportService` (`file_picker` in-memory read + temp cleanup & `mobile_scanner`), `WireguardQrScannerDialogWidget`, effective wire-URL session bridges, app-lifecycle resume reconnection, `/settings/integrations?tab=network` routing, Android optional camera + `127.0.0.1`-only `network_security_config.xml`, and iOS `NSCameraUsageDescription` + `NSAllowsLocalNetworking = true`.
- **Workspace Tooling & Governance**:
  - Updates `tool/verify_dependency_boundaries.dart` (Rule 3) to include `packageName.startsWith('openfin_tunnel_')`.
  - Adds `tool/build_wireguard_native.ps1` and `tool/build_wireguard_native.sh` to compile `packages/openfin_tunnel_wireguard/native/openfin_wg_netstack` (`c-shared` / `c-archive`) when a Go toolchain is available.
  - Updates `.agents/rules/architecture.md` to document `openfin_tunnel_wireguard` in the dependency graph and record the governed `ADR-0013` private-tunnel / `127.0.0.1` capability-bridge transport boundary.

### Dependency Graph Check
**Confirmed 100% compliant** with `.agents/rules/architecture.md` and `melos run verify:boundaries`:
- `openfin_core`: `meta` only (zero internal Openfin deps, zero Flutter/`dart:ui`, zero `dart:io` in domain models).
- `openfin_design_system`: Flutter & UI packages only (zero internal Openfin deps).
- `openfin_tunnel_wireguard`: `openfin_core`, `ffi: ^2.1.3`, `meta: '>=1.15.0 <2.0.0'` (zero Flutter, zero `feature_*`, zero `openfin_connector_*`, zero `openfin_player`).
- `openfin_connector_jellyfin`, `openfin_connector_seerr`, `openfin_player`: `openfin_core` only (zero `openfin_tunnel_wireguard` dependency).
- `feature_settings`, `feature_library`, `feature_catalogue`, `feature_player`: `openfin_core` and `openfin_design_system` only (zero `openfin_tunnel_wireguard`, zero cross-feature imports, zero `file_picker` / `mobile_scanner` plugin imports).
- `apps/openfin_mobile` (`pubspec.yaml` additions):
  - `openfin_tunnel_wireguard: any`
  - `file_picker: ^10.1.2`
  - `mobile_scanner: ^7.0.0`

### ADR Required
- **Yes:** Create `docs/adr/0013-userspace-wireguard-vpn-and-secured-loopback-transport.md` (`Status: Accepted`) documenting:
  1. Embedded userspace `wireguard-go` + `gVisor netstack` via Dart FFI inside `packages/openfin_tunnel_wireguard` (requiring zero `Android VpnService`, zero Apple `NEPacketTunnelProvider` entitlement, zero Windows Admin/Wintun driver, and zero impact on other device apps), with graceful typed fallback (`OPENFIN_WIREGUARD_NATIVE_ENGINE_UNAVAILABLE`) when native binaries are absent on unbuilt developer hosts.
  2. Vault-only secret persistence (`SecureKeyValueStore`) with in-memory UAPI configuration (zero `.conf` files on disk) and mandatory `Noise_IKpsk2` peer handshake verification (`last_handshake_time_sec > 0`) before reporting `Connected`.
  3. Tunnel-internal DNS resolution (`[Interface] DNS` dialed via `netstack` without ISP DNS leakage) and the dual per-mode Server URL credential model (`serverUrl` Web HTTPS URL + optional `vpnServerUrl` + `useSameUrlForVpn`, 100% v1 backward-compatible).
  4. Hardened `127.0.0.1:<ephemeral_port>` loopback capability bridge (`/t/<256-bit-CSPRNG-hex-token>/<origin_slot>/...`, constant-time token verification, strict registered-origin allowlist & cross-origin redirect blocking, chunked HTTP `Range` streaming, HLS `.m3u8` URI rewriting) and its strictly scoped OS transport exception to `ADR-0005` (`127.0.0.1`-only `network_security_config.xml` on Android; `NSAllowsLocalNetworking` on iOS).

---

## 2. Core Contracts (Requests & Results)

### Requests (`BaseRequest` Subclasses in `packages/openfin_core/lib/src/domain/requests/network/`)

1. **`GetNetworkTransportModeRequest`** (`get_network_transport_mode_request.dart`):
   - `actionType`: `ResultActionType.fetch`
   - Reads the persisted `NetworkTransportMode` (`web` or `vpn`) from `LocalKeyValueStore` (with fail-closed vault-presence check on corrupted preference payloads).
2. **`SetNetworkTransportModeRequest`** (`set_network_transport_mode_request.dart`):
   - `actionType`: `ResultActionType.update`
   - Fields: `final NetworkTransportMode mode;`
3. **`GetWireguardProfileRequest`** (`get_wireguard_profile_request.dart`):
   - `actionType`: `ResultActionType.fetch`
   - Reads and schema-validates the encrypted `WireguardTunnelProfile?` from `SecureKeyValueStore`.
4. **`SaveWireguardProfileRequest`** (`save_wireguard_profile_request.dart`):
   - `actionType`: `ResultActionType.update`
   - Fields: `final WireguardTunnelProfile profile;`
   - Pre-write validated via `WireguardProfileValidator` before touching `SecureKeyValueStore`.
5. **`ClearWireguardProfileRequest`** (`clear_wireguard_profile_request.dart`):
   - `actionType`: `ResultActionType.delete`
   - Permanently deletes only `OpenfinSecureStorageKeys.wireguardTunnelProfile` without touching Jellyfin or Seerr credentials.
6. **`ParseWireguardConfigRequest`** (`parse_wireguard_config_request.dart`):
   - `actionType`: `ResultActionType.command`
   - Fields: `final String rawConfigText;`, `final String? suggestedProfileName;`
   - Parses and validates a standard `wg-quick` `.conf` or QR payload in memory.
7. **`ConnectWireguardTunnelRequest`** (`connect_wireguard_tunnel_request.dart`):
   - `actionType`: `ResultActionType.command`
   - Fields: `final WireguardTunnelProfile profile;`, `final Map<VpnOriginSlot, String> allowedOriginsBySlot;`, `final Duration handshakeTimeout;` (default `Duration(seconds: 12)`).
8. **`ReconnectWireguardTunnelRequest`** (`reconnect_wireguard_tunnel_request.dart`):
   - `actionType`: `ResultActionType.command`
   - Fields: `final WireguardTunnelProfile profile;`, `final Map<VpnOriginSlot, String> allowedOriginsBySlot;`, `final Duration handshakeTimeout;` (default `Duration(seconds: 12)`).
9. **`DisconnectWireguardTunnelRequest`** (`disconnect_wireguard_tunnel_request.dart`):
   - `actionType`: `ResultActionType.command`
   - Tears down the active loopback capability bridge, invalidates the 256-bit session token, and stops the userspace WireGuard engine without deleting the stored profile.
10. **`UpdateWireguardAllowedOriginsRequest`** (`update_wireguard_allowed_origins_request.dart`):
    - `actionType`: `ResultActionType.update`
    - Fields: `final Map<VpnOriginSlot, String> allowedOriginsBySlot;`
    - Atomically updates the loopback capability bridge's strict anti-SSRF origin allowlist (`jellyfin` and `seerr` active VPN `scheme://host:port` origins) and returns updated telemetry/wire base URLs.
11. **`GetWireguardTunnelTelemetryRequest`** (`get_wireguard_tunnel_telemetry_request.dart`):
    - `actionType`: `ResultActionType.fetch`
    - Queries live handshake timestamp, RX/TX byte counters, client tunnel IPs, peer endpoint, and redacted loopback bridge status.
12. **`PickWireguardConfigFileRequest`** (`pick_wireguard_config_file_request.dart`):
    - `actionType`: `ResultActionType.fetch`
    - Picks a `.conf` file into memory (`ImportedWireguardConfigPayload`: `rawConfigText`, `suggestedProfileName`) and cleans up any temporary platform picker files.
13. **`ScanWireguardQrCodeRequest`** (`scan_wireguard_qr_code_request.dart`):
    - `actionType`: `ResultActionType.fetch`
    - Opens the platform QR scanner overlay and returns the decoded `.conf` string in memory.

### Service Interfaces & Results (`BaseResult` / `ObjectResult<T>` / `ActionResult` in `openfin_core`)

1. **`NetworkTransportPreferencesService`** (`network_transport_preferences_service.dart`):
   - `getTransportMode(GetNetworkTransportModeRequest request)` → `Future<ObjectResult<NetworkTransportMode>>`
   - `setTransportMode(SetNetworkTransportModeRequest request)` → `Future<ObjectResult<NetworkTransportMode>>`
2. **`WireguardProfileVaultService`** (`wireguard_profile_vault_service.dart`):
   - `getProfile(GetWireguardProfileRequest request)` → `Future<ObjectResult<WireguardTunnelProfile?>>`
   - `saveProfile(SaveWireguardProfileRequest request)` → `Future<ObjectResult<WireguardTunnelProfile>>`
   - `clearProfile(ClearWireguardProfileRequest request)` → `Future<ActionResult>`
3. **`WireguardTunnelService`** (`wireguard_tunnel_service.dart`):
   - `Stream<WireguardTunnelTelemetry> get telemetryStream`
   - `WireguardTunnelTelemetry get currentTelemetry`
   - `parseConfig(ParseWireguardConfigRequest request)` → `Future<ObjectResult<WireguardTunnelProfile>>`
   - `connectTunnel(ConnectWireguardTunnelRequest request)` → `Future<ObjectResult<WireguardTunnelTelemetry>>`
   - `reconnectTunnel(ReconnectWireguardTunnelRequest request)` → `Future<ObjectResult<WireguardTunnelTelemetry>>`
   - `disconnectTunnel(DisconnectWireguardTunnelRequest request)` → `Future<ActionResult>`
   - `updateAllowedOrigins(UpdateWireguardAllowedOriginsRequest request)` → `Future<ObjectResult<WireguardTunnelTelemetry>>`
   - `getTelemetry(GetWireguardTunnelTelemetryRequest request)` → `Future<ObjectResult<WireguardTunnelTelemetry>>`
4. **`WireguardProfileImportService`** (`wireguard_profile_import_service.dart`):
   - `bool get canScanQrCode`
   - `pickConfigurationFile(PickWireguardConfigFileRequest request)` → `Future<ObjectResult<ImportedWireguardConfigPayload>>`
   - `scanQrCode(ScanWireguardQrCodeRequest request)` → `Future<ObjectResult<ImportedWireguardConfigPayload>>`

---

## 3. Exact File & Class Inventory (1 Class Per File)

### 3.1 Governance, Workspace Root & Build Scripts

| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `docs/adr` | `docs/adr/0013-userspace-wireguard-vpn-and-secured-loopback-transport.md` | *(ADR Markdown)* | Records userspace `wireguard-go` + `gVisor netstack` FFI architecture, handshake verification, tunnel DNS isolation, hardened `127.0.0.1` capability bridge exception to `ADR-0005`, and dual-URL vault schema |
| MODIFY | `.agents/rules` | `.agents/rules/architecture.md` | *(Architecture Rule Doc)* | Adds `openfin_tunnel_wireguard` (`openfin_tunnel_*` → `openfin_core` only) to monorepo layout & dependency table and references `ADR-0013` governed VPN/loopback transport boundary |
| MODIFY | `workspace` | `pubspec.yaml` | *(Workspace Manifest)* | Adds `packages/openfin_tunnel_wireguard` to `workspace:` list |
| MODIFY | `tool` | `tool/verify_dependency_boundaries.dart` | `main` | Extends Rule 3 with `packageName.startsWith('openfin_tunnel_')` so `openfin_tunnel_wireguard` may depend only on `openfin_core` and zero `feature_*`/`connector_*`/`player` packages can depend on it |
| CREATE | `tool` | `tool/build_wireguard_native.ps1` | *(PowerShell Build Script)* | Cross-compiles `native/openfin_wg_netstack` into platform shared libraries (`.dll` / Android `.so`) when Go is installed |
| CREATE | `tool` | `tool/build_wireguard_native.sh` | *(POSIX Build Script)* | Cross-compiles `native/openfin_wg_netstack` into `.so` / `.dylib` / `.a` for Linux, macOS, Android NDK, and iOS |

### 3.2 `packages/openfin_core` (Pure Dart)

| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/feature_flag_ids.dart` | `FeatureFlagIds` | Adds `capabilityVpnWireguardEnabled` (`capability.vpn.wireguard.enabled`) and `sectionSettingsNetworkTransportEnabled` (`section.settings.network_transport.enabled`) |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/openfin_storage_keys.dart` | `OpenfinStorageKeys` | Adds `networkTransportMode` (`openfin.network_transport_mode.v1`) |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/openfin_secure_storage_keys.dart` | `OpenfinSecureStorageKeys` | Adds `wireguardTunnelProfile` (`openfin.secure.wireguard_profile.v1`) |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/openfin_route_paths.dart` | `OpenfinRoutePaths` | Adds `settingsIntegrationsTabQueryParameter` (`tab`), `settingsIntegrationsNetworkTabValue` (`network`), and `settingsIntegrationsNetwork` (`/settings/integrations?tab=network`) |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/openfin_error_codes.dart` | `OpenfinErrorCodes` | Adds typed WireGuard config/key/CIDR/MTU/endpoint, handshake timeout, native engine unavailable, tunnel DNS, import/QR, and dual-URL error codes |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/constants/openfin_error_localization_keys.dart` | `OpenfinErrorLocalizationKeys` | Adds matching localization keys for all new WireGuard and dual-URL error codes |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/network_transport_mode.dart` | `NetworkTransportMode` | Enum (`web`, `vpn`) with canonical storage serialization (`storageValue`, `tryFromStorageValue`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/vpn_origin_slot.dart` | `VpnOriginSlot` | Enum (`jellyfin`, `seerr`) naming capability-bridge origin slots (`/t/<token>/<slot>/...`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/wireguard_connection_status.dart` | `WireguardConnectionStatus` | Enum (`unconfigured`, `disconnected`, `connecting`, `reconnecting`, `connected`, `handshakeFailed`, `vaultError`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/ip_cidr_block.dart` | `IpCidrBlock` | Immutable parsed IPv4/IPv6 CIDR network block supporting bitwise `containsAddress(...)` and `isWildcardDefaultRoute` (`0.0.0.0/0`, `::/0`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/ip_cidr_validator.dart` | `IpCidrValidator` | Pure-Dart IPv4 & IPv6 address and CIDR literal parser/validator (`10/8`, `172.16/12`, `192.168/16`, `100.64/10`, `fc00::/7`, `AllowedIPs` membership) without `dart:io` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/curve25519_public_key_deriver.dart` | `Curve25519PublicKeyDeriver` | Pure-Dart RFC 7748 `X25519` basepoint (`9`) scalar multiplication deriving a 32-byte client Curve25519 public key from a 32-byte `PrivateKey` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/wireguard_key_validator.dart` | `WireguardKeyValidator` | Validates canonical 32-byte base64 WireGuard keys and verifies `[Peer] PublicKey` is distinct from `[Interface] PrivateKey` and its derived client public key |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/wireguard_interface_config.dart` | `WireguardInterfaceConfig` | Immutable `[Interface]` model (`privateKey`, `addresses`, `dnsServers`, `mtu` default `1420`) with `<redacted>` `toString()` secret masking |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/wireguard_peer_config.dart` | `WireguardPeerConfig` | Immutable `[Peer]` model (`publicKey`, `presharedKey`, `endpoint`, `allowedIps`, `persistentKeepaliveSeconds`) with `<redacted>` `toString()` PSK masking |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/wireguard_tunnel_profile.dart` | `WireguardTunnelProfile` | Immutable WireGuard profile (`profileName`, `interfaceConfig`, `peerConfig`) with `parsedAllowedIpBlocks` helper and redacted diagnostics |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/wireguard_profile_validator.dart` | `WireguardProfileValidator` | Validates complete `WireguardTunnelProfile` fields (`PrivateKey`, `Address` CIDRs, `DNS`, `MTU` `1280..1500`, distinct `PublicKey`, `PresharedKey`, `Endpoint` `host:port`, `AllowedIPs`, `PersistentKeepalive` `0..65535`) |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/wireguard_tunnel_telemetry.dart` | `WireguardTunnelTelemetry` | Immutable live tunnel state (`status`, `profileName`, `peerEndpoint`, `clientTunnelAddresses`, `lastHandshakeAtUtc`, `rxBytes`, `txBytes`, `loopbackBridgeBaseUrl`, `registeredOriginsBySlot`, `lastError`) redacting bridge tokens in `toString()` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/imported_wireguard_config_payload.dart` | `ImportedWireguardConfigPayload` | In-memory imported `.conf` / QR payload (`rawConfigText`, `suggestedProfileName`) with redacted `toString()` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/network/network_transport_endpoint_resolver.dart` | `NetworkTransportEndpointResolver` | Pure-Dart fail-closed wire URL resolver mapping logical Web/VPN server URLs + `NetworkTransportMode` + `WireguardTunnelTelemetry` into either canonical `https://`, `http://127.0.0.1:<port>/t/<token>/<slot>[/<subpath>]`, or `null` (fail-closed) |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/credentials/openfin_server_url_validator.dart` | `OpenfinServerUrlValidator` | Retains strict `https://` Web validation while adding `tryNormalizeVpnServerUrl`, `tryNormalizeVpnUserInputUrl`, `isVerifiedLoopbackBridgeUrl`, `tryNormalizeWireBaseUrl`, `extractCanonicalOrigin`, and `redactLoopbackBridgeToken` |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/credentials/jellyfin_session_credentials.dart` | `JellyfinSessionCredentials` | Adds backward-compatible `vpnServerUrl` (`String?`) and `useSameUrlForVpn` (`bool`, default `true`) plus `resolveLogicalServerUrl(NetworkTransportMode)` |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/credentials/seerr_session_credentials.dart` | `SeerrSessionCredentials` | Adds backward-compatible `vpnServerUrl` (`String?`) and `useSameUrlForVpn` (`bool`, default `true`) plus `resolveLogicalServerUrl(NetworkTransportMode)` |
| MODIFY | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/models/bootstrap/startup_preferences_snapshot.dart` | `StartupPreferencesSnapshot` | Adds pre-hydrated `networkTransportMode` (default `NetworkTransportMode.web`) and `networkTransportRecoveryError` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/get_network_transport_mode_request.dart` | `GetNetworkTransportModeRequest` | Typed `BaseRequest` for reading persisted `NetworkTransportMode` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/set_network_transport_mode_request.dart` | `SetNetworkTransportModeRequest` | Typed `BaseRequest` for persisting `NetworkTransportMode` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/get_wireguard_profile_request.dart` | `GetWireguardProfileRequest` | Typed `BaseRequest` for reading encrypted `WireguardTunnelProfile` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/save_wireguard_profile_request.dart` | `SaveWireguardProfileRequest` | Typed `BaseRequest` for validating and persisting encrypted `WireguardTunnelProfile` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/clear_wireguard_profile_request.dart` | `ClearWireguardProfileRequest` | Typed `BaseRequest` for deleting encrypted `WireguardTunnelProfile` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/parse_wireguard_config_request.dart` | `ParseWireguardConfigRequest` | Typed `BaseRequest` for parsing `.conf` / QR text into `WireguardTunnelProfile` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/connect_wireguard_tunnel_request.dart` | `ConnectWireguardTunnelRequest` | Typed `BaseRequest` for starting userspace WireGuard, verifying handshake, and arming loopback allowlist |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/reconnect_wireguard_tunnel_request.dart` | `ReconnectWireguardTunnelRequest` | Typed `BaseRequest` for rebinding/re-handshaking the active WireGuard tunnel |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/disconnect_wireguard_tunnel_request.dart` | `DisconnectWireguardTunnelRequest` | Typed `BaseRequest` for tearing down the active WireGuard tunnel and loopback bridge |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/update_wireguard_allowed_origins_request.dart` | `UpdateWireguardAllowedOriginsRequest` | Typed `BaseRequest` for updating the loopback bridge's registered `jellyfin`/`seerr` origin allowlist |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/get_wireguard_tunnel_telemetry_request.dart` | `GetWireguardTunnelTelemetryRequest` | Typed `BaseRequest` for querying live tunnel telemetry |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/pick_wireguard_config_file_request.dart` | `PickWireguardConfigFileRequest` | Typed `BaseRequest` for in-memory `.conf` file picking |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/requests/network/scan_wireguard_qr_code_request.dart` | `ScanWireguardQrCodeRequest` | Typed `BaseRequest` for mobile WireGuard QR code scanning |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/services/network/network_transport_preferences_service.dart` | `NetworkTransportPreferencesService` | Pure-Dart service contract persisting `NetworkTransportMode` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/services/network/wireguard_profile_vault_service.dart` | `WireguardProfileVaultService` | Pure-Dart service contract managing encrypted `WireguardTunnelProfile` storage in `SecureKeyValueStore` |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/services/network/wireguard_tunnel_service.dart` | `WireguardTunnelService` | Pure-Dart service contract controlling userspace WireGuard tunnel lifecycle, `.conf` parsing, allowlist updates, and telemetry |
| CREATE | `openfin_core/domain` | `packages/openfin_core/lib/src/domain/services/network/wireguard_profile_import_service.dart` | `WireguardProfileImportService` | Pure-Dart platform abstraction for `.conf` file import and camera QR scanning |
| MODIFY | `openfin_core/data` | `packages/openfin_core/lib/src/data/mappers/jellyfin_session_credentials_mapper.dart` | `JellyfinSessionCredentialsMapper` | Encodes/decodes `useSameUrlForVpn` & `vpnServerUrl` with 100% v1 JSON backward compatibility and pure-VPN-only support |
| MODIFY | `openfin_core/data` | `packages/openfin_core/lib/src/data/mappers/seerr_session_credentials_mapper.dart` | `SeerrSessionCredentialsMapper` | Encodes/decodes `useSameUrlForVpn` & `vpnServerUrl` with 100% v1 JSON backward compatibility and pure-VPN-only support |
| CREATE | `openfin_core/data` | `packages/openfin_core/lib/src/data/mappers/wireguard_tunnel_profile_mapper.dart` | `WireguardTunnelProfileMapper` | Validates, JSON-encodes, and schema-decodes encrypted `WireguardTunnelProfile` vault records with secret-redacted `FormatException` handling |
| CREATE | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/network/persistent_network_transport_preferences_service.dart` | `PersistentNetworkTransportPreferencesService` | Persists `NetworkTransportMode` in `LocalKeyValueStore`, failing closed to `NetworkTransportMode.vpn` if storage is corrupted while an encrypted WireGuard profile exists in `SecureKeyValueStore` |
| CREATE | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/network/encrypted_wireguard_profile_vault_service.dart` | `EncryptedWireguardProfileVaultService` | `SecureKeyValueStore`-backed implementation of `WireguardProfileVaultService` with atomic pre-write validation and zero cleartext fallback |
| CREATE | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/network/unsupported_wireguard_tunnel_service.dart` | `UnsupportedWireguardTunnelService` | Default fail-closed `WireguardTunnelService` fallback used in Web builds or unconfigured test scopes |
| CREATE | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/network/unsupported_wireguard_profile_import_service.dart` | `UnsupportedWireguardProfileImportService` | Default no-op/unsupported `WireguardProfileImportService` (`canScanQrCode: false`) |
| MODIFY | `openfin_core/data` | `packages/openfin_core/lib/src/data/services/bootstrap/local_startup_preferences_hydration_service.dart` | `LocalStartupPreferencesHydrationService` | Hydrates `NetworkTransportPreferencesService` in parallel before Frame 1 so the VPN fail-closed gate is armed prior to `runApp` |
| MODIFY | `openfin_core` | `packages/openfin_core/lib/openfin_core.dart` | *(Public Barrel)* | Exports new network models, requests, services, and data implementations (keeping internal mappers private) |
| MODIFY | `openfin_core` | `packages/openfin_core/README.md` | *(Package README)* | Documents network transport contracts, WireGuard vault service, and dual-URL model |

### 3.3 `packages/openfin_tunnel_wireguard` (New Isolated Package)

| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_tunnel_wireguard` | `packages/openfin_tunnel_wireguard/pubspec.yaml` | *(Package Manifest)* | Pure-Dart package depending strictly on `openfin_core`, `ffi: ^2.1.3`, and `meta` |
| CREATE | `openfin_tunnel_wireguard` | `packages/openfin_tunnel_wireguard/README.md` | *(Package README)* | Documents isolated userspace `wireguard-go` + `gVisor netstack` engine, loopback capability bridge, and allowed dependencies |
| CREATE | `openfin_tunnel_wireguard` | `packages/openfin_tunnel_wireguard/lib/openfin_tunnel_wireguard.dart` | *(Public Barrel)* | Exports `UserspaceWireguardTunnelService`, `WireguardNativeEngine`, `FfiWireguardNativeEngine`, `WireguardEngineStatsSnapshot`, `WireguardHttpProxyRequest`, `WireguardHttpProxyResponse`, `LoopbackOriginTarget`, `WireguardQuickConfigParser`, and `WireguardUapiConfigBuilder` |
| CREATE | `openfin_tunnel_wireguard/native` | `packages/openfin_tunnel_wireguard/native/openfin_wg_netstack/go.mod` | *(Go Module Manifest)* | Declares `golang.zx2c4.com/wireguard` and `gvisor.dev/gvisor` userspace netstack dependencies |
| CREATE | `openfin_tunnel_wireguard/native` | `packages/openfin_tunnel_wireguard/native/openfin_wg_netstack/main.go` | *(C-Shared Go Library)* | Embeds `wireguard-go` + `gVisor netstack`, configures keys via in-memory UAPI `IpcSet`, verifies real `Noise_IKpsk2` handshake (`last_handshake_time_sec > 0`), resolves internal DNS via `[Interface] DNS` inside `netstack`, and streams chunked HTTP requests over `tnet.DialContext` |
| CREATE | `openfin_tunnel_wireguard/domain` | `packages/openfin_tunnel_wireguard/lib/src/domain/loopback_origin_target.dart` | `LoopbackOriginTarget` | Immutable allowlisted upstream server origin (`slot`, `scheme`, `host`, `port`, `canonicalOrigin`) |
| CREATE | `openfin_tunnel_wireguard/domain` | `packages/openfin_tunnel_wireguard/lib/src/domain/wireguard_engine_stats_snapshot.dart` | `WireguardEngineStatsSnapshot` | Immutable snapshot from native `IpcGet` (`lastHandshakeEpochSeconds`, `rxBytes`, `txBytes`) |
| CREATE | `openfin_tunnel_wireguard/domain` | `packages/openfin_tunnel_wireguard/lib/src/domain/wireguard_http_proxy_request.dart` | `WireguardHttpProxyRequest` | Immutable HTTP request descriptor (`method`, `targetUri`, `headers`, `bodyBytes`, `followSameOriginRedirects: false`) forwarded into `netstack` |
| CREATE | `openfin_tunnel_wireguard/domain` | `packages/openfin_tunnel_wireguard/lib/src/domain/wireguard_http_proxy_response.dart` | `WireguardHttpProxyResponse` | Streamed HTTP response (`statusCode`, `headers`, `Stream<List<int>> bodyStream`) supporting zero-full-RAM-buffering multi-GB video `Range` playback |
| CREATE | `openfin_tunnel_wireguard/domain` | `packages/openfin_tunnel_wireguard/lib/src/domain/wireguard_native_engine.dart` | `WireguardNativeEngine` | Abstract interface decoupling `UserspaceWireguardTunnelService` & `LoopbackCapabilityBridgeServer` from C FFI so unit/widget tests run deterministically with fake engines and real loopback sockets |
| CREATE | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/config/wireguard_quick_config_parser.dart` | `WireguardQuickConfigParser` | Parses standard `wg-quick` `.conf` / QR text (`[Interface]`, `[Peer]`, strips `#` comments, safely ignores `PostUp`/`PostDown`/`PreUp`/`PreDown`/`SaveConfig`/`Table`) into validated `WireguardTunnelProfile` |
| CREATE | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/config/wireguard_uapi_config_builder.dart` | `WireguardUapiConfigBuilder` | Converts `WireguardTunnelProfile` base64 keys into lowercase hex WireGuard UAPI `IpcSet` lines entirely in memory |
| CREATE | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/bridge/constant_time_token_comparator.dart` | `ConstantTimeTokenComparator` | Constant-time bitwise XOR string/byte comparator verifying 256-bit capability tokens without timing side channels |
| CREATE | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/bridge/hls_playlist_loopback_rewriter.dart` | `HlsPlaylistLoopbackRewriter` | Rewrites root-relative (`/Videos/...`) and same-origin absolute URLs inside HLS `.m3u8` master/media playlists (including `#EXT-X-KEY` / `#EXT-X-MAP` / `#EXT-X-MEDIA` `URI="..."`) into `/t/<token>/<slot>/...` while blocking cross-origin SSRF URIs |
| CREATE | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/bridge/loopback_capability_bridge_server.dart` | `LoopbackCapabilityBridgeServer` | Binds `HttpServer.bind(InternetAddress.loopbackIPv4, 0)`, generates a 256-bit `Random.secure()` hex capability token, enforces constant-time token check + strict registered-origin allowlist + cross-origin `3xx` redirect blocking (`403`), rewrites `.m3u8` playlists, and streams HTTP `Range` responses |
| CREATE | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/ffi/ffi_wireguard_library_loader.dart` | `FfiWireguardLibraryLoader` | Resolves platform shared library names (`openfin_wg_netstack.dll`, `libopenfin_wg_netstack.so`, `libopenfin_wg_netstack.dylib`, or process symbols on iOS) and safely catches missing binaries without crashing |
| CREATE | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/ffi/ffi_wireguard_native_bindings.dart` | `FfiWireguardNativeBindings` | Typed `dart:ffi` function lookups for `openfin_wg_start`, `openfin_wg_stop`, `openfin_wg_get_stats`, `openfin_wg_http_open`, `openfin_wg_http_read_chunk`, `openfin_wg_http_close`, and `openfin_wg_free_string` |
| CREATE | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/ffi/ffi_wireguard_native_engine.dart` | `FfiWireguardNativeEngine` | Production `WireguardNativeEngine` bridging Dart to `openfin_wg_netstack` via chunked 64 KiB FFI streaming and surfacing typed `OPENFIN_WIREGUARD_NATIVE_ENGINE_UNAVAILABLE` errors when native binaries are absent |
| CREATE | `openfin_tunnel_wireguard/data` | `packages/openfin_tunnel_wireguard/lib/src/data/services/userspace_wireguard_tunnel_service.dart` | `UserspaceWireguardTunnelService` | Concrete `WireguardTunnelService` coordinating `WireguardNativeEngine`, handshake verification (`lastHandshakeEpochSeconds > 0`), `LoopbackCapabilityBridgeServer`, origin allowlist updates, token rotation on disconnect/reconnect, and reactive `telemetryStream` emissions |

### 3.4 `packages/openfin_design_system`

| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/controls/glass_action_tile_widget.dart` | `GlassActionTileWidget` | Domain-agnostic, zero-blur (`>= 48dp`) interactive Glass tile with leading icon badge, title, subtitle, optional trailing chevron, and disabled state (reused across the 4 WireGuard setup actions) |
| CREATE | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/feedback/glass_status_action_banner_widget.dart` | `GlassStatusActionBannerWidget` | Domain-agnostic, zero-blur compact Glass contextual status banner pairing a semantic `GlassStatusTone`, leading icon, title/status summary, and optional one-tap trailing action button |
| MODIFY | `openfin_design_system/components` | `packages/openfin_design_system/lib/src/components/controls/glass_text_field_widget.dart` | `GlassTextFieldWidget` | Adds optional `minLines` and `maxLines` (`default: 1`, enforced `1` when `obscureText: true`) for multiline Glass inputs |
| MODIFY | `openfin_design_system` | `packages/openfin_design_system/lib/openfin_design_system.dart` | *(Public Barrel)* | Exports `GlassActionTileWidget` and `GlassStatusActionBannerWidget` |
| MODIFY | `openfin_design_system` | `packages/openfin_design_system/README.md` | *(Package README)* | Documents `GlassActionTileWidget` and `GlassStatusActionBannerWidget` |

### 3.5 `packages/openfin_connector_jellyfin`, `packages/openfin_connector_seerr` & `packages/openfin_player`

| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/client/jellyfin_dio_client_factory.dart` | `JellyfinDioClientFactory` | Validates `canonicalServerUrl` via `OpenfinServerUrlValidator.tryNormalizeWireBaseUrl` (accepting `https://` and verified `127.0.0.1` capability-bridge URLs while rejecting arbitrary `http://`) |
| MODIFY | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_connection_service.dart` | `DioJellyfinConnectionService` | Uses `tryNormalizeWireBaseUrl` (plus `tryNormalizeUserInputUrl` fallback for direct user-typed HTTPS URLs) across `probeServer`, `authenticate`, `validateSession`, and `logout` |
| MODIFY | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_movies_service.dart` | `DioJellyfinMoviesService` | Validates `request.serverUrl` via `tryNormalizeWireBaseUrl` so API calls and `JellyfinImageUrlBuilder` poster URLs route through the loopback capability bridge in VPN mode |
| MODIFY | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_series_service.dart` | `DioJellyfinSeriesService` | Validates `request.serverUrl` via `tryNormalizeWireBaseUrl` |
| MODIFY | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_media_detail_service.dart` | `DioJellyfinMediaDetailService` | Validates `request.serverUrl` via `tryNormalizeWireBaseUrl` so detail, season, episode still, cross-link, and `LocalTrailers` stream URLs route through the loopback capability bridge |
| MODIFY | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_playback_service.dart` | `DioJellyfinPlaybackService` | Validates `request.serverUrl` via `tryNormalizeWireBaseUrl` |
| MODIFY | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_recommendation_seed_service.dart` | `DioJellyfinRecommendationSeedService` | Validates `request.serverUrl` via `tryNormalizeWireBaseUrl` |
| MODIFY | `openfin_connector_jellyfin/data` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_playback_info_mapper.dart` | `JellyfinPlaybackInfoMapper` | Updates `resolveSubpathSafeUrl` and `_appendApiKeyIfMissing` so HLS `TranscodingUrl` and external subtitle `DeliveryUrl` preserve `/t/<token>/jellyfin[/<subpath>]` without duplicating reverse-proxy subpaths |
| MODIFY | `openfin_connector_jellyfin` | `packages/openfin_connector_jellyfin/README.md` | *(Package README)* | Documents verified wire-base-URL validation invariant |
| MODIFY | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/client/seerr_dio_client_factory.dart` | `SeerrDioClientFactory` | Validates `canonicalServerUrl` via `OpenfinServerUrlValidator.tryNormalizeWireBaseUrl` |
| MODIFY | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/services/dio_seerr_connection_service.dart` | `DioSeerrConnectionService` | Validates wire base URLs via `tryNormalizeWireBaseUrl` across `probeServer`, `authenticate`, `validateSession`, and `logout` |
| MODIFY | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/services/dio_seerr_catalogue_service.dart` | `DioSeerrCatalogueService` | Validates wire base URLs via `tryNormalizeWireBaseUrl` and forwards `canonicalServerUrl` to mappers for self-hosted Seerr `/imageproxy/` artwork |
| MODIFY | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/services/dio_seerr_media_detail_service.dart` | `DioSeerrMediaDetailService` | Validates wire base URLs via `tryNormalizeWireBaseUrl` and forwards `canonicalServerUrl` for self-hosted Seerr `/imageproxy/` artwork |
| MODIFY | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/mappers/seerr_catalogue_item_mapper.dart` | `SeerrCatalogueItemMapper` | Resolves self-hosted Seerr `/imageproxy/...` and `/avatarproxy/...` paths against `canonicalServerUrl` (routing through the loopback capability bridge in VPN mode) while keeping standard `/path.jpg` on TMDB HTTPS CDN |
| MODIFY | `openfin_connector_seerr/data` | `packages/openfin_connector_seerr/lib/src/data/mappers/seerr_media_detail_mapper.dart` | `SeerrMediaDetailMapper` | Forwards optional `canonicalServerUrl` to `SeerrCatalogueItemMapper` image normalization for self-hosted Seerr `/imageproxy/` posters/backdrops |
| MODIFY | `openfin_connector_seerr` | `packages/openfin_connector_seerr/README.md` | *(Package README)* | Documents verified wire-base-URL validation and self-hosted image-proxy routing |
| MODIFY | `openfin_player/data` | `packages/openfin_player/lib/src/data/direct_trailer_stream_resolver_service.dart` | `DirectTrailerStreamResolverService` | Accepts verified loopback capability-bridge URLs (`OpenfinServerUrlValidator.isVerifiedLoopbackBridgeUrl`) in addition to `https://` for `jellyfinLocal` trailers |
| MODIFY | `openfin_player/data` | `packages/openfin_player/lib/src/data/media_kit_player_engine.dart` | `MediaKitPlayerEngine` | Extends `sanitizeDiagnosticMessage` to redact `/t/<64-hex-token>/` bridge tokens as `/t/<redacted-bridge-token>/` in `libmpv` error logs |
| MODIFY | `openfin_player` | `packages/openfin_player/README.md` | *(Package README)* | Documents loopback capability-bridge stream support and token redaction |

### 3.6 `packages/features/feature_settings`

| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `feature_settings/module` | `packages/features/feature_settings/lib/src/module/settings_module_manifest.dart` | `SettingsModuleManifest` | Registers `capability.vpn.wireguard.enabled`, `section.settings.network_transport.enabled`, and `OpenfinSectionDescriptor` `networkTransportIntegrationSectionId` (`UiSlotIds.settingsIntegrations`, `priority: 5`) |
| CREATE | `feature_settings/domain` | `packages/features/feature_settings/lib/src/domain/models/wireguard_byte_count_formatter.dart` | `WireguardByteCountFormatter` | Formats raw RX/TX integer byte counters into readable `B` / `KiB` / `MiB` / `GiB` telemetry strings |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/state/network_transport_view_state.dart` | `NetworkTransportViewState` | Immutable state holding `persistedMode`, `effectiveMode`, `isWireguardCapabilityEnabled`, `storedProfile`, `telemetry`, `isActionInFlight`, `isEditingProfile`, `lastError`, and fail-closed helpers (`isTunnelConnected`, `isFailClosedGateBlocking`, `resolveWireBaseUrl(...)`) |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/state/wireguard_status_badge_descriptor.dart` | `WireguardStatusBadgeDescriptor` | Immutable badge descriptor (`label`, `summaryText`, `tone`, `icon`) for transport status badges and banners |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/state/jellyfin_connection_view_state.dart` | `JellyfinConnectionViewState` | Adds computed helper `isMissingServerUrlForMode(NetworkTransportMode)` and active wire/display URL resolution helpers |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/state/seerr_connection_view_state.dart` | `SeerrConnectionViewState` | Adds computed helper `isMissingServerUrlForMode(NetworkTransportMode)` and active wire/display URL resolution helpers |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/providers/integrations/network_transport_preferences_service_provider.dart` | `networkTransportPreferencesServiceProvider` | Riverpod provider supplying `NetworkTransportPreferencesService` |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/providers/integrations/wireguard_profile_vault_service_provider.dart` | `wireguardProfileVaultServiceProvider` | Riverpod provider supplying `WireguardProfileVaultService` |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/providers/integrations/wireguard_tunnel_service_provider.dart` | `wireguardTunnelServiceProvider` | Riverpod provider supplying `WireguardTunnelService` (defaults to `UnsupportedWireguardTunnelService`) |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/providers/integrations/wireguard_profile_import_service_provider.dart` | `wireguardProfileImportServiceProvider` | Riverpod provider supplying `WireguardProfileImportService` (defaults to `UnsupportedWireguardProfileImportService`) |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/providers/integrations/network_transport_notifier.dart` | `NetworkTransportNotifier` | Orchestrates pre-Frame-1 transport hydration, `Web ↔ VPN` mode switching, `.conf` file/paste/QR/manual profile save & partial key-preserving edit, handshake-verified connect/reconnect/disconnect/delete, live telemetry polling, app-resume reconnection, and `capability.vpn.wireguard.enabled` hot-toggle teardown/resume |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/providers/integrations/jellyfin_connection_notifier.dart` | `JellyfinConnectionNotifier` | Enforces fail-closed VPN gating before `restoreSession`/`testConnection`/`connect`/`logout`, supports dual Web/VPN URL inputs + `updateServerEndpoints`, registers `VpnOriginSlot.jellyfin` on the loopback bridge, and re-validates automatically when transport mode or VPN connection changes |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/providers/integrations/seerr_connection_notifier.dart` | `SeerrConnectionNotifier` | Enforces fail-closed VPN gating before `restoreSession`/`testConnection`/`connect`/`logout`, supports dual Web/VPN URL inputs + `updateServerEndpoints`, registers `VpnOriginSlot.seerr` on the loopback bridge, and re-validates automatically when transport mode or VPN connection changes |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/network/wireguard_status_badge_resolver.dart` | `WireguardStatusBadgeResolver` | Maps `NetworkTransportViewState` to localized `WireguardStatusBadgeDescriptor` |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/network/integration_active_transport_banner_widget.dart` | `IntegrationActiveTransportBannerWidget` | Reusable contextual active-transport banner mounted at the top of `Jellyfin` and `Seerr` tabs with live status and one-tap jump to `Network & VPN` |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/network/dual_server_url_fields_widget.dart` | `DualServerUrlFieldsWidget` | Reusable dual-URL form control (`"Use same URL as Web mode"` `GlassSwitchTileWidget` + Web `https://` URL field + private/HTTPS VPN URL field) shared by Jellyfin, Seerr, and endpoint edit dialogs |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/network/server_endpoint_edit_dialog_widget.dart` | `ServerEndpointEditDialogWidget` | Passwordless Glass dialog allowing connected Jellyfin/Seerr sessions to edit dual Web/VPN server URLs non-destructively |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/network/wireguard_setup_methods_grid_widget.dart` | `WireguardSetupMethodsGridWidget` | Renders the 4 WireGuard setup action tiles (`.conf` file import, `.conf` text paste, optional camera QR scan, and manual form entry) |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/network/wireguard_paste_config_dialog_widget.dart` | `WireguardPasteConfigDialogWidget` | Multiline `.conf` paste Glass dialog with clipboard paste helper, validation feedback, and immediate memory buffer wipe on close |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/network/wireguard_profile_form_widget.dart` | `WireguardProfileFormWidget` | Structured `[Interface]` & `[Peer]` Glass form with obscured `PrivateKey`/`PresharedKey` inputs and masked vault-secret preservation during **Edit Profile** |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/network/wireguard_tunnel_summary_widget.dart` | `WireguardTunnelSummaryWidget` | Connected/configured WireGuard telemetry card showing Profile Name, Peer Endpoint, Client Tunnel IP(s), Last Handshake, RX/TX counters, and Reconnect/Test, Edit, Disconnect, & confirmed Delete Profile actions |
| CREATE | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/network/network_transport_integration_section_widget.dart` | `NetworkTransportIntegrationSectionWidget` | Level-2 Settings section (`priority: 5`) for **Tab #1: Network & VPN** (`Réseau & VPN`) |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/pages/settings_module_page.dart` | `SettingsModulePage` | Accepts optional `initialIntegrationTab` (for `/settings/integrations?tab=network`) and forwards it to `SettingsCategoryDetailPaneWidget` |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/navigation/settings_category_detail_pane_widget.dart` | `SettingsCategoryDetailPaneWidget` | Forwards `initialIntegrationTab` to `SettingsIntegrationsDetailView` |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/settings_integrations_detail_view.dart` | `SettingsIntegrationsDetailView` | Mounts **Network & VPN** at `priority: 5` (Tab #1), honors `initialIntegrationTab: 'network'`, and passes `onNavigateToNetworkTab` into `Jellyfin` and `Seerr` sections |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/jellyfin_integration_section_widget.dart` | `JellyfinIntegrationSectionWidget` | Renders `IntegrationActiveTransportBannerWidget` at top, missing-mode-URL prompt when switching modes on a single-mode server, and **Edit Server URLs** action |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/jellyfin_connection_form_widget.dart` | `JellyfinConnectionFormWidget` | Integrates `DualServerUrlFieldsWidget` and mode-aware URL validation |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/jellyfin_connected_summary_widget.dart` | `JellyfinConnectedSummaryWidget` | Displays active mode endpoint URL, secondary configured Web/VPN URL summary, and **Edit Server URLs** button |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/seerr_integration_section_widget.dart` | `SeerrIntegrationSectionWidget` | Renders `IntegrationActiveTransportBannerWidget` at top, missing-mode-URL prompt when switching modes on a single-mode server, and **Edit Server URLs** action |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/seerr_connection_form_widget.dart` | `SeerrConnectionFormWidget` | Integrates `DualServerUrlFieldsWidget` and mode-aware URL validation |
| MODIFY | `feature_settings/presentation` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/seerr_connected_summary_widget.dart` | `SeerrConnectedSummaryWidget` | Displays active mode endpoint URL, secondary configured Web/VPN URL summary, and **Edit Server URLs** button |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/settings_error_message_resolver.dart` | `SettingsErrorMessageResolver` | Maps all new WireGuard, import/QR, handshake timeout, tunnel DNS, and dual-URL `OpenfinErrorLocalizationKeys` |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/app_en.arb` | *(EN ARB Bundle)* | English translations for Network & VPN tab, flags, 4 setup modes, telemetry, dual URLs, and diagnostics |
| MODIFY | `feature_settings/l10n` | `packages/features/feature_settings/lib/src/l10n/app_fr.arb` | *(FR ARB Bundle)* | French translations for Network & VPN tab, flags, 4 setup modes, telemetry, dual URLs, and diagnostics |
| MODIFY | `feature_settings` | `packages/features/feature_settings/lib/feature_settings.dart` | *(Public Barrel)* | Exports `NetworkTransportNotifier`, `NetworkTransportViewState`, network service providers, and `NetworkTransportIntegrationSectionWidget` |
| MODIFY | `feature_settings` | `packages/features/feature_settings/README.md` | *(Package README)* | Documents `Network & VPN` section, new flags, and dual-URL integration |

### 3.7 `packages/features/feature_library`, `feature_catalogue` & `feature_player`

| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `feature_library/presentation` | `packages/features/feature_library/lib/src/presentation/providers/library_jellyfin_session_state.dart` | `LibraryJellyfinSessionState` | Adds optional `isVpnSetupRequired`, `isVpnDisconnected`, and `isMissingActiveModeUrl` booleans (default `false`) so Library distinguishes unconfigured Jellyfin from fail-closed VPN gating |
| MODIFY | `feature_library/presentation` | `packages/features/feature_library/lib/src/presentation/pages/library_module_page.dart` | `LibraryModulePage` | Passes VPN / missing-mode-URL flags from `LibraryJellyfinSessionState` into `LibraryConnectionRecoveryWidget` |
| MODIFY | `feature_library/presentation` | `packages/features/feature_library/lib/src/presentation/widgets/recovery/library_connection_recovery_widget.dart` | `LibraryConnectionRecoveryWidget` | Displays localized `VPN Setup Required` / `VPN Disconnected` / `Server URL Required for Active Mode` recovery state with `Open Network & VPN Settings` CTA when gated |
| MODIFY | `feature_library/l10n` | `packages/features/feature_library/lib/src/l10n/app_en.arb` | *(EN ARB Bundle)* | English VPN & mode-URL recovery strings for Library |
| MODIFY | `feature_library/l10n` | `packages/features/feature_library/lib/src/l10n/app_fr.arb` | *(FR ARB Bundle)* | French VPN & mode-URL recovery strings for Library |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/providers/catalogue_seerr_session_state.dart` | `CatalogueSeerrSessionState` | Adds optional `isVpnSetupRequired`, `isVpnDisconnected`, and `isMissingActiveModeUrl` booleans (default `false`) |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/pages/catalogue_module_page.dart` | `CatalogueModulePage` | Passes VPN / missing-mode-URL flags from `CatalogueSeerrSessionState` into `CatalogueConnectionRecoveryWidget` |
| MODIFY | `feature_catalogue/presentation` | `packages/features/feature_catalogue/lib/src/presentation/widgets/recovery/catalogue_connection_recovery_widget.dart` | `CatalogueConnectionRecoveryWidget` | Displays localized `VPN Setup Required` / `VPN Disconnected` / `Server URL Required for Active Mode` recovery state with `Open Network & VPN Settings` CTA when gated |
| MODIFY | `feature_catalogue/l10n` | `packages/features/feature_catalogue/lib/src/l10n/app_en.arb` | *(EN ARB Bundle)* | English VPN & mode-URL recovery strings for Catalogue |
| MODIFY | `feature_catalogue/l10n` | `packages/features/feature_catalogue/lib/src/l10n/app_fr.arb` | *(FR ARB Bundle)* | French VPN & mode-URL recovery strings for Catalogue |
| MODIFY | `feature_player/domain` | `packages/features/feature_player/lib/src/domain/player_launch_backdrop_url_builder.dart` | `PlayerLaunchBackdropUrlBuilder` | Uses `OpenfinServerUrlValidator.tryNormalizeWireBaseUrl` so launch backdrop images load through the loopback capability bridge in VPN mode |
| MODIFY | `feature_player/domain` | `packages/features/feature_player/lib/src/domain/player_feature_flags_state.dart` | `PlayerFeatureFlagsState` | Adds `isVpnTransportActive` (`bool`, default `false`) |
| MODIFY | `feature_player/domain` | `packages/features/feature_player/lib/src/domain/player_transient_notice_kind.dart` | `PlayerTransientNoticeKind` | Adds `castUnavailableInVpnMode` and `castDisconnectedForVpnMode` |
| MODIFY | `feature_player/presentation` | `packages/features/feature_player/lib/src/presentation/state/player_session_view_state.dart` | `PlayerSessionViewState` | Adds `isVpnTransportActive` (`bool`, default `false`) |
| MODIFY | `feature_player/presentation` | `packages/features/feature_player/lib/src/presentation/providers/player_session_notifier.dart` | `PlayerSessionNotifier` | Blocks Chromecast/AirPlay discovery & handoff when `isVpnTransportActive` (showing `castUnavailableInVpnMode` Glass notice) and cleanly disconnects any active Cast session on `Web → VPN` transition (`castDisconnectedForVpnMode`, resuming locally at `T_remote`) |
| MODIFY | `feature_player/presentation` | `packages/features/feature_player/lib/src/presentation/mappers/player_hud_contract_mapper.dart` | `PlayerHudContractMapper` | Maps `castUnavailableInVpnMode` and `castDisconnectedForVpnMode` to localized HUD transient notice copy |
| MODIFY | `feature_player/l10n` | `packages/features/feature_player/lib/src/l10n/app_en.arb` | *(EN ARB Bundle)* | English localized Cast-unavailable-in-VPN notices |
| MODIFY | `feature_player/l10n` | `packages/features/feature_player/lib/src/l10n/app_fr.arb` | *(FR ARB Bundle)* | French localized Cast-unavailable-in-VPN notices |

### 3.8 `apps/openfin_mobile` (Composition Shell & Platform Manifests)

| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `openfin_mobile` | `apps/openfin_mobile/pubspec.yaml` | *(App Manifest)* | Adds `openfin_tunnel_wireguard`, `file_picker`, and `mobile_scanner` dependencies |
| CREATE | `openfin_mobile/data` | `apps/openfin_mobile/lib/src/data/mobile_wireguard_profile_import_service.dart` | `MobileWireguardProfileImportService` | Implements `WireguardProfileImportService` (`file_picker` in-memory `.conf` read + temp file cleanup, `canScanQrCode`, and `WireguardQrScannerDialogWidget` presentation) |
| CREATE | `openfin_mobile/presentation` | `apps/openfin_mobile/lib/src/presentation/widgets/wireguard_qr_scanner_dialog_widget.dart` | `WireguardQrScannerDialogWidget` | Full-screen Glass QR scanner overlay wrapping `mobile_scanner` with framing reticle, localized instructions, camera permission denied notice, and close button |
| MODIFY | `openfin_mobile/app` | `apps/openfin_mobile/lib/src/app/openfin_mobile_bootstrap.dart` | `OpenfinMobileBootstrap` | Pre-hydrates `PersistentNetworkTransportPreferencesService`, injects `UserspaceWireguardTunnelService`, `EncryptedWireguardProfileVaultService`, and `MobileWireguardProfileImportService`, resolves fail-closed wire URLs for `libraryJellyfinSessionProvider`, `playerJellyfinSessionProvider`, `catalogueSeerrSessionProvider`, and cross-link/seed providers, and passes `isVpnTransportActive` into `playerFeatureFlagsProvider` |
| MODIFY | `openfin_mobile/app` | `apps/openfin_mobile/lib/src/app/openfin_mobile_app.dart` | `OpenfinMobileApp` | Observes `AppLifecycleState.resumed` to trigger `networkTransportProvider.notifier.handleAppResumed()` and wires root navigator access for `MobileWireguardProfileImportService` |
| MODIFY | `openfin_mobile/navigation` | `apps/openfin_mobile/lib/src/navigation/openfin_mobile_router_provider.dart` | `openfinMobileRouterProvider` | Passes `?tab=` query parameter (`initialIntegrationTab`) into `SettingsModulePage` and routes content recovery `onOpenIntegrations` callbacks to `/settings/integrations?tab=network` whenever VPN mode is active and not connected |
| MODIFY | `openfin_mobile/l10n` | `apps/openfin_mobile/lib/src/l10n/app_en.arb` | *(EN ARB Bundle)* | English QR scanner overlay title, instructions, camera permission notice, and cancel button |
| MODIFY | `openfin_mobile/l10n` | `apps/openfin_mobile/lib/src/l10n/app_fr.arb` | *(FR ARB Bundle)* | French QR scanner overlay title, instructions, camera permission notice, and cancel button |
| CREATE | `openfin_mobile/android` | `apps/openfin_mobile/android/app/src/main/res/xml/network_security_config.xml` | *(Android Network Security XML)* | Keeps `<base-config cleartextTrafficPermitted="false" />` globally while permitting cleartext strictly for `<domain includeSubdomains="false">127.0.0.1</domain>` |
| MODIFY | `openfin_mobile/android` | `apps/openfin_mobile/android/app/src/main/AndroidManifest.xml` | *(Android Manifest)* | Adds `CAMERA` permission, `<uses-feature android:name="android.hardware.camera" android:required="false" />` (+ optional `autofocus`), and `android:networkSecurityConfig="@xml/network_security_config"` |
| MODIFY | `openfin_mobile/ios` | `apps/openfin_mobile/ios/Runner/Info.plist` | *(iOS Info.plist)* | Adds `NSCameraUsageDescription` and `NSAppTransportSecurity` (`NSAllowsArbitraryLoads: false`, `NSAllowsLocalNetworking: true`) |
| MODIFY | `openfin_mobile` | `apps/openfin_mobile/README.md` | *(App README)* | Documents WireGuard composition wiring, QR import adapter, and loopback OS security policy |

---

## 4. Plugins, Feature Flags & UI Slots

### Registered Feature Flags (in `SettingsModuleManifest`)
1. **`FeatureFlagIds.capabilityVpnWireguardEnabled`** (`capability.vpn.wireguard.enabled`):
   - `scope`: `FeatureFlagScope.capability`
   - `lifecycle`: `FeatureFlagLifecycle.permanent`
   - `defaultEnabled`: `true` *(native targets: Mobile, TV, Desktop; `false` when compiled on `openfin_web`)*
   - `dependsOnFlags`: `[]`
   - `titleKey` / `descriptionKey`: `flagCapabilityVpnWireguardTitle` / `flagCapabilityVpnWireguardDescription`
   - **Live Hot-Toggle (`ON → OFF`)**: `NetworkTransportNotifier` listens reactively to `featureFlagsProvider`. Disabling `capability.vpn.wireguard.enabled` immediately disconnects any active userspace WireGuard tunnel and `127.0.0.1` loopback capability bridge, invalidates the active 256-bit session token, forces `effectiveMode` to `NetworkTransportMode.web` (preserving the encrypted WireGuard profile and dual VPN server URLs untouched in `SecureKeyValueStore`), cascades `OFF` to `section.settings.network_transport.enabled`, switches Jellyfin & Seerr to their Web Mode URLs, and lifts VPN Cast restrictions.
   - **Live Hot-Toggle (`OFF → ON`)**: Restores WireGuard capability, reveals Tab #1 **Network & VPN**, and resumes the user's persisted `NetworkTransportMode` (auto-connecting and verifying handshake if `vpn` was selected and a profile exists).
2. **`FeatureFlagIds.sectionSettingsNetworkTransportEnabled`** (`section.settings.network_transport.enabled`):
   - `scope`: `FeatureFlagScope.section`
   - `lifecycle`: `FeatureFlagLifecycle.permanent`
   - `defaultEnabled`: `true`
   - `dependsOnFlags`: `[FeatureFlagIds.moduleSettings, FeatureFlagIds.capabilityVpnWireguardEnabled]`
   - `titleKey` / `descriptionKey`: `flagSectionSettingsNetworkTransportTitle` / `flagSectionSettingsNetworkTransportDescription`
   - **Live Hot-Toggle (`ON → OFF` / `OFF → ON`)**: Immediately removes or re-inserts Tab #1 **Network & VPN** (`priority: 5`) in `SettingsIntegrationsDetailView` (seamlessly falling back to `Jellyfin` [`priority: 10`], `Seerr` [`priority: 20`], or `GlassEmptyStateWidget`) and hides/restores the one-tap `Manage Network & VPN` jump button on `IntegrationActiveTransportBannerWidget` while leaving the active underlying transport operational.

### UI Slots Used
- **`UiSlotIds.settingsIntegrations`**:
  - `SettingsModuleManifest.networkTransportIntegrationSectionId` (`priority: 5` — **Tab #1**)
  - `SettingsModuleManifest.jellyfinIntegrationSectionId` (`priority: 10` — **Tab #2**)
  - `SettingsModuleManifest.seerrIntegrationSectionId` (`priority: 20` — **Tab #3**)

### Error Boundary & Fail-Closed Offline Handling
- **Widget Isolation**: `SettingsIntegrationsDetailView` wraps every rendered tab entry (`Network & VPN`, `Jellyfin`, `Seerr`) inside `ModuleErrorBoundaryWidget(key: ValueKey('integration_boundary_${activeEntry.id}'), ...)` so any rendering or state failure inside `Network & VPN` degrades to a compact Glass retry card without affecting `Jellyfin`, `Seerr`, or other Settings categories.
- **Pre-Frame-1 Fail-Closed Gate**: `StartupPreferencesSnapshot.networkTransportMode` arms `NetworkTransportNotifier` synchronously on Frame 1 before `JellyfinConnectionNotifier.restoreSession()` or `SeerrConnectionNotifier.restoreSession()` executes. Whenever `effectiveMode == NetworkTransportMode.vpn` and `telemetry.status != WireguardConnectionStatus.connected`, `resolveWireBaseUrl(...)` returns `null`, blocking 100% of direct-socket requests across `Dio`, `ImageProvider`, and `openfin_player`.

---

## 5. Glass Design System, Reusable Components & Localization (EN + FR)

### Design System Primitives Reused
- `AdaptiveMasterDetailScaffold`, `GlassSinglePaneScaffold`, `GlassTabbedDetailScaffoldWidget`
- `GlassCardWidget`, `GlassSurfaceWidget` (`enableBlur: false` on all inner cards/fields), `GlassSectionHeaderWidget`, `GlassKeyValueRowWidget`
- `GlassSegmentedControlWidget`, `GlassSegmentedOption`, `GlassSwitchTileWidget`, `GlassTextFieldWidget`, `GlassActionButtonWidget`
- `GlassStatusBadgeWidget`, `GlassNoticeBannerWidget`, `GlassConfirmationDialogWidget`, `GlassModalDialogWidget`, `GlassEmptyStateWidget`
- Centralized tokens: `OpenfinSpacing`, `OpenfinRadius`, `OpenfinMotion`, `GlassStatusTone`, `GlassSurfaceLevel`, `GlassButtonVariant`, `OpenfinBreakpoint`.

### New Reusable Widgets Extracted (`>= 3` or Non-Unique Vocation)
- **In `packages/openfin_design_system` (Domain-Agnostic)**:
  1. `GlassActionTileWidget`: extracted for the 4 WireGuard setup modes (`>= 3` occurrences + non-unique interactive action card vocation).
  2. `GlassStatusActionBannerWidget`: extracted for compact status-plus-CTA contextual strips (non-unique vocation across integration & module headers).
- **In `packages/features/feature_settings/lib/src/presentation/widgets/integrations/network/` (Feature-Specific)**:
  1. `IntegrationActiveTransportBannerWidget` (reused across `JellyfinIntegrationSectionWidget` and `SeerrIntegrationSectionWidget`).
  2. `DualServerUrlFieldsWidget` (reused across `JellyfinConnectionFormWidget`, `SeerrConnectionFormWidget`, and `ServerEndpointEditDialogWidget`).
  3. `ServerEndpointEditDialogWidget` (reused by connected Jellyfin and Seerr summaries for passwordless dual-URL editing).
  4. `WireguardSetupMethodsGridWidget`, `WireguardPasteConfigDialogWidget`, `WireguardProfileFormWidget`, `WireguardTunnelSummaryWidget`, and `NetworkTransportIntegrationSectionWidget`.
- **In `apps/openfin_mobile/lib/src/presentation/widgets/` (Mobile Platform UI)**:
  1. `WireguardQrScannerDialogWidget` (full-screen Glass QR scanner overlay).
- **Zero `Widget _buildXxx(...)` helper methods** anywhere.

### Blur Budget & Reduced Transparency Check
- **Active `BackdropFilter` layers**:
  - `Layer 0`: `GlassAmbientBackdropWidget` (`0` blur).
  - `Layer 1`: Outer `AdaptiveMasterDetailScaffold` / `GlassSinglePaneScaffold` pane extending full-bleed down to bottom `SafeArea` (`1` blur, inner `ListView` padded by `context.openfinDockBottomInset`).
  - `Layer 2`: `FloatingGlassDockWidget` (or modal dialog overlay when a dialog is open) (`<= 2` active `BackdropFilter` layers total).
  - All inner cards, banners, segmented selectors, action tiles, telemetry rows, and text fields set `enableBlur: false` (`0` blur) and respect global **Reduced Transparency** mode automatically.

### New `l10n` Keys (EN + FR — Zero Hardcoded Strings)
1. **`feature_settings` (`app_en.arb` & `app_fr.arb`)**:
   - Flags & Tab: `flagCapabilityVpnWireguardTitle`, `flagCapabilityVpnWireguardDescription`, `flagSectionSettingsNetworkTransportTitle`, `flagSectionSettingsNetworkTransportDescription`, `networkTransportIntegrationTitle` (`"Network & VPN"` / `"Réseau & VPN"`), `networkTransportIntegrationSubtitle`.
   - Mode Selector & Active Transport Banner: `networkTransportModeLabel`, `networkTransportModeWeb`, `networkTransportModeVpn`, `networkTransportWebModeCardTitle`, `networkTransportWebModeCardDescription`, `integrationTransportBannerWebActive`, `integrationTransportBannerVpnConnected`, `integrationTransportBannerVpnConnecting`, `integrationTransportBannerVpnReconnecting`, `integrationTransportBannerVpnHandshakeFailed`, `integrationTransportBannerVpnDisconnected`, `integrationTransportBannerVpnSetupRequired`, `integrationTransportBannerManageAction`.
   - 4 Setup Methods & Paste Dialog: `wireguardSetupTitle`, `wireguardSetupSubtitle`, `wireguardSetupImportFileTitle`, `wireguardSetupImportFileSubtitle`, `wireguardSetupPasteTitle`, `wireguardSetupPasteSubtitle`, `wireguardSetupScanQrTitle`, `wireguardSetupScanQrSubtitle`, `wireguardSetupScanQrUnavailableSubtitle`, `wireguardSetupManualTitle`, `wireguardSetupManualSubtitle`, `wireguardPasteDialogTitle`, `wireguardPasteDialogHint`, `wireguardPasteDialogHelper`, `wireguardPasteFromClipboardAction`, `wireguardPasteImportAction`, `wireguardPasteCancelAction`.
   - Profile Form & Partial Secret Edit: `wireguardFormCreateTitle`, `wireguardFormEditTitle`, `wireguardProfileNameLabel`, `wireguardProfileNameHint`, `wireguardInterfaceSectionTitle`, `wireguardPrivateKeyLabel`, `wireguardPrivateKeyHint`, `wireguardPrivateKeyEditPlaceholder` (`"Saved in secure vault — leave blank to keep"` / `"Enregistrée dans le coffre sécurisé — laisser vide pour conserver"`), `wireguardAddressLabel`, `wireguardAddressHint`, `wireguardDnsLabel`, `wireguardDnsHint`, `wireguardMtuLabel`, `wireguardMtuHint`, `wireguardPeerSectionTitle`, `wireguardPublicKeyLabel`, `wireguardPublicKeyHint`, `wireguardPresharedKeyLabel`, `wireguardPresharedKeyHint`, `wireguardPresharedKeyEditPlaceholder`, `wireguardEndpointLabel`, `wireguardEndpointHint`, `wireguardAllowedIpsLabel`, `wireguardAllowedIpsHint`, `wireguardKeepaliveLabel`, `wireguardKeepaliveHint`, `wireguardSaveAndConnectAction`, `wireguardConnectingVerifyingHandshakeLabel`, `wireguardCancelEditAction`.
   - Telemetry, Status Badges & Actions: `wireguardStatusConnected`, `wireguardStatusConnecting`, `wireguardStatusReconnecting`, `wireguardStatusHandshakeFailed`, `wireguardStatusDisconnected`, `wireguardStatusSetupRequired`, `wireguardStatusVaultError`, `wireguardSummaryProfileNameLabel`, `wireguardSummaryPeerEndpointLabel`, `wireguardSummaryTunnelIpLabel`, `wireguardSummaryLastHandshakeLabel`, `wireguardSummaryHandshakeVerifiedValue`, `wireguardSummaryHandshakePendingValue`, `wireguardSummaryTrafficLabel`, `wireguardActionReconnect`, `wireguardActionTestTunnel`, `wireguardActionEditProfile`, `wireguardActionDisconnect`, `wireguardActionDeleteProfile`, `wireguardActionSwitchToWeb`, `wireguardDeleteDialogTitle`, `wireguardDeleteDialogMessage`, `wireguardDeleteDialogConfirm`, `wireguardDeleteDialogCancel`, `wireguardVaultErrorBannerTitle`, `wireguardHandshakeTimeoutBannerTitle`.
   - Dual Per-Mode Server URLs (Jellyfin & Seerr): `serverUrlUseSameForVpnTitle` (`"Use same URL as Web mode"` / `"Utiliser la même URL qu'en mode Web"`), `serverUrlUseSameForVpnSubtitle`, `serverUrlWebModeLabel`, `serverUrlWebModeOptionalLabel`, `serverUrlWebModeHint`, `serverUrlWebModeHelper`, `serverUrlVpnModeLabel`, `serverUrlVpnModeHint`, `serverUrlVpnModeHelper`, `serverSummaryActiveEndpointLabel`, `serverSummaryWebEndpointLabel`, `serverSummaryVpnEndpointLabel`, `serverActionEditEndpoints`, `serverEditEndpointsDialogTitle`, `serverEditEndpointsSaveAction`, `serverMissingWebUrlBannerTitle`, `serverMissingWebUrlBannerMessage`, `serverMissingVpnUrlBannerTitle`, `serverMissingVpnUrlBannerMessage`.
   - Diagnostics / Error Resolver Keys: `errorInvalidNetworkTransportMode`, `errorWireguardInvalidConfigFormat`, `errorWireguardInvalidPrivateKey`, `errorWireguardInvalidPublicKey`, `errorWireguardDuplicateClientAndPeerKey`, `errorWireguardInvalidPresharedKey`, `errorWireguardInvalidAddressCidr`, `errorWireguardInvalidDnsAddress`, `errorWireguardInvalidMtu`, `errorWireguardInvalidEndpoint`, `errorWireguardInvalidAllowedIps`, `errorWireguardInvalidKeepalive`, `errorWireguardProfileNotConfigured`, `errorWireguardNotConnected`, `errorWireguardHandshakeTimeout`, `errorWireguardNativeEngineUnavailable`, `errorWireguardTunnelConnectionFailed`, `errorWireguardTunnelDnsResolutionFailed`, `errorWireguardUnsupportedOnWeb`, `errorWireguardImportCancelled`, `errorWireguardImportFailed`, `errorWireguardCameraPermissionDenied`, `errorWireguardQrScannerUnavailable`, `errorDisallowedVpnServerUrl`, `errorMissingWebModeServerUrl`, `errorMissingVpnModeServerUrl`.
2. **`feature_library` & `feature_catalogue` (`app_en.arb` & `app_fr.arb`)**:
   - `libraryVpnSetupRequiredTitle`, `libraryVpnSetupRequiredMessage`, `libraryVpnDisconnectedTitle`, `libraryVpnDisconnectedMessage`, `libraryMissingModeUrlTitle`, `libraryMissingModeUrlMessage`, `libraryOpenNetworkVpnAction`
   - `catalogueVpnSetupRequiredTitle`, `catalogueVpnSetupRequiredMessage`, `catalogueVpnDisconnectedTitle`, `catalogueVpnDisconnectedMessage`, `catalogueMissingModeUrlTitle`, `catalogueMissingModeUrlMessage`, `catalogueOpenNetworkVpnAction`
3. **`feature_player` (`app_en.arb` & `app_fr.arb`)**:
   - `playerNoticeCastUnavailableInVpnMode`, `playerNoticeCastDisconnectedForVpnMode`
4. **`apps/openfin_mobile` (`app_en.arb` & `app_fr.arb`)**:
   - `wireguardQrScannerTitle`, `wireguardQrScannerInstructions`, `wireguardQrScannerPermissionDeniedTitle`, `wireguardQrScannerPermissionDeniedMessage`, `wireguardQrScannerCancelAction`

---

## 6. Documentation Plan

- **Architecture Decision Record**:
  - Create `docs/adr/0013-userspace-wireguard-vpn-and-secured-loopback-transport.md`.
- **Package `README.md` Files to Create / Update**:
  - Create `packages/openfin_tunnel_wireguard/README.md` (responsibility, public barrel exports, native Go `wireguard-go` + `gVisor netstack` build scripts, loopback security invariants, allowed `openfin_core` dependency).
  - Update `README.md` in `packages/openfin_core`, `packages/openfin_design_system`, `packages/openfin_connector_jellyfin`, `packages/openfin_connector_seerr`, `packages/openfin_player`, `packages/features/feature_settings`, `packages/features/feature_library`, `packages/features/feature_catalogue`, `packages/features/feature_player`, and `apps/openfin_mobile`.
- **Complex Logic Requiring Detailed Inline `WHY` + Step-by-Step Comments**:
  1. `Curve25519PublicKeyDeriver`: RFC 7748 clamping (`b[0] &= 248`, `b[31] = (b[31] & 127) | 64`) and constant-shape Montgomery ladder modulo $2^{255}-19$ verifying client and peer Curve25519 public keys never collide.
  2. `PersistentNetworkTransportPreferencesService`: why corrupted local transport-mode storage checks `SecureKeyValueStore` for an existing WireGuard profile and fails closed to `NetworkTransportMode.vpn` rather than downgrading to direct Web sockets.
  3. `LoopbackCapabilityBridgeServer` & `ConstantTimeTokenComparator`: why capability tokens sit in the path prefix (`/t/<64-hex>/<slot>/...`) rather than custom HTTP headers (so Flutter `Image.network` and `libmpv` `Range` seeks + relative HLS segment fetches preserve capability auth without global `HttpOverrides`), anti-SSRF registered-origin enforcement, cross-origin `3xx` redirect rejection, and chunked `Stream<List<int>>` forwarding.
  4. `HlsPlaylistLoopbackRewriter`: why root-relative (`/Videos/...`), same-origin absolute, and `#EXT-X-KEY` / `#EXT-X-MAP` / `#EXT-X-MEDIA` `URI="..."` entries inside `.m3u8` manifests must be rewritten to `/t/<token>/<slot>/...` while cross-origin absolute URLs are rejected.
  5. `JellyfinPlaybackInfoMapper.resolveSubpathSafeUrl`: how reverse-proxy subpaths (e.g., `/jellyfin`) after `/t/<token>/jellyfin/jellyfin` are deduplicated when Jellyfin returns `/jellyfin/Videos/.../master.m3u8`.
  6. `native/openfin_wg_netstack/main.go`: in-memory UAPI configuration, tunnel-internal `[Interface] DNS` `net.Resolver` wiring preventing ISP DNS leaks, and active UDP keepalive/probe + `IpcGet` `last_handshake_time_sec > 0` verification loop.

---

## 7. Targeted Test Plan

Every test file mirrors `lib/src/...` paths under `test/...`, uses root group `<TestedClassName>Test`, follows concise `<method>_[<case>_]<expectedResult>` naming, and includes mandatory `// Context:` and `// Expected result:` comments above every `test(...)` / `testWidgets(...)`.

### Unit Tests

1. **`packages/openfin_core`**:
   - `test/domain/models/network/curve25519_public_key_deriver_test.dart`:
     - `derivePublicKeyBase64_rfc7748Vector_returnsExpectedPublicKey`
     - `derivePublicKeyBase64_invalidKeyLength_returnsNull`
   - `test/domain/models/network/ip_cidr_validator_test.dart`:
     - `tryParseCidr_validIpv4AndIpv6_returnsIpCidrBlock`
     - `isAllowedPrivateOrVpnCleartextHost_rfc1918CgnatUla_returnsTrue`
     - `isAllowedPrivateOrVpnCleartextHost_publicIpOrWildcardAllowedIps_returnsFalse`
   - `test/domain/models/network/wireguard_profile_validator_test.dart`:
     - `validate_validProfile_returnsSuccess`
     - `validate_peerKeyMatchesDerivedClientKey_returnsDuplicateKeyError`
     - `validate_mtuOutOfRangeOrInvalidEndpoint_returnsValidationError`
     - `toString_secretKeys_redactsPrivateAndPresharedKeys`
   - `test/domain/models/credentials/openfin_server_url_validator_test.dart`:
     - `tryNormalizeVpnServerUrl_httpsAndPrivateSubnets_returnsCanonicalUrl`
     - `tryNormalizeVpnServerUrl_publicCleartextHttp_returnsNull`
     - `tryNormalizeWireBaseUrl_verifiedLoopbackCapabilityUrl_returnsCanonicalUrl`
     - `tryNormalizeWireBaseUrl_unverifiedLoopbackOrRemoteHttp_returnsNull`
   - `test/data/mappers/jellyfin_session_credentials_mapper_test.dart` & `seerr_session_credentials_mapper_test.dart`:
     - `decodeFromJson_v1LegacyPayload_hydratesWithUseSameUrlForVpnTrue`
     - `encodeAndDecode_dualModeAndPureVpnOnlyPayloads_roundTripsLosslessly`
   - `test/data/services/network/encrypted_wireguard_profile_vault_service_test.dart`:
     - `saveAndGetProfile_validProfile_persistsOnlyInSecureStore`
     - `saveProfile_invalidKey_returnsValidationErrorWithoutOverwriting`
     - `getProfile_corruptedJson_redactsRawPayloadFromErrorCause`
   - `test/data/services/network/persistent_network_transport_preferences_service_test.dart`:
     - `getTransportMode_corruptedLocalStoreWithExistingVaultProfile_failsClosedToVpn`
     - `getTransportMode_corruptedLocalStoreWithoutVaultProfile_recoversToWeb`
   - `test/data/services/bootstrap/local_startup_preferences_hydration_service_test.dart`:
     - `hydrateStartupPreferences_persistedVpnMode_armsSnapshotBeforeFrame1`

2. **`packages/openfin_tunnel_wireguard`**:
   - `test/data/config/wireguard_quick_config_parser_test.dart`:
     - `parse_standardWgQuickConfWithCommentsAndPostUp_ignoresHooksAndReturnsProfile`
     - `parse_missingSectionOrInvalidKey_returnsValidationErrorWithRedactedMessage`
   - `test/data/config/wireguard_uapi_config_builder_test.dart`:
     - `buildUapiConfig_fullProfile_encodesHexKeysAllowedIpsAndKeepalive`
   - `test/data/bridge/constant_time_token_comparator_test.dart`:
     - `equals_matchingAndMismatchingTokens_verifiesAccurately`
   - `test/data/bridge/hls_playlist_loopback_rewriter_test.dart`:
     - `rewritePlaylist_rootRelativeAndSameOriginUrls_rewritesToCapabilityPrefix`
     - `rewritePlaylist_extXKeyAndMapAttributes_rewritesEmbeddedUris`
     - `rewritePlaylist_crossOriginAbsoluteUrl_blocksExternalTarget`
   - `test/data/bridge/loopback_capability_bridge_server_test.dart` *(uses real `127.0.0.1:0` `HttpServer` loopback sockets + fake `WireguardNativeEngine`)*:
     - `handleRequest_validTokenAndAllowlistedOrigin_streamsResponseAndRange206`
     - `handleRequest_missingOrWrongToken_returns403Forbidden`
     - `handleRequest_unregisteredOriginSlotOrCrossOrigin302Redirect_returns403Forbidden`
     - `handleRequest_hlsM3u8Response_rewritesSegmentUrisThroughLoopbackToken`
   - `test/data/services/userspace_wireguard_tunnel_service_test.dart`:
     - `connectTunnel_handshakeVerified_startsLoopbackBridgeAndEmitsConnected`
     - `connectTunnel_zeroLastHandshakeTime_failsClosedWithHandshakeTimeout`
     - `disconnectTunnel_activeSession_rotatesTokenAndStopsBridge`
     - `connectTunnel_missingFfiLibrary_returnsNativeEngineUnavailableError`

3. **Connectors & Player (`openfin_connector_jellyfin`, `openfin_connector_seerr`, `openfin_player`, `feature_player`)**:
   - `jellyfin_playback_info_mapper_test.dart`:
     - `toDomain_loopbackBridgeBaseUrlWithReverseProxySubpath_preservesTokenAndAvoidsDuplicateSubpath`
   - `seerr_catalogue_item_mapper_test.dart`:
     - `tryToDomain_seerrImageProxyPathInVpnMode_resolvesAgainstLoopbackBridgeUrl`
   - `direct_trailer_stream_resolver_service_test.dart` & `media_kit_player_engine_test.dart`:
     - `resolveTrailerStream_verifiedLoopbackBridgeLocalTrailer_returnsSuccess`
     - `sanitizeDiagnosticMessage_loopbackBridgeToken_redactsTokenSegment`
   - `player_session_notifier_test.dart`:
     - `openCastPicker_vpnTransportActive_blocksDiscoveryAndShowsVpnCastNotice`
     - `featureFlagsChanged_webToVpnWhileCasting_disconnectsCastAndResumesLocally`

4. **`packages/features/feature_settings`**:
   - `test/presentation/providers/integrations/network_transport_notifier_test.dart`:
     - `build_preHydratedVpnMode_armsFailClosedGateSynchronously`
     - `saveProfileAndConnect_partialEditLeavingKeysBlank_preservesStoredVaultSecrets`
     - `featureFlagToggled_wireguardCapabilityDisabledLive_disconnectsTunnelAndForcesWebModeNonDestructively`
   - `test/presentation/providers/integrations/jellyfin_connection_notifier_test.dart` & `seerr_connection_notifier_test.dart`:
     - `restoreSession_vpnModeNotConnected_dispatchesZeroNetworkRequests`
     - `switchTransportMode_dualUrlsConfigured_switchesActiveEndpointWithoutErasingTokens`
     - `switchTransportMode_vpnOnlyServerSwitchedToWeb_preservesCredentialsAndFlagsMissingWebUrl`

### Widget Tests

1. **`packages/openfin_design_system`**:
   - `test/components/controls/glass_action_tile_widget_test.dart`:
     - `build_enabledAndDisabledStates_rendersZeroBlurAndInvokesCallback`
   - `test/components/feedback/glass_status_action_banner_widget_test.dart`:
     - `build_withTrailingAction_rendersSemanticToneAndTriggersAction`
2. **`packages/features/feature_settings`**:
   - `test/presentation/widgets/integrations/settings_integrations_detail_view_test.dart`:
     - `build_defaultFlags_rendersNetworkVpnAsFirstTabAheadOfJellyfinAndSeerr`
     - `build_initialIntegrationTabNetwork_selectsNetworkVpnTabAcrossCompactAndSplit`
     - `build_activeTransportBannerOnJellyfinAndSeerr_switchesToNetworkVpnTabOnTap`
     - `build_toggleNetworkTransportSectionFlagOffLive_fallsBackToJellyfinWithoutCrash`
   - `test/presentation/widgets/integrations/network/network_transport_integration_section_widget_test.dart`:
     - `build_vpnUnconfigured_hidesOrDisablesQrScanWhenCameraUnavailable`
     - `build_editExistingProfile_showsMaskedKeyPlaceholdersAndPreservesVaultKeys`
     - `build_connectedAndHandshakeFailedStates_rendersTelemetryAndRecoveryActions`
     - `build_frenchLocale_rendersCompleteLocalizedCopy`
3. **`packages/features/feature_library` & `packages/features/feature_catalogue`**:
   - `library_connection_recovery_widget_test.dart` & `catalogue_connection_recovery_widget_test.dart`:
     - `build_vpnSetupOrReconnectRequired_rendersLocalizedVpnRecoveryAndInvokesNetworkCta`
4. **`apps/openfin_mobile`**:
   - `test/navigation/openfin_mobile_vpn_deep_link_test.dart`:
     - `recoveryCta_vpnModeUnconfigured_navigatesToSettingsIntegrationsNetworkTab`

---

## 8. Execution Order

1. **Step 1 — Governance, Workspace & `openfin_core` Contracts**:
   - Author `docs/adr/0013-userspace-wireguard-vpn-and-secured-loopback-transport.md` and update `.agents/rules/architecture.md` + `tool/verify_dependency_boundaries.dart`.
   - Implement `openfin_core` network models, Curve25519 key validator, CIDR validator, `OpenfinServerUrlValidator` VPN/loopback extensions, backward-compatible dual-URL `JellyfinSessionCredentials` & `SeerrSessionCredentials` + mappers, `EncryptedWireguardProfileVaultService`, `PersistentNetworkTransportPreferencesService`, pre-Frame-1 hydration in `LocalStartupPreferencesHydrationService`, and `openfin_core` unit tests.
2. **Step 2 — Isolated `packages/openfin_tunnel_wireguard` & Native Go Netstack Source**:
   - Create `packages/openfin_tunnel_wireguard` (`pubspec.yaml`, `WireguardQuickConfigParser`, `WireguardUapiConfigBuilder`, `ConstantTimeTokenComparator`, `HlsPlaylistLoopbackRewriter`, `LoopbackCapabilityBridgeServer`, `WireguardNativeEngine`, `FfiWireguardNativeEngine`, `UserspaceWireguardTunnelService`), Go source (`native/openfin_wg_netstack/go.mod`, `main.go`), build scripts (`tool/build_wireguard_native.ps1` & `.sh`), and deterministic pure-Dart + real-loopback-socket unit tests.
3. **Step 3 — `openfin_design_system` Primitives**:
   - Add `GlassActionTileWidget`, `GlassStatusActionBannerWidget`, and multiline `GlassTextFieldWidget` support + widget tests.
4. **Step 4 — Connectors & Player Wire-URL Routing + Cast Degradation**:
   - Update `openfin_connector_jellyfin`, `openfin_connector_seerr`, `openfin_player`, and `feature_player` (wire-URL validation, subpath-safe loopback HLS/subtitle/trailer/image URLs, bridge token redaction, and graceful VPN Cast degradation + EN/FR ARB strings + unit tests).
5. **Step 5 — `feature_settings`, `feature_library` & `feature_catalogue` UI, Notifiers & EN + FR Localization**:
   - Implement `NetworkTransportNotifier`, dual-URL `JellyfinConnectionNotifier` & `SeerrConnectionNotifier` updates, Tab #1 `Network & VPN` (`priority: 5`), `IntegrationActiveTransportBannerWidget`, `DualServerUrlFieldsWidget`, `ServerEndpointEditDialogWidget`, 4 WireGuard setup modes, telemetry summary, `Library`/`Catalogue` VPN recovery states, EN + FR ARB translations, and unit/widget tests.
6. **Step 6 — `apps/openfin_mobile` Composition Wiring & Platform Security Manifests**:
   - Wire `OpenfinMobileBootstrap`, `MobileWireguardProfileImportService` (`file_picker` + `mobile_scanner`), `WireguardQrScannerDialogWidget`, `/settings/integrations?tab=network` routing, app-resume VPN reconnection, Android `network_security_config.xml` (`127.0.0.1` only) + optional camera feature, iOS `Info.plist` updates, and run full verification (`dart format`, `melos run analyze`, `melos run test`, `melos run verify:boundaries`).
