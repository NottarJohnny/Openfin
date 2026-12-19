# ADR-0014 — Native WireGuard Data-Plane, Wi-Fi/5G Resilience & App-Wide Efficiency Budgets

- **Status:** Accepted
- **Date:** 2026-12-19
- **Issue:** [#54 — perf(vpn): optimize WireGuard data-plane and audit app-wide efficiency without regressions](https://github.com/NottarJohnny/Openfin/issues/54)

---

## Context

`ADR-0013` established Openfin's isolated userspace WireGuard tunnel (`wireguard-go` + `gVisor netstack`) paired with a hardened `127.0.0.1` loopback capability bridge. Production profiling across residential ISP Wi-Fi (PPPoE, Free 4rd, DS-Lite), cellular 5G/LTE handoffs, and high-bitrate `20–50 Mbps` video streaming uncovered twenty structural bottlenecks across the VPN data-plane, HTTP connectors, rendering pipeline, media engine, and Riverpod state graph:

1. **FFI Data-Plane Overhead:** Routing every `64 KiB` HTTP stream chunk across the Dart↔Go FFI boundary via `Isolate.run` + repeated `DynamicLibrary.open` generated `160–400+` isolate spawns and `dlopen` calls per second during video streaming.
2. **Residential Wi-Fi MTU Blackholes & Roaming Fragility:** Defaulting the virtual tunnel MTU to `1420` bytes caused TLS/HTTP silent blackholes on PPPoE (`1492`), DS-Lite, and IPv4-in-IPv6 encapsulation paths despite successful UDP handshakes. Meanwhile, single-IP DDNS resolution, missing default keepalives, OS Wi-Fi proxies intercepting `127.0.0.1`, and destructive tunnel restarts on foreground resume disrupted live playback during Wi-Fi ↔ 5G roaming.
3. **Unpooled HTTP Clients & Repeated Keyring Reads:** Connectors constructed ephemeral `Dio`/`HttpClient` instances per request (0% TCP/TLS socket reuse), and uncached secure-vault reads repeatedly crossed native Keystore/Keychain IPC boundaries.
4. **GPU Blur, Ticker, Image Memory & Player Rebuild Pressure:** Fullscreen player HUD controls stacked `10–15` simultaneous `BackdropFilter` layers (exceeding `ADR-0003`'s `<= 2` ceiling), skeleton grids spawned `23–48` concurrent shimmer `AnimationController`s, `ImageCache` retained up to `100 MiB` of full-resolution unbucketed decodes, ambient trailers retained `64–150 MiB` in RAM while paused, and `PlayerPage` rebuilt `15–30+` times per second during steady playback even with the HUD hidden.
5. **Unscoped State & Closure Cascades:** Watching whole `networkTransportProvider` and `featureFlagsProvider` objects in `OpenfinMobileBootstrap` and feature notifiers caused RX/TX byte-counter ticks and unrelated feature-flag toggles to allocate fresh resolver closures, cancel in-flight library/catalogue requests, and re-run up to `8+` redundant discovery calls.

---

## Decision

### 1. Go-Native Loopback Capability Data-Plane & Persistent FFI Control Isolate (`openfin_tunnel_wireguard`)
- Relocate the high-throughput `127.0.0.1:0` loopback capability HTTP proxy directly inside `native/openfin_wg_netstack` split across focused Go units (`main.go`, `transport.go`, `bridge.go`, `hls_rewriter.go`) while preserving 100% of `ADR-0013`'s security invariants: 256-bit CSPRNG session token with constant-time comparison, `atomic.Pointer` registered-origin allowlist, anti-SSRF cross-origin `3xx` blocking (`403 Forbidden`) with same-origin `Location` rewriting, exact HLS `.m3u8` URI rewriting (including `#EXT-X-*` `URI="..."`), `r.Context()` cancellation propagation, `sync.Pool` `128 KiB` `io.CopyBuffer` streaming, `X-Openfin-Bridge-Error` headers, and token redaction.
- Introduce `FfiWireguardLibraryCache` (per-isolate cached `DynamicLibrary` & bindings) and `FfiWireguardControlIsolate` (persistent control-plane worker isolate) with backward-safe `providesSymbol(...)` FFI symbol detection so legacy prebuilt libraries seamlessly fall back to Dart's `LoopbackCapabilityBridgeServer` while updated binaries stream at **0 FFI calls/sec**.

### 2. RFC 8200 MTU `1280`, Multi-Path DNS/DDNS Resilience & Non-Destructive Mobile Roaming
- Lower `WireguardInterfaceConfig.defaultMtu` from `1420` to **`1280`** (RFC 8200 minimum IPv6/encapsulation-safe floor) and update EN + FR `wireguardMtuHint` to `"1280"`.
- Bump `WireguardTunnelProfileMapper` to `"schemaVersion": 2`, automatically migrating legacy `schemaVersion < 2 && mtu == 1420` profiles once to `1280` (persisted back to the vault) while preserving custom MTUs and explicit v2 `1420` choices.
- Default `PersistentKeepalive` to **`25s`** in `WireguardUapiConfigBuilder` when unspecified (preserving explicit `0`), filter tunnel DNS servers and resolved IPs by active IPv4/IPv6 tunnel family with multi-DNS and multi-IP failover (`transport.go`), and iterate ordered deduplicated IPv4-first + IPv6 DDNS candidates on handshake timeout (`WireguardEndpointResolver`).
- Add pure-Dart `NotifyWireguardNetworkChangedRequest`, `NetworkConnectivityEvent`, and `NetworkConnectivityObserver` in `openfin_core`, wired to zero-dependency native mobile observers (`OpenfinNetworkMonitorBridge.kt` via `ConnectivityManager.registerDefaultNetworkCallback` using existing `ACCESS_NETWORK_STATE`, and `OpenfinNetworkMonitorBridge.swift` via `Network.NWPathMonitor`) over `EventChannel('com.openfin.openfin_mobile/network_events')`.
- In `NetworkTransportNotifier`, debounce OS connectivity transitions (`400 ms`) and route both roaming events and `AppLifecycleState.resumed` through non-destructive `WireguardTunnelService.notifyNetworkChanged(...)` (`BindUpdate` + `CloseIdleConnections` + bounded liveness probe), escalating to a full `reconnectTunnel` **only** if the probe fails or the tunnel was not connected — preserving the active loopback port, session token, and live media streams.

### 3. Shared Pooled HTTP Adapters, Loopback Proxy Bypass & Vault Read-Through Caching
- Introduce `LoopbackProxyBypassRules` in `openfin_core` resolving `127.0.0.1` (`127.0.0.0/8`), `localhost`, and `::1` strictly to `'DIRECT'`.
- Create `JellyfinPooledHttpClientAdapterFactory` and `SeerrPooledHttpClientAdapterFactory` (`maxConnectionsPerHost: 12`, `idleTimeout: 60s`, loopback proxy bypass) and instantiate **one shared Jellyfin pool** (across all 6 `DioJellyfin*Service` instances) and **one shared Seerr pool** (across all 3 `DioSeerr*Service` instances) in `OpenfinMobileBootstrap`.
- Install `LoopbackBypassHttpOverrides` globally in `apps/openfin_mobile/lib/main.dart` so Flutter's `NetworkImage` also bypasses OS Wi-Fi proxies strictly for loopback addresses.
- Add invalidated-on-write/clear in-memory read-through caches to `EncryptedWireguardProfileVaultService` and `EncryptedServerCredentialsVaultService`, and parallelize independent connector/vault calls (`validateSession`, `probeServer`, `authenticate` preflight, `getArrServers`, and VPN origin seeding).

### 4. Rendering, Image, Media Engine & State-Isolation Budgets
- **Image Memory & Decoding:** Cap `PaintingBinding.instance.imageCache` at **`250` entries / `64 MiB`** (`OpenfinImageCacheConfigurator`), apply discrete bucketed `cacheWidth` decode sizing (`180, 320, 480, 720, 1080, 1440` via `ImageDecodeDimensionBucketResolver`), and enable `gaplessPlayback: true`.
- **Strict `<= 2` `BackdropFilter` Budget (`ADR-0003`):** Default `PlayerRoundIconButtonWidget.enableBlur` to `false` (reserving `enableBlur: true` exclusively for the primary center Play/Pause control so Player HUD stays `<= 2` with an open popover and Cast sheets stay `<= 1`), skip blur on thumbnail-backed `PlayerUpNextCardWidget`, disable Master pane blur while compact detail popups are active (`AdaptiveExpandableDetailScaffold`), and defer `GlassCardToPopupTransitionOverlayWidget` blur until morph completion.
- **Shared Shimmer Scope & Layer Isolation:** Consolidate skeleton animations under `GlassShimmerScopeWidget` / `GlassShimmerAnimationScope` (1 `AnimationController` per scope) and isolate static/scrolling regions with `RepaintBoundary` (`GlassAmbientBackdropWidget`, `FloatingGlassDockWidget`, poster grids, For You hub, detail headers).
- **Zero-Rebuild Player Playback & Lean Engine Profiles:** Decouple HUD timeline scrubbing via `ValueListenable<PlayerTimelineProgressData>` throttled at `2–4 Hz` strictly while the HUD is visible, unlocked, and not in PiP (**0 full-page rebuilds** during steady playback); quantize Skip Segment/Up Next checks to 1s; debounce double-tap seek progress POSTs (`600 ms`); pause the 30s sync timer while paused; coalesce vertical gesture swipes to `~30 Hz`; introduce `MediaKitEngineProfile` (`fullPlayback` `24MiB/6MiB/30s` vs `ambientTrailer` `6MiB/1MiB/10s` with `cache-on-disk=no`, FFmpeg reconnect flags, and Android zero-copy `hwdec`); defer `OpenfinPlayerBootstrap.ensureInitialized()` past Frame 1; lazily attach `MethodChannelPlayerCastService`; disconnect YouTube `MutationObserver` and suppress ambient `timeupdate` IPC; and fully dispose ambient trailer engines on external focus or backgrounding.
- **Surgical Riverpod `.select(...)` Discipline:** Replace unscoped `networkTransportProvider`, `featureFlagsProvider`, `themePreferencesProvider`, and view-state watches with value-equal structural `.select(...)` selectors across `OpenfinMobileBootstrap`, `OpenfinMobileApp` (with memoized Light/Dark `ThemeData`), `OpenfinModularShellPage`, `feature_settings`, `feature_catalogue`, and `feature_library`.

---

## Consequences

- **Positive:**
  - Eliminates FFI isolate/dlopen churn during high-bitrate VPN video streaming while keeping zero third-party dependency additions and 100% `ADR-0013` security parity.
  - Restores reliable WireGuard HTTP/TLS connectivity on residential PPPoE/4rd/DS-Lite Wi-Fi networks and enables seamless, stream-preserving Wi-Fi ↔ 5G roaming.
  - Cuts connector socket creation from 43 ephemeral pools to 2 shared keep-alive pools, bounds decoded image RAM to `64 MiB`, reduces simultaneous HUD blur layers from `10–15` to `<= 2`, eliminates steady-playback full-page rebuilds, and removes telemetry/flag-driven request cascades.
  - Preserves 100% visual parity, live hot-toggleable feature flags, and strict unidirectional Melos package boundaries.
- **Trade-offs:**
  - Native mobile binaries (`openfin_wg_netstack`) must be rebuilt via `tool/build_wireguard_native.*` to activate the Go-native loopback bridge on physical devices (older binaries remain supported via automatic `providesSymbol` fallback to Dart's `LoopbackCapabilityBridgeServer`).
  - Persistent disk image caching remains deferred to a dedicated future issue to keep capability-token URL sanitization policies and third-party dependencies cleanly decoupled from #54.
  - Services sharing an underlying `SecureKeyValueStore` in tests should share a single `EncryptedWireguardProfileVaultService` / `EncryptedServerCredentialsVaultService` instance so read-through cache invalidations remain coherent.
