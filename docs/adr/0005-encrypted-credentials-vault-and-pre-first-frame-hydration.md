# ADR 0005 — Encrypted Server Credentials Vault & Pre-First-Frame Hydration

- **Status**: Accepted
- **Date**: 2026-12-08
- **Issue**: [#5](https://github.com/NottarJohnny/Openfin/issues/5)

---

## Context

Following ADR 0004 (`#6`), Openfin persisted non-sensitive UI preferences (theme mode, 3-role accent palette, Reduced Transparency, language preference, and runtime feature flags) in `LocalKeyValueStore` (`SharedPreferences` on mobile) and hydrated them asynchronously via `Future.microtask` inside Riverpod notifiers after mounting Frame 1.

Two critical gaps remained before shipping real Jellyfin (`#8`) and Seerr (`#9`) server connectors:

1. **Encrypted Server Credentials Isolation**: Media server sessions require persisting bearer access tokens (Jellyfin) and session cookies or API credentials (Seerr). Storing these secrets in `LocalKeyValueStore` (`SharedPreferences`) would expose credentials in cleartext on disk and risk accidental erasure when resetting UI preferences. Furthermore, raw user passwords must never be persisted, and `openfin_core` + `feature_*` packages must remain 100% decoupled from platform keyring plugins.
2. **Eliminating Frame 1 Startup Flashes**: Hydrating preferences asynchronously via `Future.microtask` meant Frame 1 briefly mounted with default Dark Cinema crimson tokens, OS/default locale, 4 default dock items, and `/catalogue` before jumping on a subsequent frame to the user's saved Light mode, French locale, Reduced Transparency (`0` blur), or `/movies` initial route when `Catalogue` was disabled.

---

## Decision

1. **Type-Separated Pure-Dart Secret Storage & Device-Bound OS Keyring (`SecureKeyValueStore`)**:
   - Define `SecureKeyValueStore` (`readSecret`, `writeSecret`, `deleteSecret`) and `InMemorySecureKeyValueStore` in `openfin_core`, completely distinct at the type and method level from `LocalKeyValueStore` (`readString`, `writeString`, `remove`).
   - Implement `FlutterSecureStorageKeyValueStore` exclusively in the composition root (`apps/openfin_mobile`) backed by `flutter_secure_storage` with explicit device-bound hardening:
     - **Apple Keychain (`IOSOptions` & `MacOsOptions`)**: `KeychainAccessibility.unlocked_this_device` and `synchronizable: false` so bearer tokens and session cookies are accessible only while the physical device is unlocked and never sync across iCloud Keychain or migrate via encrypted/unencrypted device backups.
     - **Android Keystore / Tink (`AndroidOptions` & `AndroidManifest.xml`)**: isolated `storageNamespace: 'openfin_secure_vault_v1'` (`migrateWithBackup: true` for atomic key-rotation safety) paired with `android:allowBackup="false"` and `android:fullBackupContent="false"` in `AndroidManifest.xml` to exclude vault ciphertexts from ADB and Google cloud backups.
   - `openfin_core` and `feature_settings` remain free of platform plugin dependencies.

2. **Passwordless, Isolated `ServerCredentialsVaultService` & Mandatory HTTPS Transport (`https://` only)**:
   - Define immutable, passwordless credential models `JellyfinSessionCredentials` (`serverUrl`, `serverId`, `userId`, `deviceId`, `username`, `accessToken`) and `SeerrSessionCredentials` (`serverUrl`, `authMode` [`jellyfin` | `local`], `userId`, `username`, `sessionCredential`) whose `toString()` implementations redact secrets as `<redacted>`.
   - Define `OpenfinServerUrlValidator` (`isValidHttpsUrl`, `tryNormalizeBaseUrl`) to enforce and normalize **HTTPS-only (`https://`)** server base URLs — strictly rejecting cleartext `http://` and all non-HTTPS schemes, embedded `userInfo`, query strings, and fragments, while stripping trailing slashes. OS transport policies reinforce this defense-in-depth rule via `android:usesCleartextTraffic="false"` on Android and default App Transport Security (ATS) on iOS/macOS so bearer tokens and session cookies never traverse LAN or WAN in cleartext.
   - `EncryptedServerCredentialsVaultService` stores Jellyfin and Seerr sessions under isolated `OpenfinSecureStorageKeys` (`openfin.secure.jellyfin_session.v1` and `openfin.secure.seerr_session.v1`), validates inputs atomically (`ResultStatus.validationError`) before touching the keyring, distinguishes unconfigured (`null`) from corrupted JSON (`OPENFIN_SECURE_CREDENTIALS_CORRUPTED`), and never falls back to cleartext `LocalKeyValueStore` when the OS keyring is locked (`OPENFIN_SECURE_STORAGE_READ_FAILED` / `OPENFIN_SECURE_STORAGE_WRITE_FAILED`).

3. **Pre-First-Frame Hydration (`LocalStartupPreferencesHydrationService` & `OpenfinMobileBootstrap`)**:
   - Introduce `StartupPreferencesSnapshot`, `HydrateStartupPreferencesRequest`, and `LocalStartupPreferencesHydrationService` in `openfin_core` to load theme preferences, language preference, and feature flags in parallel prior to `runApp`, preserving per-group `ResultStatus.partialSuccess` corruption recovery errors.
   - `OpenfinMobileBootstrap.createRootScope` pre-creates and pre-warms `PersistentThemePreferencesService`, `PersistentLanguagePreferenceService`, and `PersistentFeatureFlagService`, runs `LocalStartupPreferencesHydrationService`, and injects the pre-warmed services alongside `startupPreferencesSnapshotProvider` into the root `ProviderScope`.
   - `ThemePreferencesNotifier`, `LanguagePreferenceNotifier`, and `FeatureFlagsNotifier` initialize synchronously on Frame 1 whenever `startupPreferencesSnapshotProvider` is non-null (without scheduling a duplicate microtask read), while retaining the `Future.microtask` fallback when `startupPreferencesSnapshotProvider` is `null` in standalone widget test harnesses.
   - `ShellErrorBannerWidget` dismisses startup `preferencesStorageCorrupted` notices across all affected preference groups in a single tap.

---

## Consequences

- **Positive**:
  - Zero authentication tokens, session cookies, or raw passwords ever touch `LocalKeyValueStore`, cloud backups, cross-device keychain sync, cleartext HTTP network links, or diagnostic logs; resetting appearance, language, or feature flags cannot disturb Jellyfin or Seerr sessions (and vice versa).
  - Cold starts paint Frame 1 immediately with the user's persisted theme, 3-role accent palette, `0`-blur Reduced Transparency setting, locale (`en` / `fr`), active Floating Glass Dock destinations, and resolved initial route across `compact`, `medium`, and `expanded` viewports.
  - Unblocks Phase 2 Issue `#8` (`openfin_connector_jellyfin`) and Issue `#9` (`openfin_connector_seerr`) with ready-to-consume typed `BaseRequest` / `BaseResult` vault contracts, HTTPS-only URL validation, and EN + FR error localizations.
- **Trade-offs**:
  - Self-hosted Jellyfin and Seerr instances must expose valid TLS endpoints (`https://`) — for example via a reverse proxy (Caddy, Traefik, Nginx + Let's Encrypt) or Tailscale HTTPS — because cleartext `http://` connections are intentionally blocked at both validator and OS transport layers.
  - `KeychainAccessibility.unlocked_this_device` (`synchronizable: false`) and `android:allowBackup="false"` require users to re-authenticate on a brand-new or factory-reset device rather than restoring bearer tokens from cloud backups.
  - `main()` awaits local `SharedPreferences` initialization and parallel local key-value reads before calling `runApp`; because all three reads hit already-loaded local `SharedPreferences` memory on mobile with zero network I/O, startup overhead is sub-millisecond while eliminating visible UI flashes.
