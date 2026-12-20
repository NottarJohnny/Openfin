# Implementation Plan — WireGuard Data-Plane Optimization & App-Wide Efficiency Audit (#54)

> **GitHub Issue:** [#54 — perf(vpn): optimize WireGuard data-plane and audit app-wide efficiency without regressions](https://github.com/NottarJohnny/Openfin/issues/54)  
> **Draft PR:** [#57](https://github.com/NottarJohnny/Openfin/pull/57) (`perf/54-wireguard-dataplane-efficiency-audit`)  
> **Builds on:** Issue #51 / `ADR-0013`  
> **Prepares:** Future LAN Cast Relay Proxy over WireGuard  
> **Behavioral & Visual Parity:** 100% preserved — zero visual redesigns, zero breaking feature-flag changes, zero weakened `ADR-0013` security invariants.

---

## 0. Consolidated Efficiency & Wi-Fi/5G Audit Highlights (20 Verified Findings)

| Metric | Before (#54) | Target After (#54) |
| :--- | :--- | :--- |
| FFI `Isolate.run` + `dlopen` calls/sec at 20–50 Mbps VPN | 160–400+ / sec | **0 / sec** (streaming runs natively in Go) |
| Residential ISP Wi-Fi VPN (PPPoE / Free 4rd / DS-Lite) | Handshake OK, HTTP/TLS blackholes (`MTU 1420`) | **100% functional** (`MTU 1280` + DNS/IP/DDNS fallback) |
| Ephemeral `Dio`/`HttpClient` pools across connectors | 43 per-request pools (0% reuse) | **2 shared pools** (Jellyfin + Seerr) |
| Redundant For You / cross-link calls on telemetry tick | 8+ redundant requests | **0 redundant requests** |
| Simultaneous `BackdropFilter` layers (Player HUD / Detail) | 10–15 (HUD) / 3+ (Detail & Cast Sheet) | **`<= 2` per visual region** |
| Active shimmer `AnimationController`s (Poster / Detail skeleton) | 48 / 23 concurrent controllers | **1 shared controller per scope** |
| `PlayerPage` full-page rebuilds/sec during steady playback | 15–30+ / sec (even with HUD hidden) | **0 / sec** (timeline-only 2–4 Hz when HUD visible) |
| Ambient trailer RAM retained during `/player` or background | 64–150 MB (engine only paused) | **0 MB** (engine fully disposed) |

> [!NOTE]
> **Deferred (out of #54 scope):** Persistent disk image caching (`cached_network_image` or custom disk cache) is intentionally deferred to a dedicated issue to avoid introducing new third-party dependencies and capability-token URL sanitization policies inside #54. Bounded RAM `ImageCache` limits (`250` entries / `64 MiB`) + bucketed decode sizing + `gaplessPlayback: true` ARE delivered in #54.

---

## 1. Architectural Impact & Dependencies

- **Packages Modified:**
  1. `packages/openfin_core` — New network resilience contracts (`NotifyWireguardNetworkChangedRequest`, `NetworkConnectivityEvent`, `NetworkConnectivityObserver`, `UnsupportedNetworkConnectivityObserver`, `LoopbackProxyBypassRules`), `WireguardInterfaceConfig.defaultMtu = 1280`, v2 vault schema migration (`1420 -> 1280`), read-through invalidated-on-write vault caching (`EncryptedWireguardProfileVaultService`, `EncryptedServerCredentialsVaultService`), and `AmbientTrailerPlaybackController` full engine disposal + race fix.
  2. `packages/openfin_tunnel_wireguard` — Split `native/openfin_wg_netstack` into focused Go files (`main.go`, `transport.go`, `bridge.go`, `hls_rewriter.go`, `bridge_test.go`) hosting the native `127.0.0.1:0` loopback capability bridge, family-aware multi-DNS/multi-IP dialing, and `openfin_wg_network_changed`; backward-safe FFI bindings (`providesSymbol`), process-cached `DynamicLibrary` + persistent control-plane isolate (`FfiWireguardLibraryCache`, `FfiWireguardControlIsolate`), default `PersistentKeepalive = 25s`, multi-candidate DDNS endpoint fallback, and `notifyNetworkChanged`.
  3. `packages/openfin_connector_jellyfin` — Pooled `IOHttpClientAdapter` factory with loopback `'DIRECT'` proxy bypass (`JellyfinPooledHttpClientAdapterFactory`), pooled `JellyfinDioClientFactory`, and parallelized `validateSession`.
  4. `packages/openfin_connector_seerr` — Pooled `IOHttpClientAdapter` factory with loopback `'DIRECT'` proxy bypass (`SeerrPooledHttpClientAdapterFactory`), pooled `SeerrDioClientFactory`, and parallelized `probeServer` / `authenticate` preflight / `validateSession` / `getArrServers`.
  5. `packages/openfin_design_system` — Bucketed image decode sizing (`ImageDecodeDimensionBucketResolver`) + `gaplessPlayback: true`, strict `<= 2` `BackdropFilter` budget across Player HUD / Cast Sheet / Up Next / Expandable Detail & Card-to-Popup transitions, shared shimmer ticker (`GlassShimmerAnimationScope`, `GlassShimmerScopeWidget`), `RepaintBoundary` isolation, `ValueListenable` timeline progress decoupling (`PlayerTimelineProgressData`), and vertical-only detail scroll guard.
  6. `packages/openfin_player` — Typed `MediaKitEngineProfile` (`fullPlayback` vs `ambientTrailer`), `cache-on-disk=no`, FFmpeg reconnect flags, Android zero-copy `hwdec`, lazy `OpenfinPlayerBootstrap.ensureInitialized()`, YouTube `MutationObserver` disconnect + ambient `timeupdate` suppression + single-injection guard.
  7. `packages/features/feature_player` — Decoupled 2–4 Hz `ValueNotifier` timeline progress (0 full-page rebuilds during steady playback; 0 work when HUD hidden/locked/PiP), 1s quantized Skip Segment/Up Next evaluation, debounced double-tap seek progress POSTs, paused 30s progress timer, throttled 30 Hz gesture swipe IPCs, edge-triggered trailer wakelock, and single-call `disposeEngine` teardown.
  8. `packages/features/feature_settings` — `networkConnectivityObserverProvider`, debounced non-destructive roaming & resume (`handleNetworkChanged`, `handleAppResumed`), deduplicated `registerAllowedOrigin`, parallelized vault origin seeding, scoped `.select(...)`, and `wireguardMtuHint` EN + FR updates (`1280`).
  9. `packages/features/feature_catalogue` & `packages/features/feature_library` — Scoped `.select(...)` watches in pages/notifiers preventing unrelated flag/telemetry cancellations and redundant reloads, plus `RepaintBoundary` isolation on browse viewports.
  10. `apps/openfin_mobile` — Shared Jellyfin & Seerr pooled adapters, `LoopbackBypassHttpOverrides`, `OpenfinImageCacheConfigurator` (`250` entries / `64 MiB`), post-Frame-1 `MediaKit` warmup, memoized `ThemeData`, `.select(...)`-isolated bootstrap providers (zero fresh-closure rebuild cascades), lazy `MethodChannelPlayerCastService` with disposal, and zero-dependency native mobile network-change monitoring (`OpenfinNetworkMonitorBridge.kt`, `OpenfinNetworkMonitorBridge.swift`, `MethodChannelNetworkConnectivityObserver`).
- **Dependency Graph Check:** **100% compliant — zero new third-party `pubspec.yaml` dependencies and zero forbidden internal edges.**
  - `openfin_core`: remains pure Dart (`meta` only; zero Flutter, zero `dio`, zero internal Openfin packages).
  - `openfin_design_system`: zero internal Openfin dependencies.
  - `openfin_connector_jellyfin`, `openfin_connector_seerr`, `openfin_tunnel_wireguard`, `openfin_player`: depend strictly on `openfin_core` (no cross-connector or connector-to-tunnel edges).
  - `feature_*`: depend strictly on `openfin_core` and `openfin_design_system` (zero horizontal `feature_* -> feature_*` edges).
  - `apps/openfin_mobile`: composition root only; barrel-only imports everywhere (`melos run verify:boundaries` passes).
- **ADR Required:** **Yes** — create `docs/adr/0014-native-wireguard-dataplane-and-app-efficiency-budgets.md` documenting the evolution of `ADR-0013` (Go-native loopback capability data-plane, RFC 8200 MTU `1280` + v2 vault migration, non-destructive mobile roaming bridge, pooled connector adapters, bounded `ImageCache` + bucketed decode sizing, decoupled `ValueListenable` HUD timeline, and `<= 2` `BackdropFilter` enforcement across Player HUD & overlays).

---

## 2. Core Contracts (Requests & Results)

### 2.1 New Request (`BaseRequest` Subclass)
- **`NotifyWireguardNetworkChangedRequest`** (`packages/openfin_core/lib/src/domain/requests/network/notify_wireguard_network_changed_request.dart`)
  - Extends `BaseRequest` (`actionType = ResultActionType.command`).
  - Fields:
    - `final Duration probeTimeout;` (defaults to `defaultProbeTimeout = Duration(milliseconds: 2500)`).
    - `final String? reason;` (optional diagnostic label such as `'app_resumed'` or `'network_roaming'`).

### 2.2 Updated & New Core Service Contracts (`openfin_core`)
- **`WireguardTunnelService.notifyNetworkChanged(NotifyWireguardNetworkChangedRequest request)` → `Future<ObjectResult<WireguardTunnelTelemetry>>`**
  - Non-destructively rebinds UDP sockets (`BindUpdate`), flushes idle upstream HTTP connections (`CloseIdleConnections`), and runs a fast handshake liveness probe within `request.probeTimeout`.
  - Returns `ObjectResult.success(data: updatedTelemetry)` when the tunnel remains alive (preserving the active loopback port, 256-bit capability token, and active media streams), or `ObjectResult.failure(status: ResultStatus.offline, error: ...)` when unreachable so `NetworkTransportNotifier` falls back to `reconnectTunnel`.
- **`NetworkConnectivityObserver`** (`packages/openfin_core/lib/src/domain/services/network/network_connectivity_observer.dart`)
  - Pure-Dart abstract interface exposing:
    - `Stream<NetworkConnectivityEvent> get connectivityChanges;`
    - `Future<ActionResult> disposeObserver();`
- **`WireguardNativeEngine` (internal domain boundary in `openfin_tunnel_wireguard`)**
  - `bool get supportsNativeLoopbackBridge => false;` (default `false` so `FakeWireguardNativeEngine` and legacy prebuilt libraries seamlessly use Dart `LoopbackCapabilityBridgeServer`).
  - `startTunnel({required WireguardTunnelProfile profile, required String uapiConfiguration, required Duration handshakeTimeout, Map<VpnOriginSlot, String> allowedOriginsBySlot = const <VpnOriginSlot, String>{}})` → returns `ObjectResult<WireguardEngineStatsSnapshot>` where `WireguardEngineStatsSnapshot` carries optional `final String? nativeLoopbackBridgeBaseUrl;`.
  - `Future<ActionResult> updateAllowedOrigins(Map<VpnOriginSlot, String> allowedOriginsBySlot)`
  - `Future<ObjectResult<WireguardEngineStatsSnapshot>> notifyNetworkChanged({required Duration probeTimeout})`

---

## 3. Exact File & Class Inventory (1 Class Per File)

### 3.1 `packages/openfin_core`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `domain/models/network` | `lib/src/domain/models/network/loopback_proxy_bypass_rules.dart` | `LoopbackProxyBypassRules` | Pure-Dart loopback host matcher (`127.0.0.1`, `localhost`, `::1`) & `'DIRECT'` proxy directive resolver |
| CREATE | `domain/models/network` | `lib/src/domain/models/network/network_connectivity_event.dart` | `NetworkConnectivityEvent` | Enum (`networkChanged`, `connectivityLost`, `connectivityRestored`) emitted on OS transport roaming |
| CREATE | `domain/requests/network` | `lib/src/domain/requests/network/notify_wireguard_network_changed_request.dart` | `NotifyWireguardNetworkChangedRequest` | Typed `BaseRequest` carrying bounded liveness `probeTimeout` and optional `reason` |
| CREATE | `domain/services/network` | `lib/src/domain/services/network/network_connectivity_observer.dart` | `NetworkConnectivityObserver` | Abstract pure-Dart interface publishing mobile OS network interface change events |
| CREATE | `data/services/network` | `lib/src/data/services/network/unsupported_network_connectivity_observer.dart` | `UnsupportedNetworkConnectivityObserver` | No-op fallback observer for Web / headless tests |
| MODIFY | `domain/models/network` | `lib/src/domain/models/network/wireguard_interface_config.dart` | `WireguardInterfaceConfig` | Change `defaultMtu` from `1420` to `1280` (RFC 8200 PPPoE/4rd/DS-Lite safe floor) |
| MODIFY | `domain/services/network` | `lib/src/domain/services/network/wireguard_tunnel_service.dart` | `WireguardTunnelService` | Add `notifyNetworkChanged(NotifyWireguardNetworkChangedRequest)` |
| MODIFY | `data/services/network` | `lib/src/data/services/network/unsupported_wireguard_tunnel_service.dart` | `UnsupportedWireguardTunnelService` | Implement `notifyNetworkChanged` returning fail-closed unsupported failure |
| MODIFY | `data/mappers` | `lib/src/data/mappers/wireguard_tunnel_profile_mapper.dart` | `WireguardTunnelProfileMapper` | Write `"schemaVersion": 2`; add `decodeFromJsonWithMigrationStatus(...)` migrating legacy `schemaVersion < 2 && mtu == 1420` once to `1280` while preserving explicit v2 `1420` |
| MODIFY | `data/services/network` | `lib/src/data/services/network/encrypted_wireguard_profile_vault_service.dart` | `EncryptedWireguardProfileVaultService` | Persist one-time v1→v2 MTU migration back to vault; add invalidated-on-write/clear in-memory read-through cache |
| MODIFY | `data/services/storage` | `lib/src/data/services/storage/encrypted_server_credentials_vault_service.dart` | `EncryptedServerCredentialsVaultService` | Add invalidated-on-write/clear in-memory read-through cache for Jellyfin, Seerr, and WireGuard AllowedIPs reads |
| MODIFY | `data/services/trailer` | `lib/src/data/services/trailer/ambient_trailer_playback_controller.dart` | `AmbientTrailerPlaybackController` | Fully dispose `_activeEngine` on `pauseForExternalFocus()` & `setAppResumed(false)`; fix in-flight `openMedia` generation race; remove redundant `stop()` before `disposeEngine()` |
| MODIFY | `barrel` | `lib/openfin_core.dart` | Barrel exports | Export the 5 new public `openfin_core` files |

### 3.2 `packages/openfin_tunnel_wireguard`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `native/go` | `native/openfin_wg_netstack/main.go` | C-ABI entrypoints (`openfin_wg_start_with_bridge`, `openfin_wg_update_origins`, `openfin_wg_network_changed`, legacy exports) | Runtime lifecycle, handshake probe, UAPI stats, `BindUpdate` + `CloseIdleConnections` + liveness check |
| CREATE | `native/go` | `native/openfin_wg_netstack/transport.go` | `buildNetstackHTTPClient` & family-aware DNS/IP dialing | Filter `dnsServers` & resolved IPs by tunnel IPv4/IPv6 family, multi-DNS failover, multi-IP failover, tuned `http.Transport` (`MaxIdleConnsPerHost: 16`, `ResponseHeaderTimeout: 15s`, TLS LRU session cache) |
| CREATE | `native/go` | `native/openfin_wg_netstack/bridge.go` | `loopbackCapabilityBridge` | Native `127.0.0.1:0` HTTP proxy: 256-bit CSPRNG token, constant-time compare, `atomic.Pointer` origin map, anti-SSRF 3xx blocking & Location rewrite, `r.Context()` cancel, `sync.Pool` 128 KiB `io.CopyBuffer`, `X-Openfin-Bridge-Error`, token redaction |
| CREATE | `native/go` | `native/openfin_wg_netstack/hls_rewriter.go` | `rewriteHlsPlaylist` | Exact Go port of `HlsPlaylistLoopbackRewriter` (relative preserved, `/...` prefixed, same-origin rewritten, cross-origin/`//` blocked with `403`, `#EXT-X-*` `URI="..."` rewritten) |
| CREATE | `native/go` | `native/openfin_wg_netstack/bridge_test.go` | Go tests | Unit + loopback HTTP integration tests for bridge security, HLS rewrite, HTTP `Range` 206, cancel, atomic origins, multi-DNS/multi-IP family filtering |
| CREATE | `data/ffi` | `lib/src/data/ffi/ffi_wireguard_library_cache.dart` | `FfiWireguardLibraryCache` | Per-isolate cache of `DynamicLibrary` & `FfiWireguardNativeBindings` keyed by library path (0 repeated `dlopen`/`dlsym`) |
| CREATE | `data/ffi` | `lib/src/data/ffi/ffi_wireguard_control_isolate.dart` | `FfiWireguardControlIsolate` | Lightweight persistent control-plane worker isolate executing start/stop/stats/origins/networkChanged with cached FFI symbols |
| MODIFY | `domain` | `lib/src/domain/wireguard_engine_stats_snapshot.dart` | `WireguardEngineStatsSnapshot` | Add optional `final String? nativeLoopbackBridgeBaseUrl;` |
| MODIFY | `domain` | `lib/src/domain/wireguard_native_engine.dart` | `WireguardNativeEngine` | Add `supportsNativeLoopbackBridge`, optional `allowedOriginsBySlot` on `startTunnel`, `updateAllowedOrigins`, `notifyNetworkChanged` |
| MODIFY | `data/ffi` | `lib/src/data/ffi/ffi_wireguard_native_bindings.dart` | `FfiWireguardNativeBindings` | Resolve optional `openfin_wg_start_with_bridge`, `openfin_wg_update_origins`, `openfin_wg_network_changed` via `providesSymbol(...)` |
| MODIFY | `data/ffi` | `lib/src/data/ffi/ffi_wireguard_native_engine.dart` | `FfiWireguardNativeEngine` | Use `FfiWireguardLibraryCache` + `FfiWireguardControlIsolate`; expose `supportsNativeLoopbackBridge`, `updateAllowedOrigins`, `notifyNetworkChanged`; fallback safely to legacy symbols if old binary loaded |
| MODIFY | `data/config` | `lib/src/data/config/wireguard_uapi_config_builder.dart` | `WireguardUapiConfigBuilder` | Emit `persistent_keepalive_interval=25` (`defaultPersistentKeepaliveSeconds`) when `persistentKeepaliveSeconds == null`, preserving explicit `0` |
| MODIFY | `data/config` | `lib/src/data/config/wireguard_endpoint_resolver.dart` | `WireguardEndpointResolver` | Add `resolveCandidateEndpoints(...)` returning ordered deduplicated IPv4-first + IPv6 candidates (`CollectionResult<String>`) |
| MODIFY | `data/services` | `lib/src/data/services/userspace_wireguard_tunnel_service.dart` | `UserspaceWireguardTunnelService` | Iterate DDNS candidates on handshake timeout; delegate data-plane to Go-native bridge when `supportsNativeLoopbackBridge == true` (Dart fallback otherwise); implement `notifyNetworkChanged` |

### 3.3 `packages/openfin_connector_jellyfin` & `packages/openfin_connector_seerr`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `openfin_connector_jellyfin/data` | `lib/src/data/client/jellyfin_pooled_http_client_adapter_factory.dart` | `JellyfinPooledHttpClientAdapterFactory` | Builds pooled `IOHttpClientAdapter` (`maxConnectionsPerHost: 12`, `idleTimeout: 60s`) with `LoopbackProxyBypassRules` `'DIRECT'` `findProxy` bypass |
| MODIFY | `openfin_connector_jellyfin/data` | `lib/src/data/client/jellyfin_dio_client_factory.dart` | `JellyfinDioClientFactory` | Reuse injected shared `HttpClientAdapter` (or lazily-held instance pooled adapter) without per-request teardown |
| MODIFY | `openfin_connector_jellyfin/data` | `lib/src/data/services/dio_jellyfin_connection_service.dart` | `DioJellyfinConnectionService` | Parallelize `Users/Me` + `System/Info/Public` in `validateSession` (surfacing auth errors first); never close shared adapter |
| MODIFY | `openfin_connector_jellyfin/data` | `lib/src/data/services/dio_jellyfin_{movies,series,media_detail,playback,recommendation_seed}_service.dart` (5 files) | Existing 5 `DioJellyfin*Service` classes | Reuse pooled adapter cleanly (never tear down shared pool on per-call `finally`) |
| MODIFY | `openfin_connector_jellyfin/barrel` | `lib/openfin_connector_jellyfin.dart` | Barrel exports | Export `JellyfinPooledHttpClientAdapterFactory` |
| CREATE | `openfin_connector_seerr/data` | `lib/src/data/client/seerr_pooled_http_client_adapter_factory.dart` | `SeerrPooledHttpClientAdapterFactory` | Builds pooled `IOHttpClientAdapter` (`maxConnectionsPerHost: 12`, `idleTimeout: 60s`) with `LoopbackProxyBypassRules` `'DIRECT'` `findProxy` bypass |
| MODIFY | `openfin_connector_seerr/data` | `lib/src/data/client/seerr_dio_client_factory.dart` | `SeerrDioClientFactory` | Reuse injected shared `HttpClientAdapter` (or lazily-held instance pooled adapter) without per-request teardown |
| MODIFY | `openfin_connector_seerr/data` | `lib/src/data/services/dio_seerr_connection_service.dart` | `DioSeerrConnectionService` | Parallelize `status` + `settings/public` in `probeServer` & `authenticate` preflight, and `auth/me` + `status` in `validateSession` |
| MODIFY | `openfin_connector_seerr/data` | `lib/src/data/services/dio_seerr_media_detail_service.dart` | `DioSeerrMediaDetailService` | Parallelize per-server detail fetches in `getArrServers` via `Future.wait`; reuse pooled adapter |
| MODIFY | `openfin_connector_seerr/data` | `lib/src/data/services/dio_seerr_catalogue_service.dart` | `DioSeerrCatalogueService` | Reuse pooled adapter cleanly |
| MODIFY | `openfin_connector_seerr/barrel` | `lib/openfin_connector_seerr.dart` | Barrel exports | Export `SeerrPooledHttpClientAdapterFactory` |

### 3.4 `packages/openfin_design_system`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `components/media` | `lib/src/components/media/image_decode_dimension_bucket_resolver.dart` | `ImageDecodeDimensionBucketResolver` | Rounds `(logicalWidth * dpr).ceil()` up into discrete cache-friendly buckets (`180, 320, 480, 720, 1080, 1440`) |
| CREATE | `components/feedback` | `lib/src/components/feedback/glass_shimmer_animation_scope.dart` | `GlassShimmerAnimationScope` | `InheritedWidget` distributing a single shared `Animation<double>` to descendant `GlassShimmerBoxWidget`s |
| CREATE | `components/feedback` | `lib/src/components/feedback/glass_shimmer_scope_widget.dart` | `GlassShimmerScopeWidget` | Reusable scope widget owning 1 `AnimationController` for all shimmer skeletons in its subtree (honors Reduced Motion) |
| CREATE | `components/player` | `lib/src/components/player/player_timeline_progress_data.dart` | `PlayerTimelineProgressData` | Immutable value object (`progressFraction`, `bufferedFraction`, `elapsedLabel`, `remainingLabel`) for decoupled `ValueListenable` scrubber updates |
| MODIFY | `components/feedback` | `lib/src/components/feedback/glass_shimmer_box_widget.dart` | `GlassShimmerBoxWidget` | Subscribe to `GlassShimmerAnimationScope.maybeOf(context)` when present (0 local tickers); lazy local fallback only when standalone |
| MODIFY | `components/media` | `lib/src/components/media/full_bleed_media_poster_skeleton_grid_widget.dart` | `FullBleedMediaPosterSkeletonGridWidget` | Wrap skeleton grid in `GlassShimmerScopeWidget` (1 controller instead of 48) |
| MODIFY | `components/media` | `lib/src/components/media/classic_poster_rail_carousel_widget.dart` & `spotlight_backdrop_carousel_widget.dart` | Existing carousel widgets | Wrap loading skeleton rails in `GlassShimmerScopeWidget` |
| MODIFY | `components/media_detail` | `lib/src/components/media_detail/media_detail_skeleton_widget.dart` & `media_detail_episodes_skeleton_list_widget.dart` | Existing detail skeleton widgets | Wrap skeleton trees in `GlassShimmerScopeWidget` (1 controller instead of 23) |
| MODIFY | `components/media` | `lib/src/components/media/media_artwork_surface_widget.dart` | `MediaArtworkSurfaceWidget` | Apply `LayoutBuilder` + bucketed `cacheWidth` + `gaplessPlayback: true` |
| MODIFY | `components/media` | `lib/src/components/media/media_backdrop_image_widget.dart` | `MediaBackdropImageWidget` | Apply bucketed `ResizeImage.resizeIfNeeded` to `NetworkImage` via `LayoutBuilder` (preserving custom `imageProviderBuilder` tests) |
| MODIFY | `components/media_detail` | `lib/src/components/media_detail/media_detail_ambient_header_widget.dart` | `MediaDetailAmbientHeaderWidget` | Wrap ambient header in `RepaintBoundary` |
| MODIFY | `components/media_detail` | `lib/src/components/media_detail/standard_poster_media_detail_widget.dart` | `StandardPosterMediaDetailWidget` | Guard `_handleScrollNotification` with `notification.depth == 0 && notification.metrics.axis == Axis.vertical` |
| MODIFY | `components/player` | `lib/src/components/player/player_round_icon_button_widget.dart` | `PlayerRoundIconButtonWidget` | Add `bool enableBlur = false` (default `false`: zero blur on small HUD buttons & Cast sheet close button) |
| MODIFY | `components/player` | `lib/src/components/player/player_center_controls_widget.dart` | `PlayerCenterControlsWidget` | Pass `enableBlur: true` ONLY to the single primary center Play/Pause button (`1` blur layer for HUD; `<= 2` with popover) |
| MODIFY | `components/player` | `lib/src/components/player/player_up_next_card_widget.dart` | `PlayerUpNextCardWidget` | Set `cacheWidth: 640`, `gaplessPlayback: true`, and `enableBlur: thumbnailUrl == null || thumbnailUrl.isEmpty` |
| MODIFY | `components/player` | `lib/src/components/player/player_hud_contract.dart` | `PlayerHudContract` | Add optional `ValueListenable<PlayerTimelineProgressData>? timelineProgressListenable` |
| MODIFY | `components/player` | `lib/src/components/player/player_bottom_bar_widget.dart` | `PlayerBottomBarWidget` | Accept optional `timelineProgressListenable` and wrap `PlayerTimelineScrubberWidget` in `ValueListenableBuilder` when supplied |
| MODIFY | `components/player` | `lib/src/components/player/liquid_glass_player_hud_widget.dart` | `LiquidGlassPlayerHudWidget` | Forward `contract.timelineProgressListenable` to `PlayerBottomBarWidget` |
| MODIFY | `layout` | `lib/src/layout/glass_ambient_backdrop_widget.dart` | `GlassAmbientBackdropWidget` | Isolate static canvas + 3 radial glow layers inside a `RepaintBoundary` |
| MODIFY | `layout` | `lib/src/layout/adaptive_expandable_detail_scaffold.dart` | `AdaptiveExpandableDetailScaffold` | Disable Master pane blur (`enableBlur: !isPopupOverlayActive`) when compact popup overlay is open |
| MODIFY | `layout` | `lib/src/layout/glass_card_to_popup_transition_overlay_widget.dart` | `GlassCardToPopupTransitionOverlayWidget` | Defer `BackdropFilter` until settled (`_animationController.status == AnimationStatus.completed`) and wrap overlay in `RepaintBoundary` |
| MODIFY | `barrel` | `lib/openfin_design_system.dart` | Barrel exports | Export `ImageDecodeDimensionBucketResolver`, `GlassShimmerScopeWidget`, `PlayerTimelineProgressData` |

### 3.5 `packages/openfin_player`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `domain` | `lib/src/domain/media_kit_engine_profile.dart` | `MediaKitEngineProfile` | Enum (`fullPlayback`: `24MiB/6MiB/30s`; `ambientTrailer`: `6MiB/1MiB/10s`) with typed buffer constants |
| MODIFY | `data` | `lib/src/data/media_kit_player_engine.dart` | `MediaKitPlayerEngine` | Accept `MediaKitEngineProfile`; call `OpenfinPlayerBootstrap.ensureInitialized()` lazily when constructing default `Player`; apply `cache-on-disk=no`, profile `demuxer-max-bytes`/`demuxer-max-back-bytes`/`cache-secs`, `network-timeout=15`, FFmpeg reconnect `stream-lavf-o`, Android `hwdec=mediacodec,mediacodec-copy,auto-safe` |
| MODIFY | `data` | `lib/src/data/media_kit_player_engine_factory.dart` | `MediaKitPlayerEngineFactory` | Accept `MediaKitEngineProfile profile` (default `fullPlayback`) |
| MODIFY | `data` | `lib/src/data/hybrid_trailer_player_engine.dart` | `HybridTrailerPlayerEngine` | Accept `MediaKitEngineProfile` & `bool emitYoutubeProgressEvents` for ambient vs fullscreen trailer engines |
| MODIFY | `data` | `lib/src/data/hybrid_trailer_player_engine_factory.dart` | `HybridTrailerPlayerEngineFactory` | Accept `MediaKitEngineProfile` & `bool emitYoutubeProgressEvents` |
| MODIFY | `data` | `lib/src/data/youtube_embed_script_builder.dart` | `YoutubeEmbedScriptBuilder` | Disconnect `MutationObserver` once `<video>` bound / on error / after timeout; add `bool emitProgressEvents = true` suppressing 4 Hz `timeupdate` IPC in ambient mode |
| MODIFY | `data` | `lib/src/data/youtube_iframe_player_engine.dart` | `YoutubeIframePlayerEngine` | Add `bool emitProgressEvents = true`; track `_hasInjectedScriptForCurrentLoad` (reset on `openMedia` / `onPageStarted`) so script injects once per load instead of repeatedly on `onProgress >= 40` |
| MODIFY | `barrel` | `lib/openfin_player.dart` | Barrel exports | Export `MediaKitEngineProfile` |

### 3.6 `packages/features/feature_player`
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| MODIFY | `presentation/providers` | `lib/src/presentation/providers/player_session_notifier.dart` | `PlayerSessionNotifier` | Expose `ValueListenable<PlayerTimelineProgressData> get timelineProgressListenable` throttled at `250–500 ms` strictly while HUD is visible, unlocked, and not in PiP; keep `_livePosition`/`_liveBufferedPosition` off Riverpod `state`; 1s quantized Skip Segment/Up Next evaluation; debounce double-tap seek progress POSTs (`600 ms`); pause 30s `_progressSyncTimer` while paused & resume when playing |
| MODIFY | `presentation/mappers` | `lib/src/presentation/mappers/player_hud_contract_mapper.dart` | `PlayerHudContractMapper` | Accept optional `ValueListenable<PlayerTimelineProgressData>? timelineProgressListenable` and forward to `PlayerHudContract` |
| MODIFY | `presentation/pages` | `lib/src/presentation/pages/player_page.dart` | `PlayerPage` | Pass `notifier.timelineProgressListenable` to mapper so steady playback triggers **0** `PlayerPage` rebuilds |
| MODIFY | `presentation/providers` | `lib/src/presentation/providers/trailer_player_session_notifier.dart` | `TrailerPlayerSessionNotifier` | Expose `ValueListenable<PlayerTimelineProgressData> get timelineProgressListenable` (decoupling position/buffer ticks from `state`); edge-trigger `_setWakelock` via `bool? _lastWakelockEnabled`; call only `disposeEngine` (removing redundant preceding `stop`) |
| MODIFY | `presentation/pages` | `lib/src/presentation/pages/trailer_player_page.dart` | `TrailerPlayerPage` | Pass `notifier.timelineProgressListenable` to `PlayerHudContract` so steady trailer playback triggers **0** `TrailerPlayerPage` rebuilds |
| MODIFY | `presentation/widgets` | `lib/src/presentation/widgets/player_gesture_overlay_widget.dart` | `PlayerGestureOverlayWidget` | Coalesce/throttle vertical swipe `onVerticalSwipeUpdate` calls to ~30 Hz (`33 ms`) with accumulated delta flush on gesture end |

### 3.7 `packages/features/feature_settings`, `feature_catalogue`, `feature_library`
| Action | Package / Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `feature_settings/presentation` | `lib/src/presentation/providers/integrations/network_connectivity_observer_provider.dart` | `networkConnectivityObserverProvider` | Riverpod provider exposing `NetworkConnectivityObserver` (defaults to `UnsupportedNetworkConnectivityObserver`) |
| MODIFY | `feature_settings/presentation` | `lib/src/presentation/providers/integrations/network_transport_notifier.dart` | `NetworkTransportNotifier` | Subscribe to `networkConnectivityObserverProvider` with 400ms debounce calling `handleNetworkChanged()`; make `handleAppResumed()` & `handleNetworkChanged()` use non-destructive `notifyNetworkChanged(...)` first (reconnecting only on probe failure); short-circuit duplicate `registerAllowedOrigin`; parallelize Jellyfin + Seerr vault reads in `_seedDesiredOriginsFromVaultIfEmpty` |
| MODIFY | `feature_settings/presentation` | `lib/src/presentation/widgets/integrations/settings_integrations_detail_view.dart` & `network_transport_integration_section_widget.dart` | Existing settings integration widgets | Scope `.select(...)` to avoid unrelated flag/telemetry rebuilds |
| MODIFY | `feature_settings/l10n` | `lib/src/l10n/app_en.arb`, `lib/src/l10n/app_fr.arb` (+ regenerated l10n Dart files) | `wireguardMtuHint` | Update MTU hint `"1420"` → `"1280"` in both EN and FR |
| MODIFY | `feature_settings/barrel` | `lib/feature_settings.dart` | Barrel exports | Export `networkConnectivityObserverProvider` |
| MODIFY | `feature_catalogue/presentation` | `lib/src/presentation/providers/catalogue_notifier.dart` | `CatalogueNotifier` | `.select(...)` only `isModuleEnabled` + `isFiltersEnabled` from `catalogueFeatureFlagsProvider` so toggling For You rail or trailer flags never restarts Catalogue feed/genres |
| MODIFY | `feature_catalogue/presentation` | `lib/src/presentation/providers/for_you/catalogue_for_you_rail_notifier.dart` | `CatalogueForYouRailNotifier` | `.select(...)` strictly `flags.isRailEnabled(railId)` so toggling other rails never rebuilds or cancels this rail |
| MODIFY | `feature_catalogue/presentation` | `lib/src/presentation/providers/catalogue_media_detail_notifier.dart` | `CatalogueMediaDetailNotifier` | `.select(...)` strictly `isModuleEnabled` + `isJellyfinCrossLinkEnabled` |
| MODIFY | `feature_catalogue/presentation` | `lib/src/presentation/pages/catalogue_module_page.dart` | `CatalogueModulePage` | Scope `.select(...)` on `catalogueFeatureFlagsProvider` and `catalogueProvider` |
| MODIFY | `feature_catalogue/presentation` | `lib/src/presentation/widgets/grid/catalogue_skeleton_grid_widget.dart`, `catalogue_poster_grid_widget.dart`, `catalogue_for_you_hub_widget.dart` | Existing browse widgets | Wrap skeleton grid in `GlassShimmerScopeWidget`; wrap poster grid & For You hub in `RepaintBoundary` |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/providers/library_notifier.dart` | `LibraryNotifier` | `.select(...)` strictly `isModuleEnabled` + `isFiltersEnabled` (never canceling in-flight library work on trailer/player flag toggles) |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/pages/library_module_page.dart` | `LibraryModulePage` | Scope `.select(...)` on `libraryFeatureFlagsProvider` and `libraryProvider` |
| MODIFY | `feature_library/presentation` | `lib/src/presentation/widgets/grid/library_movies_poster_grid_widget.dart` & `library_series_poster_grid_widget.dart` | Existing library grid widgets | Wrap grid scroll viewports in `RepaintBoundary` |

### 3.8 `apps/openfin_mobile` (Composition Root & Native Mobile Network Monitor)
| Action | Layer | File Path | Single Class / Symbol | Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| CREATE | `app` | `lib/src/app/openfin_image_cache_configurator.dart` | `OpenfinImageCacheConfigurator` | Configures bounded `PaintingBinding.instance.imageCache` (`250` entries, `64 MiB`) |
| CREATE | `data` | `lib/src/data/loopback_bypass_http_overrides.dart` | `LoopbackBypassHttpOverrides` | Minimal `HttpOverrides` setting `findProxy` to `'DIRECT'` strictly for loopback hosts so Flutter `NetworkImage` also bypasses OS Wi-Fi proxies |
| CREATE | `data` | `lib/src/data/method_channel_network_connectivity_observer.dart` | `MethodChannelNetworkConnectivityObserver` | Listens to `EventChannel('com.openfin.openfin_mobile/network_events')` implementing `NetworkConnectivityObserver` |
| CREATE | `android/kotlin` | `android/app/src/main/kotlin/com/openfin/openfin_mobile/OpenfinNetworkMonitorBridge.kt` | `OpenfinNetworkMonitorBridge` | Uses `ConnectivityManager.registerDefaultNetworkCallback` (existing `ACCESS_NETWORK_STATE`) to emit `'networkChanged'`/`'connectivityLost'`/`'connectivityRestored'` on `EventChannel` |
| CREATE | `ios/swift` | `ios/Runner/OpenfinNetworkMonitorBridge.swift` | `OpenfinNetworkMonitorBridge` | Uses `Network.NWPathMonitor` to emit `'networkChanged'`/`'connectivityLost'`/`'connectivityRestored'` on `EventChannel` |
| MODIFY | `android/kotlin` | `android/app/src/main/kotlin/com/openfin/openfin_mobile/MainActivity.kt` | `MainActivity` | Register & dispose `OpenfinNetworkMonitorBridge` alongside `OpenfinCastBridge` |
| MODIFY | `ios/swift` | `ios/Runner/AppDelegate.swift` | `AppDelegate` | Register & dispose `OpenfinNetworkMonitorBridge` alongside `OpenfinCastBridge` |
| MODIFY | `entrypoint` | `lib/main.dart` | `main` | Install `LoopbackBypassHttpOverrides` and call `OpenfinImageCacheConfigurator.configure()` |
| MODIFY | `data` | `lib/src/data/method_channel_player_cast_service.dart` | `MethodChannelPlayerCastService` | Lazily attach `_eventChannel.receiveBroadcastStream()` on first Cast interaction/stream listen (not eagerly in constructor) |
| MODIFY | `app` | `lib/src/app/openfin_mobile_app.dart` | `OpenfinMobileApp` | Memoize `lightTheme` & `darkTheme` keyed on `OpenfinThemePreferences` |
| MODIFY | `app` | `lib/src/app/openfin_mobile_bootstrap.dart` | `OpenfinMobileBootstrap` | Create 1 shared Jellyfin pooled adapter + 1 shared Seerr pooled adapter; defer `OpenfinPlayerBootstrap.ensureInitialized()` past Frame 1; wire `HybridTrailerPlayerEngineFactory(mediaKitProfile: MediaKitEngineProfile.ambientTrailer, emitYoutubeProgressEvents: false)` for ambient detail trailers; wire `MethodChannelNetworkConnectivityObserver`; dispose Cast service on scope teardown; replace whole `networkTransportProvider`/`featureFlagsProvider` watches with structural `.select(...)` eliminating closure/telemetry cascades |
| MODIFY | `presentation` | `lib/src/presentation/pages/openfin_modular_shell_page.dart` | `OpenfinModularShellPage` | `.select(...)` only Level-1 dock module flags; wrap `FloatingGlassDockWidget` in `RepaintBoundary` |

---

## 4. Plugins, Feature Flags & UI Slots

- **Registered Flags:** Zero new flags added. All existing Level-1 module, Level-2 section, and capability flags preserve 100% live hot-toggle behavior — now with surgical `.select(...)` isolation so toggling an unrelated flag never cancels in-flight work or triggers redundant reloads.
- **UI Slots Used / Exposed:** Unchanged (`settings.integrations`, `library.detail`, `catalogue.for_you.sections`, `ComponentSlotIds.videoPlayerHud`, `ComponentSlotIds.mediaDetail`, `ComponentSlotIds.mediaCarousel`).
- **Error Boundary & Offline Handling:** Unchanged `ModuleErrorBoundaryWidget` and `ComponentVariantHostWidget` coverage; `ADR-0013` fail-closed VPN gating, Cast-in-VPN block notice, and unconfigured/offline recovery states remain 100% intact.

---

## 5. Glass Design System, Reusable Components & Localization (EN + FR)

- **New Reusable Components Extracted (`openfin_design_system`):**
  1. `GlassShimmerScopeWidget` + `GlassShimmerAnimationScope` (shared single-ticker shimmer scope reused across poster grids, detail skeletons, episode skeletons, and For You carousel loading rails).
  2. `ImageDecodeDimensionBucketResolver` (reused across `MediaArtworkSurfaceWidget` and `MediaBackdropImageWidget`).
  3. `PlayerTimelineProgressData` (reusable headless value contract for `ValueListenable` timeline updates across all `videoPlayerHud` variants).
- **Blur Budget Check (`<= 2` Active `BackdropFilter` Layers Per Region):**
  - **Main Shell:** Layer 0 `GlassAmbientBackdropWidget` (0 blur) → Layer 1 Master/Detail `GlassSurfaceWidget` (1 blur) → Layer 2 `FloatingGlassDockWidget` (1 blur). Total `<= 2`.
  - **Compact/Popup Detail Overlay:** Master `GlassSurfaceWidget` disables blur while popup is open (`enableBlur: !isPopupOverlayActive`); popup defers blur until morph completes (`status == completed`). Total `<= 2`.
  - **Fullscreen Player HUD:** Top/bottom scrims (`0` blur), small `PlayerRoundIconButtonWidget`s (`enableBlur: false`, `0` blur), single center Play/Pause hero button (`enableBlur: true`, Layer 1), open anchored popover (Layer 2). Total `<= 2` (down from 10–15!). When HUD is hidden/locked/PiP: `0` blur.
  - **Cast Device Picker Sheet:** Outer `GlassSurfaceLevel.elevated` sheet (Layer 1); close `PlayerRoundIconButtonWidget` uses `enableBlur: false` (`0` nested blur). Total `1`.
  - **Up Next Card:** `enableBlur: false` when episode thumbnail is rendered (`0` occluded blur); `enableBlur: true` only on thumbnail-less fallback.
- **Localization Updates (EN + FR):**
  - `packages/features/feature_settings/lib/src/l10n/app_en.arb`: `"wireguardMtuHint": "1280"` (was `"1420"`).
  - `packages/features/feature_settings/lib/src/l10n/app_fr.arb`: `"wireguardMtuHint": "1280"` (was `"1420"`).
  - Regenerate `FeatureSettingsLocalizations` via `flutter gen-l10n`. Zero hardcoded user-facing strings.

---

## 6. Documentation Plan

- **ADR to Create:**
  - `docs/adr/0014-native-wireguard-dataplane-and-app-efficiency-budgets.md`
- **Package `README.md` Files to Update:**
  - `packages/openfin_tunnel_wireguard/README.md`, `packages/openfin_core/README.md`, `packages/openfin_connector_jellyfin/README.md`, `packages/openfin_connector_seerr/README.md`, `packages/openfin_design_system/README.md`, `packages/openfin_player/README.md`.
- **Complex Logic Inline Comments:** Go `bridge.go`, `hls_rewriter.go`, `transport.go`; `WireguardTunnelProfileMapper` v1→v2 migration; `FfiWireguardNativeBindings` `providesSymbol` backward safety; `PlayerSessionNotifier` decoupled timeline + 1s quantization + debounced seek; `AmbientTrailerPlaybackController` generation-guarded `openMedia` & disposal.

---

## 7. Targeted Test Plan

- **Go Tests (`bridge_test.go`):** Rejects invalid token / unregistered slot / `//` path / cross-origin `3xx` (`403`); rewrites same-origin `3xx` & HLS `.m3u8` (including `#EXT-X-*` `URI="..."`, blocking cross-origin `URI`); streams HTTP `Range` (`206`) & cancels via `r.Context()`; atomic `updateAllowedOrigins`; family-aware multi-DNS & multi-IP failover.
- **Dart Unit Tests:** `LoopbackProxyBypassRules`, `WireguardInterfaceConfig` (`1280`), `WireguardTunnelProfileMapper` (v1 `1420 -> 1280`, custom `1360` untouched, v2 `1420` preserved), vault read-through caching & invalidation, `AmbientTrailerPlaybackController` full disposal & race fix, `WireguardUapiConfigBuilder` (`25s` default keepalive vs explicit `0`), `WireguardEndpointResolver` multi-candidate fallback, `UserspaceWireguardTunnelService` native bridge mode + DDNS fallback + `notifyNetworkChanged`, pooled connector adapters & parallelized `validateSession`/`probeServer`/`getArrServers`, `MediaKitEngineProfile`, `YoutubeEmbedScriptBuilder`, `NetworkTransportNotifier` non-destructive roaming/resume, `PlayerSessionNotifier` 0-rebuild playback ticks + debounced seeks + paused timer, `TrailerPlayerSessionNotifier` edge-triggered wakelock, and zero-cascade Catalogue/Library/For You flag & telemetry isolation.
- **Dart Widget Tests:** `GlassShimmerScopeWidget`, `ImageDecodeDimensionBucketResolver` & `MediaArtworkSurfaceWidget`, `LiquidGlassPlayerHudWidget` (`<= 2` blur layers + `ValueListenable` timeline), `PlayerCastDevicePickerSheetWidget` (`<= 1` blur), `PlayerUpNextCardWidget` (`0` blur with thumbnail), `AdaptiveExpandableDetailScaffold`, `StandardPosterMediaDetailWidget` (vertical-only scroll), `PlayerPage` (0 rebuilds on steady ticks), `PlayerGestureOverlayWidget` (30 Hz swipe coalescing), `OpenfinMobileApp` (`ThemeData` memoization), and `OpenfinMobileBootstrap` (zero telemetry cascade + lazy Cast channel).

---

## 8. Phased Execution Order

1. **Phase 1 (`openfin_core`):** Core network resilience contracts, `defaultMtu = 1280`, v2 vault migration + read-through caching, `AmbientTrailerPlaybackController` full disposal & race fix.
2. **Phase 2 (`openfin_tunnel_wireguard`):** Go-native loopback bridge (`main.go`, `transport.go`, `bridge.go`, `hls_rewriter.go`, `bridge_test.go`), cached FFI + control isolate, backward-safe `providesSymbol` bindings, `25s` keepalive default, multi-candidate DDNS fallback, `notifyNetworkChanged`.
3. **Phase 3 (`openfin_connector_jellyfin`, `openfin_connector_seerr`):** Pooled `IOHttpClientAdapter` factories with loopback proxy bypass + parallelized connection/Arr calls.
4. **Phase 4 (`openfin_design_system`):** `GlassShimmerScopeWidget`, `ImageDecodeDimensionBucketResolver`, `PlayerTimelineProgressData`, strict `<= 2` `BackdropFilter` compliance, `RepaintBoundary` isolation, vertical-only detail scroll guard.
5. **Phase 5 (`openfin_player`, `feature_player`):** `MediaKitEngineProfile`, `cache-on-disk=no`, Android zero-copy `hwdec`, YouTube script cleanup, decoupled `ValueNotifier` HUD timeline (0 full-page rebuilds), 1s Skip/Up Next quantization, debounced seeks, paused 30s timer, edge-triggered trailer wakelock, 30 Hz swipe throttle.
6. **Phase 6 (`feature_settings`, `feature_catalogue`, `feature_library`, `apps/openfin_mobile`, `docs/adr/`):** Mobile network monitor bridges (`Kotlin` + `Swift`), non-destructive roaming/resume, EN+FR `wireguardMtuHint: "1280"`, `.select(...)` state discipline, shared connector pools, `ImageCache` bounds, `LoopbackBypassHttpOverrides`, post-Frame-1 `MediaKit` warmup, memoized `ThemeData`, `ADR-0014`, updated `README.md`s, and full verification gates (`format:check`, `analyze`, `test`, `verify:boundaries`, `go test ./...`).
