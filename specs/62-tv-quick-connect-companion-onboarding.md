# Implementation Plan — TV Jellyfin Quick Connect & Phone Companion QR Onboarding (#62)

> **Linked GitHub Issue:** [#62](https://github.com/NottarJohnny/Openfin/issues/62) — `feat(tv): add Jellyfin Quick Connect and phone companion QR onboarding for TV (URLs, Auth & WireGuard)`
> **Draft Pull Request:** [#67](https://github.com/NottarJohnny/Openfin/pull/67)
> **Dependencies:** Builds on `#61` *(Android TV Shell, D-Pad Focus & Platform-Scoped Feature Flags, ADR-0016)* and `#51` *(Isolated Userspace WireGuard VPN Transport, ADR-0013)*.
> **Archive Target (upon approval):** `specs/62-tv-quick-connect-companion-onboarding.md`

---

## 1. Architectural Impact & Dependencies

### Packages Created / Modified
- **Created:** None (all capabilities fit cleanly inside existing layered workspace packages without expanding the dependency graph).
- **Modified:**
  1. `packages/openfin_core` *(Pure Dart — zero Flutter, zero `dart:io`, 100% Web-safe)*:
     - Platform-aware feature flag default overrides (`FeatureFlagDefinition.platformDefaultOverrides`, `FeatureFlagDefinition.resolveDefaultEnabled`, `FeatureFlagState.defaultEnabledOnActivePlatform`, `OpenfinAppPlatform.nativeOnly`, `PersistentFeatureFlagService`).
     - New feature flag IDs (`capability.onboarding.phone_companion`, `capability.jellyfin.quick_connect`), error codes, and localization keys.
     - Extended `OpenfinServerUrlValidator` with `/pair/<64-hex>` token redaction inside `redactCompanionPairingToken` and `redactCapabilityTokens`, plus pure-Dart `ConstantTimeStringComparator`.
     - Jellyfin Quick Connect contracts (`InitiateJellyfinQuickConnectRequest`, `PollJellyfinQuickConnectRequest`, `AuthenticateJellyfinQuickConnectRequest`, `JellyfinQuickConnectInitiation`, `JellyfinQuickConnectPollState`) added to `JellyfinConnectionService` and stubbed in `UnconfiguredJellyfinConnectionService`.
     - Phone Companion LAN Onboarding pure-Dart contracts (`CompanionOnboardingServerService`, `StartCompanionOnboardingRequest`, `UpdateCompanionApplyProgressRequest`, `StopCompanionOnboardingRequest`, `CompanionOnboardingSession`, `CompanionOnboardingCapabilities`, `CompanionSubmittedPayload`, `CompanionWireguardSubmission`, `CompanionJellyfinSubmission`, `CompanionSeerrSubmission`, `CompanionApplyProgressSnapshot`, `CompanionApplyStepSnapshot`, `CompanionApplyStepId`, `CompanionApplyStepStatus`, `CompanionOnboardingServerEvent`, `CompanionSubmissionValidator`, `CompanionPayloadValidationResult`, `CompanionFieldValidationError`, `UnsupportedCompanionOnboardingServerService`).
  2. `packages/openfin_connector_jellyfin`:
     - Concrete `Dio` Quick Connect implementation (`GET QuickConnect/Enabled`, `POST QuickConnect/Initiate`, `GET QuickConnect/Connect?secret=...`, `POST Users/AuthenticateWithQuickConnect`) in `DioJellyfinConnectionService`, honoring reverse-proxy subpaths and active `Web` HTTPS or `VPN` loopback bridge wire URLs.
     - New DTO (`JellyfinQuickConnectResultDto`) and mapper (`JellyfinQuickConnectMapper`).
  3. `packages/openfin_design_system`:
     - Add pure-Dart **`qr: ^3.0.2`** dependency (zero native code, zero GMS, 100% Fire OS / Android TV / iOS / Desktop / Web safe).
     - New domain-agnostic reusable Glass primitives: `GlassQrCodeCardWidget` (+ `GlassQrCodePainter`), `GlassPairingCodeDisplayWidget`, `GlassStepProgressRowWidget` (+ `GlassStepProgressState`).
  4. `packages/features/feature_settings`:
     - `data/companion/`: Ephemeral LAN `dart:io` HTTP server (`IoCompanionOnboardingServerService`), RFC 1918 LAN IPv4 resolver (`IoCompanionLanIpv4Resolver`), conditional IO/Web factory (`companion_onboarding_server_service_factory.dart`), zero-CDN EN/FR self-contained HTML portal renderer (`CompanionOnboardingHtmlRenderer` + `CompanionHtmlLocalizationBundle`).
     - `domain/models/`: `StagedServerEndpoints`, `JellyfinQuickConnectCodeFormatter`.
     - `presentation/providers/onboarding/` & `presentation/state/`: `JellyfinQuickConnectNotifier`, `CompanionOnboardingNotifier`, `companionOnboardingServerServiceProvider`, and their immutable view states.
     - `presentation/widgets/onboarding/`: `JellyfinQuickConnectDialogWidget`, `CompanionOnboardingDialogWidget`, `CompanionQrPairingContentWidget`, `CompanionApplyProgressContentWidget`, `CompanionOnboardingBannerCardWidget`.
     - Integration into `SettingsModuleManifest`, `SettingsIntegrationsDetailView`, `NetworkTransportIntegrationSectionWidget` (extending Lot 1's `WireguardSetupMethodsGridWidget.additionalMethodTiles` seam), `JellyfinIntegrationSectionWidget`, `JellyfinConnectionFormWidget`, `SeerrIntegrationSectionWidget`, `SeerrConnectionFormWidget`, `JellyfinConnectionNotifier`, `SeerrConnectionNotifier`, `NetworkTransportNotifier`, `FeatureFlagsViewState`, `FeatureFlagLabelResolver`, `SettingsErrorMessageResolver`, and EN + FR ARB files.
  5. `apps/openfin_tv` & `apps/openfin_mobile` *(thin composition roots only)*:
     - Wire injectable `CompanionOnboardingServerService` override with `ref.onDispose` cleanup in `OpenfinTvBootstrap` and `OpenfinMobileBootstrap`.
     - Wire `AppLifecycleState.paused` / `detached` immediate teardown hooks in `OpenfinTvApp` and `OpenfinMobileApp`.
     - Add new error localization keys to `app_en.arb`, `app_fr.arb`, `TvErrorMessageResolver`, and `OpenfinErrorMessageResolver`.
     - Zero changes to `AndroidManifest.xml` or `network_security_config.xml` (outbound `cleartextTrafficPermitted="false"` remains 100% intact; `apps/openfin_tv` retains zero GMS / `mobile_scanner` / `file_picker` / `CAMERA` dependencies).

### Dependency Graph Check
Confirmed 100% compliant with `.agents/rules/architecture.md` and `tool/verify_dependency_boundaries.dart`:
- `openfin_core`: **0** internal Openfin dependencies, **0** Flutter / `dart:ui` / `dart:io` imports.
- `openfin_design_system`: **0** internal Openfin dependencies; adds `qr: ^3.0.2` (pure Dart QR matrix encoder) to `packages/openfin_design_system/pubspec.yaml`.
- `openfin_connector_jellyfin`: depends only on `openfin_core` (unchanged).
- `feature_settings`: depends only on `openfin_core` and `openfin_design_system` (unchanged; zero imports of `openfin_connector_*`, `openfin_tunnel_*`, or sibling `feature_*`). Concrete `dart:io` HTTP server is isolated in `feature_settings/lib/src/data/companion/` behind a conditional `if (dart.library.io)` factory so Web builds remain cleanly compilable.
- `apps/openfin_tv` and `apps/openfin_mobile`: composition roots only; zero sibling app dependencies; barrel-only imports everywhere.

### ADR Required
**Yes — `docs/adr/0017-tv-quick-connect-and-lan-companion-onboarding-portal.md`**, documenting:
1. Narrow, governed exception to `ADR-0005` & `ADR-0013` for the ephemeral **inbound** RFC 1918 LAN HTTP onboarding listener (outbound `cleartextTrafficPermitted="false"` unchanged; **no confirmation PIN** — protected by explicit opt-in, 256-bit CSPRNG single-use submission token, 5-minute hard TTL, strict RFC 1918 bind + RFC 1918 peer validation, `<= 64 KiB` body cap, max 10 invalid `400` attempts, read-only secret-free progress polling with immediate teardown `<= 5 s`, zero disk staging, and `/pair/<redacted-pairing-token>` redaction).
2. Jellyfin Quick Connect protocol invariants (subpath-safe relative paths, stable `DeviceId`, memory-only `Secret`, dual Web/VPN endpoint persistence, fail-closed VPN gate).
3. Platform-aware feature flag default overrides (`FeatureFlagDefinition.platformDefaultOverrides` + `FeatureFlagState.defaultEnabledOnActivePlatform`).
4. Adoption of pure-Dart `qr: ^3.0.2` in `openfin_design_system` for GMS-free Fire OS / Android TV QR rendering.

---

## 2. Core Contracts (Requests & Results)

### 2.1 Jellyfin Quick Connect Contracts (`openfin_core`)

#### Requests (`BaseRequest` subclasses)
1. **`InitiateJellyfinQuickConnectRequest`** (`packages/openfin_core/lib/src/domain/requests/jellyfin/initiate_jellyfin_quick_connect_request.dart`, `ResultActionType.authenticate`)
   - Fields: `String rawServerUrl`, `String deviceId`, `super.correlationId`, `super.serverId`.
   - Validation (in connector): `rawServerUrl` must pass `_validateUserInputServerUrl` (canonical HTTPS or verified loopback wire URL; rejects cleartext `http://`); `deviceId.trim().isNotEmpty`.
2. **`PollJellyfinQuickConnectRequest`** (`packages/openfin_core/lib/src/domain/requests/jellyfin/poll_jellyfin_quick_connect_request.dart`, `ResultActionType.fetch`)
   - Fields: `String rawServerUrl`, `String secret`, `String deviceId`, `super.correlationId`, `super.serverId`.
   - Security invariant: `toString()` always redacts `secret` as `<redacted>`.
3. **`AuthenticateJellyfinQuickConnectRequest`** (`packages/openfin_core/lib/src/domain/requests/jellyfin/authenticate_jellyfin_quick_connect_request.dart`, `ResultActionType.authenticate`)
   - Fields: `String rawServerUrl`, `String secret`, `String deviceId`, `super.correlationId`, `super.serverId`.
   - Security invariant: `toString()` always redacts `secret` as `<redacted>`.

#### Service Signatures (`JellyfinConnectionService`)
- `JellyfinConnectionService.initiateQuickConnect(InitiateJellyfinQuickConnectRequest request)` → `Future<ObjectResult<JellyfinQuickConnectInitiation>>`
  - Pre-flight probes `GET System/Info/Public` (`StartupWizardCompleted == true`), checks `GET QuickConnect/Enabled`, then invokes `POST QuickConnect/Initiate`. Returns `JellyfinQuickConnectInitiation(code, secret, isAuthenticated, serverInfo, dateAddedUtc?)` with `secret` redacted in `toString()`.
- `JellyfinConnectionService.pollQuickConnect(PollJellyfinQuickConnectRequest request)` → `Future<ObjectResult<JellyfinQuickConnectPollState>>`
  - Invokes `GET QuickConnect/Connect?secret=<Secret>`. Maps `404` → `ResultStatus.notFound` (`OPENFIN_JELLYFIN_QUICK_CONNECT_EXPIRED`), `401`/`403` → `OPENFIN_JELLYFIN_QUICK_CONNECT_DISABLED`, transient network/timeouts → `ResultStatus.offline`.
- `JellyfinConnectionService.authenticateWithQuickConnect(AuthenticateJellyfinQuickConnectRequest request)` → `Future<ObjectResult<JellyfinAuthenticationResult>>`
  - Invokes `POST Users/AuthenticateWithQuickConnect` (`{"Secret": "<Secret>"}`), enforces non-empty `AccessToken`, returns passwordless `JellyfinSessionCredentials` + `serverInfo` + `userProfile`.

---

### 2.2 Phone Companion LAN Onboarding Contracts (`openfin_core`)

#### Requests (`BaseRequest` subclasses)
1. **`StartCompanionOnboardingRequest`** (`packages/openfin_core/lib/src/domain/requests/onboarding/start_companion_onboarding_request.dart`, `ResultActionType.command`)
   - Fields:
     - `CompanionOnboardingCapabilities capabilities` (`isWireguardEnabled`, `isJellyfinEnabled`, `isSeerrEnabled`, `initialLocaleCode`)
     - `Duration sessionTtl` (default `Duration(minutes: 5)`)
     - `int maxInvalidSubmissionAttempts` (default `10`)
     - `int maxPayloadBytes` (default `65536` — `64 KiB`)
     - `List<IpCidrBlock> existingWireguardAllowedIpBlocks` (used when validating VPN URLs without a new `.conf`)
     - `WireguardConfigValidatorCallback? wireguardConfigValidator` (`Future<ObjectResult<WireguardTunnelProfile>> Function(ParseWireguardConfigRequest)` — allows inline `400` `.conf` validation without coupling `feature_settings` to `openfin_tunnel_wireguard`!)
2. **`UpdateCompanionApplyProgressRequest`** (`packages/openfin_core/lib/src/domain/requests/onboarding/update_companion_apply_progress_request.dart`, `ResultActionType.update`)
   - Fields: `String sessionId`, `CompanionApplyProgressSnapshot progressSnapshot`, `Duration finalDeliveryGraceWindow` (default `Duration(seconds: 5)`).
3. **`StopCompanionOnboardingRequest`** (`packages/openfin_core/lib/src/domain/requests/onboarding/stop_companion_onboarding_request.dart`, `ResultActionType.command`)
   - Fields: `String reason`, `String? sessionId`.

#### Service Signatures (`CompanionOnboardingServerService`)
- `bool get isSupported` (`true` on IO native platforms, `false` on Web)
- `CompanionOnboardingSession? get activeSession`
- `Stream<CompanionOnboardingServerEvent> get events`
- `CompanionOnboardingServerService.startSession(StartCompanionOnboardingRequest request)` → `Future<ObjectResult<CompanionOnboardingSession>>`
  - Resolves private RFC 1918 LAN IPv4 (fails with `ResultStatus.offline` / `OPENFIN_COMPANION_ONBOARDING_NO_LOCAL_NETWORK` if absent), generates 256-bit CSPRNG token (`64` hex chars), binds `<LAN_IP>:0`, starts 5-min TTL timer, returns session metadata (`toString()` redacts `/pair/<64-hex>`).
- `CompanionOnboardingServerService.updateApplyProgress(UpdateCompanionApplyProgressRequest request)` → `Future<ActionResult>`
  - Publishes live secret-free progress snapshot served by `GET /pair/<TOKEN>/status`. When `progressSnapshot.phase == CompanionApplyPhase.completed`, marks completion and triggers immediate server shutdown once delivered to the phone browser (or after `<= 5 s` grace ceiling).
- `CompanionOnboardingServerService.stopSession(StopCompanionOnboardingRequest request)` → `Future<ActionResult>`
  - Idempotently closes `HttpServer(force: true)`, revokes token, cancels all timers, and clears in-memory state.

#### Token Lifecycle & Security Invariants (No Confirmation PIN)
1. **Waiting Phase (`0..300s`):**
   - `GET /pair/<TOKEN>` returns self-contained responsive EN/FR HTML form (with strict CSP/no-store headers).
   - `POST /pair/<TOKEN>/submit` enforces RFC 1918 peer IPv4, constant-time 256-bit token match, streaming body cap `<= 64 KiB` (`413`), and schema/URL/`.conf` validation. Invalid inputs return `400` with localized field error keys without consuming the token (up to max `10` attempts; on the 10th invalid attempt, token is revoked and server shuts down with `410`).
   - First valid submission atomically flips `_isSubmissionConsumed = true` (any subsequent/concurrent `POST` returns `410 Gone`), returns `202 Accepted`, cancels idle TTL, arms a bounded 60 s apply ceiling, and emits `CompanionPayloadSubmittedEvent`.
2. **Applying & Completion Phase:**
   - Phone polls read-only `GET /pair/<TOKEN>/status` every `500 ms` (requires same constant-time token + RFC 1918 peer check; returns strictly enum step statuses + message keys — **zero secrets/passwords/keys/tokens**).
   - Upon delivering the final `phase: completed` snapshot (or hitting the `<= 5 s` grace ceiling), the server shuts down immediately (`close(force: true)`) and destroys the token.
   - Any cancel, `BACK`, dialog close, live feature-flag `OFF`, app backgrounding (`paused`/`detached`), or LAN IP change immediately invokes `stopSession` and destroys the token.

---

## 3. Exact File & Class Inventory (1 Class Per File)

> **Note:** Every new file defines strictly **one** public class, enum, or typedef (with the single documented exception of `StatefulWidget` + private `_State` pair, and concise `< 90`-line sealed event union `CompanionOnboardingServerEvent` per `code-quality-and-docs.md` §1).

### 3.1 `packages/openfin_core`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `domain/models/feature_flags` | `packages/openfin_core/lib/src/domain/models/feature_flags/openfin_app_platform.dart` | `OpenfinAppPlatform` | Add `nativeOnly` (`{mobile, tv, desktop}`) constant scope. |
| MODIFY | `domain/models/feature_flags` | `packages/openfin_core/lib/src/domain/models/feature_flags/feature_flag_definition.dart` | `FeatureFlagDefinition` | Add optional `platformDefaultOverrides` map and `resolveDefaultEnabled(OpenfinAppPlatform)`. |
| MODIFY | `domain/models/feature_flags` | `packages/openfin_core/lib/src/domain/models/feature_flags/feature_flag_state.dart` | `FeatureFlagState` | Add `defaultEnabledOnActivePlatform` so Reset to Defaults respects platform overrides. |
| MODIFY | `data/services/feature_flags` | `packages/openfin_core/lib/src/data/services/feature_flags/persistent_feature_flag_service.dart` | `PersistentFeatureFlagService` | Evaluate `definition.resolveDefaultEnabled(activePlatform)` when reading, persisting, and resetting flags. |
| MODIFY | `domain/constants` | `packages/openfin_core/lib/src/domain/constants/feature_flag_ids.dart` | `FeatureFlagIds` | Add `capabilityOnboardingPhoneCompanion` and `capabilityJellyfinQuickConnect`. |
| MODIFY | `domain/constants` | `packages/openfin_core/lib/src/domain/constants/openfin_error_codes.dart` | `OpenfinErrorCodes` | Add Quick Connect (3) and Companion Onboarding (6) typed error codes. |
| MODIFY | `domain/constants` | `packages/openfin_core/lib/src/domain/constants/openfin_error_localization_keys.dart` | `OpenfinErrorLocalizationKeys` | Add matching localization key constants for Quick Connect and Companion Onboarding errors. |
| MODIFY | `domain/models/credentials` | `packages/openfin_core/lib/src/domain/models/credentials/openfin_server_url_validator.dart` | `OpenfinServerUrlValidator` | Add `redactCompanionPairingToken` (`/pair/<64-hex>` → `/pair/<redacted-pairing-token>`) and include it in `redactCapabilityTokens`. |
| CREATE | `domain/models/security` | `packages/openfin_core/lib/src/domain/models/security/constant_time_string_comparator.dart` | `ConstantTimeStringComparator` | Pure-Dart constant-time UTF-8 byte comparator preventing timing side channels on pairing tokens. |
| CREATE | `domain/models/jellyfin` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_quick_connect_initiation.dart` | `JellyfinQuickConnectInitiation` | Immutable initiation payload (`code`, `secret` redacted in `toString()`, `isAuthenticated`, `serverInfo`, `dateAddedUtc`). |
| CREATE | `domain/models/jellyfin` | `packages/openfin_core/lib/src/domain/models/jellyfin/jellyfin_quick_connect_poll_state.dart` | `JellyfinQuickConnectPollState` | Immutable poll snapshot (`code`, `isAuthenticated`, `secret` redacted in `toString()`). |
| CREATE | `domain/requests/jellyfin` | `packages/openfin_core/lib/src/domain/requests/jellyfin/initiate_jellyfin_quick_connect_request.dart` | `InitiateJellyfinQuickConnectRequest` | `BaseRequest` to start a Quick Connect session (`rawServerUrl`, `deviceId`). |
| CREATE | `domain/requests/jellyfin` | `packages/openfin_core/lib/src/domain/requests/jellyfin/poll_jellyfin_quick_connect_request.dart` | `PollJellyfinQuickConnectRequest` | `BaseRequest` to poll Quick Connect approval (`rawServerUrl`, redacted `secret`, `deviceId`). |
| CREATE | `domain/requests/jellyfin` | `packages/openfin_core/lib/src/domain/requests/jellyfin/authenticate_jellyfin_quick_connect_request.dart` | `AuthenticateJellyfinQuickConnectRequest` | `BaseRequest` to exchange approved `secret` for `AccessToken` (redacted `secret`). |
| MODIFY | `domain/services/jellyfin` | `packages/openfin_core/lib/src/domain/services/jellyfin/jellyfin_connection_service.dart` | `JellyfinConnectionService` | Add `initiateQuickConnect`, `pollQuickConnect`, and `authenticateWithQuickConnect`. |
| MODIFY | `data/services/jellyfin` | `packages/openfin_core/lib/src/data/services/jellyfin/unconfigured_jellyfin_connection_service.dart` | `UnconfiguredJellyfinConnectionService` | Implement safe `jellyfinConnectorNotConfigured` stubs for the 3 Quick Connect methods. |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_onboarding_capabilities.dart` | `CompanionOnboardingCapabilities` | Active feature-flag gates (`isWireguardEnabled`, `isJellyfinEnabled`, `isSeerrEnabled`) and initial TV locale (`en`/`fr`). |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_onboarding_session.dart` | `CompanionOnboardingSession` | Ephemeral LAN pairing session metadata (`sessionId`, `lanIpv4Address`, `port`, `pairingUrl`, `expiresAtUtc`; redacts token in `toString()`). |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_wireguard_submission.dart` | `CompanionWireguardSubmission` | Optional submitted WireGuard `.conf` text + optional profile label (`toString()` redacts config). |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_jellyfin_submission.dart` | `CompanionJellyfinSubmission` | Optional submitted Jellyfin Web/VPN URLs, `useSameUrlForVpn`, and optional `username`/`password` (redacted in `toString()`). |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_seerr_submission.dart` | `CompanionSeerrSubmission` | Optional submitted Seerr Web/VPN URLs, `useSameUrlForVpn`, `authMode`, and optional credentials (redacted in `toString()`). |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_submitted_payload.dart` | `CompanionSubmittedPayload` | Immutable validated companion submission combining WireGuard, Jellyfin, and Seerr sections. |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_apply_step_id.dart` | `CompanionApplyStepId` | Enum identifying automated apply steps (`wireguard`, `jellyfin`, `seerr`). |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_apply_step_status.dart` | `CompanionApplyStepStatus` | Enum (`pending`, `inProgress`, `succeeded`, `stagedAwaitingSignIn`, `skipped`, `failed`). |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_apply_phase.dart` | `CompanionApplyPhase` | Enum (`waitingForSubmission`, `applying`, `completed`, `expired`, `failed`). |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_apply_step_snapshot.dart` | `CompanionApplyStepSnapshot` | Immutable per-service progress snapshot (`stepId`, `status`, `messageKey`, optional `errorLocalizationKey`). |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_apply_progress_snapshot.dart` | `CompanionApplyProgressSnapshot` | Immutable aggregate progress payload mirrored to both TV UI and `GET /pair/<TOKEN>/status` JSON (zero secrets). |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_field_validation_error.dart` | `CompanionFieldValidationError` | Structured field-level validation error (`fieldKey`, `errorCode`, `localizationKey`) returned on HTTP `400`. |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_payload_validation_result.dart` | `CompanionPayloadValidationResult` | Outcome pairing either a normalized `CompanionSubmittedPayload` or unmodifiable `List<CompanionFieldValidationError>`. |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_submission_validator.dart` | `CompanionSubmissionValidator` | Pure-Dart parser & validator enforcing non-empty submission, disabled-integration rejection, `ADR-0005` HTTPS Web URLs, VPN URL rules (honoring newly submitted `.conf` `AllowedIPs`), and complete credential pairs. |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/companion_onboarding_server_event.dart` | `CompanionOnboardingServerEvent` | Concise sealed union (`CompanionPayloadSubmittedEvent`, `CompanionSessionExpiredEvent`, `CompanionAttemptLimitExceededEvent`, `CompanionServerStoppedEvent`). |
| CREATE | `domain/models/onboarding` | `packages/openfin_core/lib/src/domain/models/onboarding/wireguard_config_validator_callback.dart` | `WireguardConfigValidatorCallback` | Typedef for injecting `WireguardTunnelService.parseConfig` into companion validation without coupling. |
| CREATE | `domain/requests/onboarding` | `packages/openfin_core/lib/src/domain/requests/onboarding/start_companion_onboarding_request.dart` | `StartCompanionOnboardingRequest` | `BaseRequest` configuring TTL, max attempts, byte cap, capabilities, and WireGuard validator. |
| CREATE | `domain/requests/onboarding` | `packages/openfin_core/lib/src/domain/requests/onboarding/update_companion_apply_progress_request.dart` | `UpdateCompanionApplyProgressRequest` | `BaseRequest` pushing live `CompanionApplyProgressSnapshot` updates to the LAN portal. |
| CREATE | `domain/requests/onboarding` | `packages/openfin_core/lib/src/domain/requests/onboarding/stop_companion_onboarding_request.dart` | `StopCompanionOnboardingRequest` | `BaseRequest` immediately stopping the ephemeral LAN HTTP server and revoking its token. |
| CREATE | `domain/services/onboarding` | `packages/openfin_core/lib/src/domain/services/onboarding/companion_onboarding_server_service.dart` | `CompanionOnboardingServerService` | Pure-Dart domain service contract for the ephemeral Phone Companion LAN server. |
| CREATE | `data/services/onboarding` | `packages/openfin_core/lib/src/data/services/onboarding/unsupported_companion_onboarding_server_service.dart` | `UnsupportedCompanionOnboardingServerService` | Safe fallback (`isSupported == false`) used on Web and isolated tests. |
| MODIFY | `barrel` | `packages/openfin_core/lib/openfin_core.dart` | Barrel | Export all new public Quick Connect, Companion Onboarding, and Security symbols. |

### 3.2 `packages/openfin_connector_jellyfin`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `data/client` | `packages/openfin_connector_jellyfin/lib/src/data/client/jellyfin_api_paths.dart` | `JellyfinApiPaths` | Add relative paths `quickConnectEnabled`, `quickConnectInitiate`, `quickConnectConnect`, `authenticateWithQuickConnect`. |
| CREATE | `data/dtos` | `packages/openfin_connector_jellyfin/lib/src/data/dtos/jellyfin_quick_connect_result_dto.dart` | `JellyfinQuickConnectResultDto` | Validates and decodes Jellyfin Quick Connect JSON (`Code`, `Secret`, `Authenticated`, `DateAdded`). |
| CREATE | `data/mappers` | `packages/openfin_connector_jellyfin/lib/src/data/mappers/jellyfin_quick_connect_mapper.dart` | `JellyfinQuickConnectMapper` | Maps `JellyfinQuickConnectResultDto` to `JellyfinQuickConnectInitiation` and `JellyfinQuickConnectPollState`. |
| MODIFY | `data/services` | `packages/openfin_connector_jellyfin/lib/src/data/services/dio_jellyfin_connection_service.dart` | `DioJellyfinConnectionService` | Implement `initiateQuickConnect`, `pollQuickConnect`, and `authenticateWithQuickConnect` with subpath safety, disabled-server detection, and `404` expiry mapping. |

### 3.3 `packages/openfin_design_system`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `manifest` | `packages/openfin_design_system/pubspec.yaml` | — | Add pure-Dart `qr: ^3.0.2`. |
| CREATE | `tokens` | `packages/openfin_design_system/lib/src/tokens/glass_step_progress_state.dart` | `GlassStepProgressState` | Semantic step progress enum (`pending`, `inProgress`, `success`, `warning`, `error`, `skipped`). |
| CREATE | `components/feedback` | `packages/openfin_design_system/lib/src/components/feedback/glass_qr_code_painter.dart` | `GlassQrCodePainter` | Crisp pixel-aligned `CustomPainter` drawing pure-Dart `QrImage` modules with mandatory 4-module solid quiet zone. |
| CREATE | `components/feedback` | `packages/openfin_design_system/lib/src/components/feedback/glass_qr_code_card_widget.dart` | `GlassQrCodeCardWidget` | Zero-blur high-contrast QR container with guaranteed opaque `#FFFFFF` quiet zone, `#000000` modules, optional caption, and semantics. |
| CREATE | `components/feedback` | `packages/openfin_design_system/lib/src/components/feedback/glass_pairing_code_display_widget.dart` | `GlassPairingCodeDisplayWidget` | Zero-blur 10-foot legible large tabular-figures code banner with optional countdown pill and status message. |
| CREATE | `components/feedback` | `packages/openfin_design_system/lib/src/components/feedback/glass_step_progress_row_widget.dart` | `GlassStepProgressRowWidget` | Zero-blur reusable progress row displaying step state icon/spinner, title, detail copy, and trailing `GlassStatusBadgeWidget`. |
| MODIFY | `barrel` | `packages/openfin_design_system/lib/openfin_design_system.dart` | Barrel | Export the 4 new public primitives and `GlassStepProgressState`. |

### 3.4 `packages/features/feature_settings`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `domain/models` | `packages/features/feature_settings/lib/src/domain/models/staged_server_endpoints.dart` | `StagedServerEndpoints` | In-memory validated Web/VPN URL handoff model (never persisted as fake credentials). |
| CREATE | `domain/models` | `packages/features/feature_settings/lib/src/domain/models/jellyfin_quick_connect_code_formatter.dart` | `JellyfinQuickConnectCodeFormatter` | Formats raw 6-digit Quick Connect codes into spaced 10-foot legible groups (`482 915`). |
| CREATE | `data/companion` | `packages/features/feature_settings/lib/src/data/companion/companion_lan_ipv4_resolver.dart` | `CompanionLanIpv4Resolver` | Abstract interface for resolving active RFC 1918 LAN IPv4 address (test seam). |
| CREATE | `data/companion` | `packages/features/feature_settings/lib/src/data/companion/io_companion_lan_ipv4_resolver.dart` | `IoCompanionLanIpv4Resolver` | `dart:io` `NetworkInterface` resolver selecting RFC 1918 Wi-Fi/Ethernet IPv4 while excluding loopback/cellular/VPN/bridge interfaces. |
| CREATE | `data/companion` | `packages/features/feature_settings/lib/src/data/companion/companion_html_localization_bundle.dart` | `CompanionHtmlLocalizationBundle` | Embedded EN + FR translation dictionary serialized into the self-contained Companion HTML page (zero external dependencies). |
| CREATE | `data/companion` | `packages/features/feature_settings/lib/src/data/companion/companion_onboarding_html_renderer.dart` | `CompanionOnboardingHtmlRenderer` | Renders responsive, zero-CDN Dark Cinema Liquid Glass HTML/CSS/JS portal using CSS custom properties, dynamic capability sections, `.conf` file/paste upload, EN/FR switcher, and live status polling. |
| CREATE | `data/companion` | `packages/features/feature_settings/lib/src/data/companion/io_companion_onboarding_server_service.dart` | `IoCompanionOnboardingServerService` | Hardened `dart:io` `HttpServer` bound strictly to `<LAN_IP>:0` enforcing RFC 1918 peers, 256-bit constant-time token, single-use `POST`, 5-min TTL, `<= 64 KiB` cap, max 10 invalid attempts, security headers, and immediate post-delivery teardown. |
| CREATE | `data/companion` | `packages/features/feature_settings/lib/src/data/companion/companion_onboarding_server_service_factory.dart` | Conditional export | Exports `createDefaultCompanionOnboardingServerService` routing to IO or Web factory cleanly. |
| CREATE | `data/companion` | `packages/features/feature_settings/lib/src/data/companion/companion_onboarding_server_service_factory_io.dart` | `createDefaultCompanionOnboardingServerService` | Instantiates `IoCompanionOnboardingServerService` on native IO targets. |
| CREATE | `data/companion` | `packages/features/feature_settings/lib/src/data/companion/companion_onboarding_server_service_factory_web.dart` | `createDefaultCompanionOnboardingServerService` | Instantiates `UnsupportedCompanionOnboardingServerService` on Web targets. |
| CREATE | `presentation/state` | `packages/features/feature_settings/lib/src/presentation/state/jellyfin_quick_connect_phase.dart` | `JellyfinQuickConnectPhase` | Enum (`idle`, `initiating`, `waitingForApproval`, `authenticating`, `succeeded`, `expired`, `disabledOnServer`, `error`). |
| CREATE | `presentation/state` | `packages/features/feature_settings/lib/src/presentation/state/jellyfin_quick_connect_view_state.dart` | `JellyfinQuickConnectViewState` | Immutable Quick Connect UI state (intentionally omits raw `Secret`). |
| CREATE | `presentation/state` | `packages/features/feature_settings/lib/src/presentation/state/companion_onboarding_phase.dart` | `CompanionOnboardingPhase` | Enum (`idle`, `starting`, `waitingForPhone`, `applying`, `completed`, `expired`, `networkChanged`, `error`). |
| CREATE | `presentation/state` | `packages/features/feature_settings/lib/src/presentation/state/companion_onboarding_view_state.dart` | `CompanionOnboardingViewState` | Immutable Phone Companion UI state (session metadata, countdown, live step snapshots, `hasStagedJellyfinForQuickConnect`, error). |
| CREATE | `presentation/providers/onboarding` | `packages/features/feature_settings/lib/src/presentation/providers/onboarding/companion_onboarding_server_service_provider.dart` | `companionOnboardingServerServiceProvider` | Riverpod provider exposing `CompanionOnboardingServerService` (overridable in app bootstraps/tests). |
| CREATE | `presentation/providers/onboarding` | `packages/features/feature_settings/lib/src/presentation/providers/onboarding/jellyfin_quick_connect_notifier.dart` | `JellyfinQuickConnectNotifier` (+ `jellyfinQuickConnectProvider`) | Manages Quick Connect initiation, 3 s polling with transient-error tolerance, 5-min countdown, memory-only `Secret` wiping, fail-closed VPN gate, live flag kill-switch, and vault completion. |
| CREATE | `presentation/providers/onboarding` | `packages/features/feature_settings/lib/src/presentation/providers/onboarding/companion_onboarding_notifier.dart` | `CompanionOnboardingNotifier` (+ `companionOnboardingProvider`) | Orchestrates LAN server start/stop, LAN connectivity change listener, live flag kill-switch, automated WireGuard → Jellyfin → Seerr Apply & Connect pipeline, fail-closed VPN gating, URL staging, and immediate teardown. |
| CREATE | `presentation/widgets/onboarding` | `packages/features/feature_settings/lib/src/presentation/widgets/onboarding/companion_onboarding_banner_card_widget.dart` | `CompanionOnboardingBannerCardWidget` | Reusable zero-blur Glass **"Configure from Phone (QR)"** CTA card mounted across Settings → Integrations, unconfigured Jellyfin/Seerr TV panels, and WireGuard setup. |
| CREATE | `presentation/widgets/onboarding` | `packages/features/feature_settings/lib/src/presentation/widgets/onboarding/companion_qr_pairing_content_widget.dart` | `CompanionQrPairingContentWidget` | Adaptive QR + readable fallback URL + countdown + LAN privacy notice + troubleshooting hint view inside the pairing modal. |
| CREATE | `presentation/widgets/onboarding` | `packages/features/feature_settings/lib/src/presentation/widgets/onboarding/companion_apply_progress_content_widget.dart` | `CompanionApplyProgressContentWidget` | Live multi-step `GlassStepProgressRowWidget` checklist and post-apply summary inside the pairing modal. |
| CREATE | `presentation/widgets/onboarding` | `packages/features/feature_settings/lib/src/presentation/widgets/onboarding/companion_onboarding_dialog_widget.dart` | `CompanionOnboardingDialogWidget` | Elevated `GlassModalDialogWidget` coordinating the full Phone Companion pairing lifecycle, `BACK`/Cancel teardown, background observer, and Quick Connect handoff button. |
| CREATE | `presentation/widgets/onboarding` | `packages/features/feature_settings/lib/src/presentation/widgets/onboarding/jellyfin_quick_connect_dialog_widget.dart` | `JellyfinQuickConnectDialogWidget` | Elevated `GlassModalDialogWidget` presenting the 10-foot 6-digit Quick Connect code, countdown, live status, disabled-server fallback notice, expiry regeneration, and `BACK`/background cancellation. |
| MODIFY | `module` | `packages/features/feature_settings/lib/src/module/settings_module_manifest.dart` | `SettingsModuleManifest` | Register `capability.onboarding.phone_companion` (platform default `true` on TV, `false` on mobile/desktop, `nativeOnly`) and `capability.jellyfin.quick_connect` (`all`, default `true`). |
| MODIFY | `presentation/state` | `packages/features/feature_settings/lib/src/presentation/state/feature_flags_view_state.dart` | `FeatureFlagsViewState` | Update `areAllDefaults` to compare against `flagState.defaultEnabledOnActivePlatform`. |
| MODIFY | `presentation/state` | `packages/features/feature_settings/lib/src/presentation/state/jellyfin_connection_view_state.dart` | `JellyfinConnectionViewState` | Add optional in-memory `StagedServerEndpoints? stagedEndpoints`. |
| MODIFY | `presentation/state` | `packages/features/feature_settings/lib/src/presentation/state/seerr_connection_view_state.dart` | `SeerrConnectionViewState` | Add optional in-memory `StagedServerEndpoints? stagedEndpoints`. |
| MODIFY | `presentation/providers/integrations` | `packages/features/feature_settings/lib/src/presentation/providers/integrations/jellyfin_connection_notifier.dart` | `JellyfinConnectionNotifier` | Add `stageOnboardingEndpoints`, `clearStagedEndpoints`, `prepareQuickConnectContext`, and `completeQuickConnectAuthentication`. |
| MODIFY | `presentation/providers/integrations` | `packages/features/feature_settings/lib/src/presentation/providers/integrations/seerr_connection_notifier.dart` | `SeerrConnectionNotifier` | Add `stageOnboardingEndpoints` and `clearStagedEndpoints`. |
| MODIFY | `presentation/providers/integrations` | `packages/features/feature_settings/lib/src/presentation/providers/integrations/network_transport_notifier.dart` | `NetworkTransportNotifier` | Add `importAndActivateVpnForCompanion` and `ensureVpnConnectedForCompanion` returning structured `{didSucceed, error}` outcomes. |
| MODIFY | `presentation/widgets/integrations` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/settings_integrations_detail_view.dart` | `SettingsIntegrationsDetailView` | Surface D-Pad-focused `CompanionOnboardingBannerCardWidget` at top of Integrations when `capability.onboarding.phone_companion` is enabled (and pass Quick Connect handoff callback to switch to Jellyfin tab + open Quick Connect dialog). |
| MODIFY | `presentation/widgets/integrations/network` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/network/network_transport_integration_section_widget.dart` | `NetworkTransportIntegrationSectionWidget` | Inject **"Configure from Phone (QR)"** `GlassActionTileWidget` into `WireguardSetupMethodsGridWidget.additionalMethodTiles` when `capability.onboarding.phone_companion` is enabled. |
| MODIFY | `presentation/widgets/integrations` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/jellyfin_integration_section_widget.dart` | `JellyfinIntegrationSectionWidget` | Wire Quick Connect dialog trigger, staged URL pre-fill, VPN-not-connected deep link to Network tab, and TV unconfigured `CompanionOnboardingBannerCardWidget`. |
| MODIFY | `presentation/widgets/integrations` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/jellyfin_connection_form_widget.dart` | `JellyfinConnectionFormWidget` | Support `stagedEndpoints` pre-fill and Quick Connect CTA (primary D-Pad button on TV, secondary button on Mobile/Desktop, gated by `capability.jellyfin.quick_connect`). |
| MODIFY | `presentation/widgets/integrations` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/seerr_integration_section_widget.dart` | `SeerrIntegrationSectionWidget` | Wire `stagedEndpoints` pre-fill and TV unconfigured `CompanionOnboardingBannerCardWidget`. |
| MODIFY | `presentation/widgets/integrations` | `packages/features/feature_settings/lib/src/presentation/widgets/integrations/seerr_connection_form_widget.dart` | `SeerrConnectionFormWidget` | Support `stagedEndpoints` pre-fill alongside `initialCredentials`. |
| MODIFY | `l10n` | `packages/features/feature_settings/lib/src/l10n/feature_flag_label_resolver.dart` | `FeatureFlagLabelResolver` | Add localized title/description resolution for the 2 new capability flags. |
| MODIFY | `l10n` | `packages/features/feature_settings/lib/src/l10n/settings_error_message_resolver.dart` | `SettingsErrorMessageResolver` | Resolve the 9 new Quick Connect & Companion Onboarding error keys. |
| MODIFY | `l10n` | `packages/features/feature_settings/lib/src/l10n/app_en.arb` & `app_fr.arb` (+ regenerated `generated/*.dart`) | `FeatureSettingsLocalizations` | Complete EN + FR copy for Quick Connect, Companion Onboarding, flags, and errors. |
| MODIFY | `barrel` | `packages/features/feature_settings/lib/feature_settings.dart` | Barrel | Export `companionOnboardingServerServiceProvider`, `companionOnboardingProvider`, `jellyfinQuickConnectProvider`, `createDefaultCompanionOnboardingServerService`, and view states needed by app shells. |

### 3.5 `apps/openfin_tv` & `apps/openfin_mobile`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `app` | `apps/openfin_tv/lib/src/app/openfin_tv_bootstrap.dart` | `OpenfinTvBootstrap` | Accept optional `companionOnboardingServerService`, wire default IO service with `ref.onDispose` stop cleanup. |
| MODIFY | `app` | `apps/openfin_tv/lib/src/app/openfin_tv_app.dart` | `OpenfinTvApp` | Trigger immediate Companion server teardown & Quick Connect secret wipe on `AppLifecycleState.paused`/`detached`. |
| MODIFY | `l10n` | `apps/openfin_tv/lib/src/l10n/tv_error_message_resolver.dart` + `app_en.arb` / `app_fr.arb` | `TvErrorMessageResolver` | Map all 9 new error localization keys in EN + FR. |
| MODIFY | `app` | `apps/openfin_mobile/lib/src/app/openfin_mobile_bootstrap.dart` | `OpenfinMobileBootstrap` | Accept optional `companionOnboardingServerService`, wire default IO service with `ref.onDispose` stop cleanup. |
| MODIFY | `app` | `apps/openfin_mobile/lib/src/app/openfin_mobile_app.dart` | `OpenfinMobileApp` | Trigger immediate Companion server teardown & Quick Connect secret wipe on `AppLifecycleState.paused`/`detached`. |
| MODIFY | `l10n` | `apps/openfin_mobile/lib/src/l10n/openfin_error_message_resolver.dart` + `app_en.arb` / `app_fr.arb` | `OpenfinErrorMessageResolver` | Map all 9 new error localization keys in EN + FR. |
| CREATE | `docs/adr` | `docs/adr/0017-tv-quick-connect-and-lan-companion-onboarding-portal.md` | `ADR-0017` | Record LAN pairing security boundary, Quick Connect protocol invariants, platform default overrides, and `qr` dependency. |

---

## 4. Plugins, Feature Flags & UI Slots

### Registered Feature Flags (in `SettingsModuleManifest`)
1. **`FeatureFlagIds.capabilityOnboardingPhoneCompanion`** (`'capability.onboarding.phone_companion'`):
   - `scope`: `FeatureFlagScope.capability`
   - `lifecycle`: `FeatureFlagLifecycle.permanent`
   - `defaultEnabled`: `false`
   - `platformDefaultOverrides`: `const <OpenfinAppPlatform, bool>{OpenfinAppPlatform.tv: true}`
   - `supportedPlatforms`: `OpenfinAppPlatform.nativeOnly` (`mobile`, `tv`, `desktop` — hidden and locked inert on `web`)
   - `dependsOnFlags`: `const <String>[FeatureFlagIds.moduleSettings]`
   - **Live hot-toggle behavior (`ON ↔ OFF`):**
     - Reactive `featureFlagsProvider` selectors immediately show/hide `CompanionOnboardingBannerCardWidget` in Settings → Integrations, unconfigured Jellyfin/Seerr TV panels, and the WireGuard setup tile.
     - `CompanionOnboardingNotifier` listens to the flag and, on `ON → OFF`, immediately invokes `stopSession(reason: 'feature_flag_disabled')`, revoking the 256-bit token and closing the HTTP socket.
2. **`FeatureFlagIds.capabilityJellyfinQuickConnect`** (`'capability.jellyfin.quick_connect'`):
   - `scope`: `FeatureFlagScope.capability`
   - `lifecycle`: `FeatureFlagLifecycle.permanent`
   - `defaultEnabled`: `true`
   - `supportedPlatforms`: `OpenfinAppPlatform.all`
   - `dependsOnFlags`: `const <String>[FeatureFlagIds.settingsIntegrationJellyfin]`
   - **Live hot-toggle behavior (`ON ↔ OFF`):**
     - Immediately shows/hides **Sign in with Quick Connect** inside `JellyfinConnectionFormWidget` and the post-Companion Quick Connect shortcut.
     - `JellyfinQuickConnectNotifier` listens to the flag and, on `ON → OFF`, immediately cancels timers, wipes `_activeSecret = null`, and closes any active session without touching standard password login.

### UI Slots & Seams Used
- **`UiSlotIds.settingsIntegrations`**: Existing sections (`networkTransportIntegrationSectionId`, `jellyfinIntegrationSectionId`, `seerrIntegrationSectionId`) remain independently wrapped in `ModuleErrorBoundaryWidget` inside `SettingsIntegrationsDetailView`.
- **Lot 1 Seam Extended:** `WireguardSetupMethodsGridWidget.additionalMethodTiles` receives the **"Configure from Phone (QR)"** `GlassActionTileWidget` when `capability.onboarding.phone_companion` is active.
- **No new Level-1 dock/rail destinations or GoRouter routes required** — both onboarding flows run as focused, modal Glass overlays that unwind cleanly through `OpenfinTvModularShellPage`'s existing 5-layer `BACK` contract (Layer 2: Dialogs pop before shell content/rail).

### Error Boundary & Offline / Fail-Closed Handling
- Both modal dialogs (`JellyfinQuickConnectDialogWidget` and `CompanionOnboardingDialogWidget`) wrap their body content in `ModuleErrorBoundaryWidget` so an unexpected widget error renders a Glass recovery fallback instead of crashing Settings.
- **Offline / No LAN IPv4:** Companion pairing fails closed with localized Wi-Fi/Ethernet notice + **Retry** (never binds `0.0.0.0`).
- **Fail-Closed VPN Gate:** When `VPN` transport mode is active and WireGuard tunnel is disconnected/handshake-failed, Quick Connect refuses outbound traffic and links directly to **Network & VPN**; Companion Apply marks dependent Jellyfin/Seerr auth steps `skipped` while preserving staged URLs in memory.

---

## 5. Glass Design System, Reusable Components & Localization (EN + FR)

### Design System Primitives Reused
- `GlassModalDialogWidget` (`GlassSurfaceLevel.elevated`)
- `GlassCardWidget`, `GlassSurfaceWidget` (`enableBlur: false` for all inner cards/rows)
- `GlassSectionHeaderWidget`, `GlassStatusBadgeWidget`, `GlassNoticeBannerWidget`, `GlassCompactNoticeStripWidget`
- `GlassActionButtonWidget` (with `autofocus` for 10-foot D-Pad primary actions), `GlassActionTileWidget`
- `GlassFocusFrameWidget`, `GlassTvOverscanFrameWidget`, `OpenfinLayoutScope` (`OpenfinFormFactor.tv` vs `touch`)
- Tokens: `OpenfinSpacing`, `OpenfinRadius`, `OpenfinGlassThemeExtension`, `GlassStatusTone`, `GlassButtonVariant`

### New Reusable Widgets Extracted (`>= 3` or Non-Unique Vocation)
| Widget Class | Placement | Extraction Rationale |
| :--- | :--- | :--- |
| `GlassQrCodeCardWidget` (+ `GlassQrCodePainter`) | `packages/openfin_design_system` | Non-unique vocation: domain-agnostic scannable QR display with solid 4-module quiet zone (`#FFFFFF` / `#000000`) usable across any pairing/share flow. |
| `GlassPairingCodeDisplayWidget` | `packages/openfin_design_system` | Non-unique vocation: 10-foot legible large grouped device-code display with countdown/status badge. |
| `GlassStepProgressRowWidget` (+ `GlassStepProgressState`) | `packages/openfin_design_system` | **Rule of Three (`>= 3`):** Rendered 3 times (WireGuard, Jellyfin, Seerr) AND domain-agnostic for any multi-step async pipeline. |
| `CompanionOnboardingBannerCardWidget` | `packages/features/feature_settings/.../widgets/onboarding/` | **Rule of Three (`>= 3`):** Mounted across Settings → Integrations header and unconfigured Jellyfin/Seerr TV panels. |
| `CompanionQrPairingContentWidget` & `CompanionApplyProgressContentWidget` | `packages/features/feature_settings/.../widgets/onboarding/` | Clean decomposition keeping `CompanionOnboardingDialogWidget.build()` well under 80 lines (zero `Widget _build...()` helper methods). |

### GPU Blur Budget & Accessibility Check
- **Blur Budget (`<= 2` active `BackdropFilter` layers):**
  - `Layer 0`: `GlassAmbientBackdropWidget` (0 blur)
  - `Layer 1`: Underlying Settings pane (`regular`)
  - `Layer 2`: `GlassModalDialogWidget` (`elevated`) — **0** additional `BackdropFilter` layers inside `GlassQrCodeCardWidget`, `GlassPairingCodeDisplayWidget`, `GlassStepProgressRowWidget`, or `CompanionOnboardingBannerCardWidget`.
- **Reduced Transparency & Reduced Motion:**
  - `GlassQrCodeCardWidget` always renders an opaque `#FFFFFF` quiet zone and `#000000` modules (never translucent) for reliable phone camera scanning across all brightness/transparency modes.
  - All other surfaces honor `context.isReducedTransparencyActive`, and `GlassFocusFrameWidget` suppresses scale animation under Reduced Motion.
- **Companion HTML CSS Variables:**
  - Uses centralized `:root { --openfin-bg; --openfin-surface; --openfin-surface-border; --openfin-primary; --openfin-text; --openfin-text-muted; --openfin-success; --openfin-warning; --openfin-danger; --openfin-radius-md; --openfin-radius-lg; --openfin-space-sm; --openfin-space-md; --openfin-space-lg; }` aligned with Dark Cinema Liquid Glass tokens (zero inline ad-hoc hex colors in rules).

### New l10n Keys (EN + FR)
Added simultaneously in `feature_settings` (`app_en.arb` + `app_fr.arb`), `apps/openfin_tv` (`app_en.arb` + `app_fr.arb` for error keys), `apps/openfin_mobile` (`app_en.arb` + `app_fr.arb` for error keys), and `CompanionHtmlLocalizationBundle` (embedded EN + FR portal dictionary):
- **Feature Flag Labels (4 keys):**
  - `flagCapabilityOnboardingPhoneCompanionTitle` / `Description`
  - `flagCapabilityJellyfinQuickConnectTitle` / `Description`
- **Quick Connect UI (~18 keys):**
  - `jellyfinQuickConnectButton`, `jellyfinQuickConnectDialogTitle`, `jellyfinQuickConnectInstructions`, `jellyfinQuickConnectServerLabel`, `jellyfinQuickConnectWaitingStatus`, `jellyfinQuickConnectAuthenticatingStatus`, `jellyfinQuickConnectRetryingStatus`, `jellyfinQuickConnectCountdownLabel`, `jellyfinQuickConnectExpiredTitle`, `jellyfinQuickConnectExpiredMessage`, `jellyfinQuickConnectGenerateNewButton`, `jellyfinQuickConnectDisabledTitle`, `jellyfinQuickConnectDisabledMessage`, `jellyfinQuickConnectUsePasswordButton`, `jellyfinQuickConnectVpnRequiredTitle`, `jellyfinQuickConnectVpnRequiredMessage`, `jellyfinQuickConnectOpenNetworkButton`, `jellyfinQuickConnectUrlRequiredHintTv`
- **Phone Companion UI (~32 keys):**
  - `companionOnboardingBannerTitle`, `companionOnboardingBannerSubtitle`, `companionOnboardingActionLabel`, `companionOnboardingWireguardTileTitle`, `companionOnboardingWireguardTileSubtitle`, `companionOnboardingDialogTitle`, `companionOnboardingStartingMessage`, `companionOnboardingScanInstructions`, `companionOnboardingFallbackUrlLabel`, `companionOnboardingCountdownLabel`, `companionOnboardingPrivacyNotice`, `companionOnboardingLanHint`, `companionOnboardingRegenerateButton`, `companionOnboardingCancelButton`, `companionOnboardingDoneButton`, `companionOnboardingRetryButton`, `companionOnboardingContinueQuickConnectButton`, `companionOnboardingExpiredTitle`, `companionOnboardingExpiredMessage`, `companionOnboardingNetworkChangedTitle`, `companionOnboardingNetworkChangedMessage`, `companionOnboardingApplyingTitle`, `companionOnboardingCompletedTitle`, `companionOnboardingPartialSuccessTitle`, `companionOnboardingStepWireguardTitle`, `companionOnboardingStepJellyfinTitle`, `companionOnboardingStepSeerrTitle`, `companionOnboardingStepPending`, `companionOnboardingStepInProgress`, `companionOnboardingStepConnected`, `companionOnboardingStepStagedQuickConnect`, `companionOnboardingStepStagedSignIn`, `companionOnboardingStepSkippedVpn`, `companionOnboardingStepFailed`
- **Error Messages (9 keys across `feature_settings`, `openfin_tv`, `openfin_mobile`):**
  - `errorJellyfinQuickConnectDisabled`, `errorJellyfinQuickConnectExpired`, `errorJellyfinQuickConnectFailed`, `errorCompanionOnboardingUnsupported`, `errorCompanionOnboardingNoLocalNetwork`, `errorCompanionOnboardingServerStartFailed`, `errorCompanionOnboardingSessionExpired`, `errorCompanionOnboardingNetworkChanged`, `errorCompanionOnboardingInvalidPayload`
- **Companion HTML Portal Embedded Dictionary (EN + FR):**
  - Page title, language toggle (`EN` / `FR`), privacy banner, WireGuard section (`.conf` file upload button, paste field, profile label), Jellyfin section (Web URL, *"Use same URL over VPN"* switch, VPN URL, optional Username/Password + Quick Connect tip), Seerr section (Web URL, *"Use same URL over VPN"* switch, VPN URL, Auth Mode selector `Jellyfin Account` / `Local Seerr Account`, Identifier/Email, Password), Submit button, inline field validation messages, live step status labels, and completion notice.

---

## 6. Documentation Plan

### Package `README.md` Updates
- `packages/openfin_core/README.md`: Document platform-aware flag default overrides, Quick Connect contracts, and Companion Onboarding contracts.
- `packages/openfin_connector_jellyfin/README.md`: Document Quick Connect endpoints (`QuickConnect/Enabled`, `QuickConnect/Initiate`, `QuickConnect/Connect`, `Users/AuthenticateWithQuickConnect`).
- `packages/openfin_design_system/README.md`: Document `qr` dependency and new primitives (`GlassQrCodeCardWidget`, `GlassPairingCodeDisplayWidget`, `GlassStepProgressRowWidget`).
- `packages/features/feature_settings/README.md`: Document `capability.onboarding.phone_companion`, `capability.jellyfin.quick_connect`, ephemeral LAN Companion server architecture, and Quick Connect orchestration.
- `apps/openfin_tv/README.md` & `apps/openfin_mobile/README.md`: Document Companion service wiring and app-backgrounding teardown hooks.

### Architecture Decision Record
- Create `docs/adr/0017-tv-quick-connect-and-lan-companion-onboarding-portal.md` (Status: `Accepted`, Linked Issue: `#62`).

### Complex Logic Requiring Detailed Inline Comments (`WHY` + Step-by-Step + Edge Cases)
1. `IoCompanionOnboardingServerService`: 7-gate security pipeline (RFC 1918 bind, RFC 1918 peer check, constant-time 256-bit token match, streaming `<= 64 KiB` body cap, bounded 10-attempt `400` validation before `410` lockout, single-use `POST` token flip, bounded read-only `/status` delivery + immediate `<= 5 s` teardown).
2. `CompanionOnboardingNotifier`: Deterministic `Save → Switch Transport → Verify Handshake → Fail-Closed Gate → Jellyfin/Seerr Auth or URL Staging → Quick Connect Handoff` pipeline and memory scrubbing.
3. `JellyfinQuickConnectNotifier`: Generation-epoch race protection, 3 s polling with transient single-poll timeout tolerance, memory-only `Secret` lifecycle, and dual-URL vault persistence without persisting ephemeral loopback URLs.
4. `PersistentFeatureFlagService`: Platform default override resolution and clean override pruning without triggering false "Reset to Defaults" dirty states.

---

## 7. Targeted Test Plan

All tests mirror `lib/src/...` paths in `test/...`, use `<TestedClassName>Test` root groups, follow `<method>_[<case>_]<expectedResult>` naming, and carry explicit `// Context:` and `// Expected result:` comments above every test.

### 7.1 Unit Tests
1. **`packages/openfin_core/test/domain/models/feature_flags/feature_flag_definition_test.dart`** *(update)*:
   - `resolveDefaultEnabled_withPlatformOverride_returnsOverrideForTargetPlatform`
   - `resolveDefaultEnabled_withoutOverride_fallsBackToDefaultEnabled`
   - `resolveDefaultEnabled_unsupportedPlatform_returnsFalse`
2. **`packages/openfin_core/test/data/services/feature_flags/persistent_feature_flag_service_test.dart`** *(update)*:
   - `getFeatureFlags_tvPlatformOverride_resolvesTrueByDefaultAndCleanDefaultState`
   - `getFeatureFlags_mobilePlatform_resolvesFalseByDefaultForPhoneCompanion`
   - `getFeatureFlags_webPlatform_hidesAndDisablesNativeOnlyFlag`
   - `setFeatureFlag_matchingPlatformDefault_prunesRedundantStorageOverride`
3. **`packages/openfin_core/test/domain/models/credentials/openfin_server_url_validator_test.dart`** *(update)*:
   - `redactCompanionPairingToken_masks64HexPairingSegment`
   - `redactCapabilityTokens_masksBridgeCastAndPairingTokens`
4. **`packages/openfin_core/test/domain/models/security/constant_time_string_comparator_test.dart`** *(new)*:
   - `equals_matchingTokens_returnsTrue`
   - `equals_differentTokensOrLengths_returnsFalse`
5. **`packages/openfin_core/test/domain/models/onboarding/companion_submission_validator_test.dart`** *(new)*:
   - `validate_emptyPayload_returnsValidationError`
   - `validate_cleartextHttpWebUrl_returnsInsecureHttpFieldError`
   - `validate_wireguardWithVpnUrlInNewAllowedIps_returnsNormalizedPayload`
   - `validate_partialCredentialsMissingPassword_returnsFieldError`
   - `validate_disabledIntegrationSubmitted_returnsRejectedFieldError`
   - `validate_validFullPayload_normalizesUrlsAndRedactsSecretsInToString`
6. **`packages/openfin_connector_jellyfin/test/data/services/dio_jellyfin_connection_service_test.dart`** *(update)*:
   - `initiateQuickConnect_enabledServerWithSubpath_returnsCodeAndRedactedSecret`
   - `initiateQuickConnect_disabledOnServer_returnsQuickConnectDisabledError`
   - `initiateQuickConnect_uninitializedServer_failsFastWithNotInitializedError`
   - `initiateQuickConnect_cleartextHttpUrl_returnsInsecureHttpRejected`
   - `pollQuickConnect_pendingThenAuthenticated_returnsPollState`
   - `pollQuickConnect_http404Expired_returnsNotFoundQuickConnectExpired`
   - `authenticateWithQuickConnect_approvedSecret_returnsPasswordlessCredentials`
7. **`packages/features/feature_settings/test/data/companion/io_companion_onboarding_server_service_test.dart`** *(new)*:
   - `startSession_noRfc1918Interface_returnsNoLocalNetworkFailure`
   - `httpGetPortal_validToken_returnsZeroCdnHtmlWithSecurityHeaders`
   - `httpRequest_invalidToken_returns403WithoutStateDisclosure`
   - `httpRequest_nonRfc1918Peer_returns403Forbidden`
   - `httpPostSubmit_oversizedBody_returns413PayloadTooLarge`
   - `httpPostSubmit_invalidPayload_returns400AndRevokesAfter10Attempts`
   - `httpPostSubmit_validPayload_returns202AndRejectsReplayWith410`
   - `httpGetStatus_completedProgress_deliversFinalSnapshotAndTearsDownServer`
   - `sessionTtl_expired_shutsDownServerAndEmitsExpiredEvent`
8. **`packages/features/feature_settings/test/data/companion/companion_onboarding_html_renderer_test.dart`** *(new)*:
   - `render_containsZeroExternalUrlsAndIncludesEnFrDictionary`
   - `render_disabledWireguardCapability_omitsWireguardSection`
9. **`packages/features/feature_settings/test/presentation/providers/onboarding/jellyfin_quick_connect_notifier_test.dart`** *(new)*:
   - `startQuickConnect_approvedAfterTransientPollTimeout_persistsVaultCredentialsAndWipesSecret`
   - `startQuickConnect_vpnDisconnected_blocksOutboundTrafficFailClosed`
   - `startQuickConnect_disabledOnServer_transitionsToDisabledOnServer`
   - `cancelSession_orFlagDisabledLive_stopsPollingAndWipesSecret`
   - `countdownExpiry_reachesZero_transitionsToExpiredAndWipesSecret`
10. **`packages/features/feature_settings/test/presentation/providers/onboarding/companion_onboarding_notifier_test.dart`** *(new)*:
    - `applySubmission_wireguardJellyfinSeerr_savesConnectsAndReportsLiveSteps`
    - `applySubmission_jellyfinUrlOnly_stagesUrlWithoutFakeTokenAndEnablesQuickConnectHandoff`
    - `applySubmission_wireguardHandshakeFailed_skipsJellyfinSeerrFailClosedAndStagesUrls`
    - `applySubmission_vpnOnlyUrlWithoutProfile_failsWireguardAndSkipsAuth`
    - `featureFlagToggledOffLive_orNetworkChanged_immediatelyStopsServerAndRevokesToken`

### 7.2 Widget Tests
1. **`packages/openfin_design_system/test/components/feedback/glass_qr_code_card_widget_test.dart`** *(new)*:
   - `build_validData_rendersQrPainterWithOpaqueQuietZone`
   - `build_reducedTransparency_preservesHighContrastQrSurface`
2. **`packages/openfin_design_system/test/components/feedback/glass_pairing_code_display_widget_test.dart`** *(new)*:
   - `build_displaysFormattedCodeCountdownAndStatus`
3. **`packages/openfin_design_system/test/components/feedback/glass_step_progress_row_widget_test.dart`** *(new)*:
   - `build_rendersStatusBadgeAndProgressIndicatorPerState`
4. **`packages/features/feature_settings/test/presentation/widgets/onboarding/jellyfin_quick_connect_dialog_widget_test.dart`** *(new)*:
   - `build_waitingState_displaysGrouped6DigitCodeCountdownAndCancel`
   - `build_disabledOnServer_rendersFallbackToPasswordLogin`
   - `build_expiredState_offersGenerateNewCode`
5. **`packages/features/feature_settings/test/presentation/widgets/onboarding/companion_onboarding_dialog_widget_test.dart`** *(new)*:
   - `build_waitingState_rendersQrCodeFallbackUrlAndPrivacyNotice`
   - `build_completedWithStagedJellyfinUrl_showsAutofocusedQuickConnectHandoffButton`
   - `build_errorInChild_caughtByModuleErrorBoundary`
6. **`packages/features/feature_settings/test/presentation/widgets/integrations/settings_integrations_onboarding_test.dart`** *(new)*:
   - `build_tvPlatformDefaults_showsPhoneCompanionBannerWireguardTileAndPrimaryQuickConnect`
   - `build_mobilePlatformDefaults_hidesPhoneCompanionAndShowsSecondaryQuickConnect`
   - `hotToggle_phoneCompanionAndQuickConnectFlags_updatesUiLiveWithoutErrors`
7. **`apps/openfin_tv/test/`** *(update existing shell/settings smoke tests & test fakes)*:
   - Update existing test fakes implementing `JellyfinConnectionService` across `feature_settings`, `apps/openfin_tv`, and `apps/openfin_mobile` to include the 3 Quick Connect methods.
   - Verify `OpenfinTvBootstrap` resolves `capability.onboarding.phone_companion == true` by default while `OpenfinMobileBootstrap` resolves `false`, and verify `AppLifecycleState.paused` tears down active companion onboarding cleanly.

---

## 8. Execution Order

1. **Step 1 — `packages/openfin_core` Contracts & Platform-Aware Flag Defaults:**
   - Extend `OpenfinAppPlatform`, `FeatureFlagDefinition`, `FeatureFlagState`, `PersistentFeatureFlagService`, `FeatureFlagIds`, `OpenfinErrorCodes`, `OpenfinErrorLocalizationKeys`, `OpenfinServerUrlValidator`, and `JellyfinConnectionService` / `UnconfiguredJellyfinConnectionService`.
   - Create `ConstantTimeStringComparator`, all Quick Connect and Companion Onboarding models, `BaseRequest` subclasses, `CompanionSubmissionValidator`, `CompanionOnboardingServerService`, and `UnsupportedCompanionOnboardingServerService`.
   - Export through `packages/openfin_core/lib/openfin_core.dart` and verify `dart test` in `openfin_core`.
2. **Step 2 — `packages/openfin_design_system` Primitives:**
   - Add `qr: ^3.0.2` to `packages/openfin_design_system/pubspec.yaml` and run `melos bootstrap`.
   - Implement `GlassStepProgressState`, `GlassQrCodePainter`, `GlassQrCodeCardWidget`, `GlassPairingCodeDisplayWidget`, and `GlassStepProgressRowWidget`.
   - Export through `packages/openfin_design_system/lib/openfin_design_system.dart`.
3. **Step 3 — `packages/openfin_connector_jellyfin` Quick Connect Implementation:**
   - Update `JellyfinApiPaths`, add `JellyfinQuickConnectResultDto` and `JellyfinQuickConnectMapper`, and implement `initiateQuickConnect`, `pollQuickConnect`, and `authenticateWithQuickConnect` in `DioJellyfinConnectionService`.
4. **Step 4 — `packages/features/feature_settings` Companion Server, Notifiers, UI & Localization:**
   - Implement `data/companion/` (`IoCompanionLanIpv4Resolver`, `CompanionHtmlLocalizationBundle`, `CompanionOnboardingHtmlRenderer`, `IoCompanionOnboardingServerService`, conditional IO/Web factory).
   - Update `FeatureFlagsViewState`, `SettingsModuleManifest`, `JellyfinConnectionNotifier`, `SeerrConnectionNotifier`, `NetworkTransportNotifier`, and implement `JellyfinQuickConnectNotifier` & `CompanionOnboardingNotifier`.
   - Build all `presentation/widgets/onboarding/` dialogs/cards and wire entry points into `SettingsIntegrationsDetailView`, `NetworkTransportIntegrationSectionWidget`, `JellyfinIntegrationSectionWidget`, `JellyfinConnectionFormWidget`, `SeerrIntegrationSectionWidget`, and `SeerrConnectionFormWidget`.
   - Add complete EN + FR translations (`app_en.arb`, `app_fr.arb`), update `FeatureFlagLabelResolver` & `SettingsErrorMessageResolver`, and run `flutter gen-l10n`.
5. **Step 5 — `apps/openfin_tv` & `apps/openfin_mobile` Composition Wiring & ADR:**
   - Wire `companionOnboardingServerServiceProvider` and lifecycle background teardown hooks in both shells; update app error resolvers + EN/FR ARB files.
   - Author `docs/adr/0017-tv-quick-connect-and-lan-companion-onboarding-portal.md` and update touched package `README.md` files.
6. **Step 6 — Tests & Mandatory Quality Gates:**
   - Implement all targeted unit and widget tests (and update existing `JellyfinConnectionService` test fakes).
   - Run and verify 100% green: `melos run verify:boundaries`, `melos run format:check`, `melos run analyze`, and `melos run test`.
