import 'dart:async';

import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_library/feature_library.dart';
import 'package:feature_player/feature_player.dart';
import 'package:feature_settings/feature_settings.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_connector_jellyfin/openfin_connector_jellyfin.dart';
import 'package:openfin_connector_seerr/openfin_connector_seerr.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_player/openfin_player.dart';
import 'package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart';

import '../data/method_channel_network_connectivity_observer.dart';
import '../data/method_channel_player_cast_service.dart';
import '../data/method_channel_vpn_cast_foreground_keeper_service.dart';
import '../data/mobile_player_device_control_service.dart';
import '../data/mobile_wireguard_profile_import_service.dart';
import '../data/url_launcher_external_url_service.dart';
import '../module/mobile_module_catalog.dart';
import '../module/mobile_module_registry_provider.dart';
import '../navigation/mobile_root_navigator_key_provider.dart';
import '../navigation/openfin_mobile_router_provider.dart';
import '../presentation/providers/ambient_trailer_focus_coordinator_provider.dart';
import 'openfin_mobile_app.dart';

/// Pre-first-frame composition helper for `openfin_mobile`.
///
/// Constructs Openfin Mobile's [ModuleRegistry], pre-warms persistent theme,
/// language, feature-flag, and network-transport preference services, executes
/// parallel startup hydration via [LocalStartupPreferencesHydrationService]
/// before `runApp`, wires isolated userspace WireGuard VPN tunneling
/// (`openfin_tunnel_wireguard`), and returns a configured root [ProviderScope]
/// so Frame 1 renders immediately with persisted preferences and fail-closed
/// VPN gating armed before any connector restoration microtask runs.
abstract final class OpenfinMobileBootstrap {
  /// Pure cinema black fallback surface color used when a non-`media_kit`
  /// fake player engine is injected in headless widget tests.
  static const Color _fallbackVideoSurfaceColor = Color(0xFF000000);

  /// Hydrates persisted non-sensitive startup preferences and returns a
  /// ready-to-mount root [ProviderScope] wrapping [OpenfinMobileApp].
  static Future<ProviderScope> createRootScope({
    required LocalKeyValueStore localKeyValueStore,
    SecureKeyValueStore? secureKeyValueStore,
    NetworkTransportPreferencesService? networkTransportPreferencesService,
    WireguardProfileVaultService? wireguardProfileVaultService,
    WireguardTunnelService? wireguardTunnelService,
    WireguardProfileImportService? wireguardProfileImportService,
    NetworkConnectivityObserver? networkConnectivityObserver,
    CompanionOnboardingServerService? companionOnboardingServerService,
    JellyfinConnectionService? jellyfinConnectionService,
    JellyfinMoviesService? jellyfinMoviesService,
    JellyfinSeriesService? jellyfinSeriesService,
    JellyfinMediaDetailService? jellyfinMediaDetailService,
    JellyfinPlaybackService? jellyfinPlaybackService,
    JellyfinRecommendationSeedService? jellyfinRecommendationSeedService,
    OpenfinPlayerEngineFactory? playerEngineFactory,
    PlayerDeviceControlService? playerDeviceControlService,
    PlayerCastService? playerCastService,
    VpnCastRelayService? vpnCastRelayService,
    VpnCastForegroundKeeperService? vpnCastForegroundKeeperService,
    PlayerVideoSurfaceBuilder? playerVideoSurfaceBuilder,
    TrailerStreamResolverService? trailerStreamResolverService,
    ExternalUrlLauncherService? externalUrlLauncherService,
    bool initializeMediaKit = true,
    SeerrConnectionService? seerrConnectionService,
    SeerrCatalogueService? seerrCatalogueService,
    SeerrMediaDetailService? seerrMediaDetailService,
    ModuleRegistry? moduleRegistry,
    ComponentRegistry? componentRegistry,
    Locale? simulatedOsLocale,
    Key? scopeKey,
  }) async {
    // WHY: Defer libmpv / media_kit native library initialization past Frame 1
    // so cold-start first paint is never stalled on native video-engine setup.
    // `MediaKitPlayerEngine` also calls `OpenfinPlayerBootstrap.ensureInitialized()`
    // lazily if playback starts before the post-frame callback fires.
    if (initializeMediaKit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        OpenfinPlayerBootstrap.ensureInitialized();
      });
    }

    final GlobalKey<NavigatorState> rootNavigatorKey =
        GlobalKey<NavigatorState>(debugLabel: 'openfin_mobile_root_navigator');
    final ModuleRegistry resolvedRegistry =
        moduleRegistry ?? MobileModuleCatalog.buildRegistry();
    final ComponentRegistry resolvedComponentRegistry =
        componentRegistry ?? DefaultComponentCatalog.buildRegistry();
    final List<FeatureFlagDefinition> flagDefinitions =
        resolvedRegistry.registeredFeatureFlags;
    final SecureKeyValueStore resolvedSecureStore =
        secureKeyValueStore ?? InMemorySecureKeyValueStore();
    final WireguardProfileVaultService resolvedWireguardVaultService =
        wireguardProfileVaultService ??
        EncryptedWireguardProfileVaultService(
          secureKeyValueStore: resolvedSecureStore,
        );
    final FfiWireguardNativeEngine sharedWireguardNativeEngine =
        FfiWireguardNativeEngine();
    final WireguardTunnelService resolvedWireguardTunnelService =
        wireguardTunnelService ??
        UserspaceWireguardTunnelService(
          nativeEngine: sharedWireguardNativeEngine,
        );
    final WireguardProfileImportService resolvedWireguardImportService =
        wireguardProfileImportService ??
        MobileWireguardProfileImportService(
          navigatorContextResolver: () => rootNavigatorKey.currentContext,
        );
    final bool ownsConnectivityObserver = networkConnectivityObserver == null;
    final NetworkConnectivityObserver resolvedNetworkConnectivityObserver =
        networkConnectivityObserver ??
        MethodChannelNetworkConnectivityObserver();
    final bool ownsCompanionOnboardingServerService =
        companionOnboardingServerService == null;
    final CompanionOnboardingServerService
    resolvedCompanionOnboardingServerService =
        companionOnboardingServerService ??
        createDefaultCompanionOnboardingServerService();
    final bool ownsVpnCastRelayService = vpnCastRelayService == null;
    final VpnCastRelayService resolvedVpnCastRelayService =
        vpnCastRelayService ??
        UserspaceVpnCastRelayService(
          nativeEngine: sharedWireguardNativeEngine,
          tunnelService: resolvedWireguardTunnelService,
          connectivityObserver: resolvedNetworkConnectivityObserver,
        );
    final bool ownsVpnCastForegroundKeeperService =
        vpnCastForegroundKeeperService == null;
    final VpnCastForegroundKeeperService
    resolvedVpnCastForegroundKeeperService =
        vpnCastForegroundKeeperService ??
        MethodChannelVpnCastForegroundKeeperService();

    // WHY: Share a single pooled `IOHttpClientAdapter` (with loopback 'DIRECT'
    // proxy bypass) across all 6 Jellyfin services and a second shared pool
    // across all 3 Seerr services so TCP/TLS sockets are reused across calls.
    final sharedJellyfinHttpClientAdapter =
        JellyfinPooledHttpClientAdapterFactory.createAdapter();
    final sharedSeerrHttpClientAdapter =
        SeerrPooledHttpClientAdapterFactory.createAdapter();

    final JellyfinConnectionService resolvedJellyfinConnectionService =
        jellyfinConnectionService ??
        DioJellyfinConnectionService(
          httpClientAdapter: sharedJellyfinHttpClientAdapter,
        );
    final JellyfinMoviesService resolvedJellyfinMoviesService =
        jellyfinMoviesService ??
        DioJellyfinMoviesService(
          httpClientAdapter: sharedJellyfinHttpClientAdapter,
        );
    final JellyfinSeriesService resolvedJellyfinSeriesService =
        jellyfinSeriesService ??
        DioJellyfinSeriesService(
          httpClientAdapter: sharedJellyfinHttpClientAdapter,
        );
    final JellyfinMediaDetailService resolvedJellyfinMediaDetailService =
        jellyfinMediaDetailService ??
        DioJellyfinMediaDetailService(
          httpClientAdapter: sharedJellyfinHttpClientAdapter,
        );
    final JellyfinPlaybackService resolvedJellyfinPlaybackService =
        jellyfinPlaybackService ??
        DioJellyfinPlaybackService(
          httpClientAdapter: sharedJellyfinHttpClientAdapter,
        );
    final JellyfinRecommendationSeedService
    resolvedJellyfinRecommendationSeedService =
        jellyfinRecommendationSeedService ??
        DioJellyfinRecommendationSeedService(
          httpClientAdapter: sharedJellyfinHttpClientAdapter,
        );
    final OpenfinPlayerEngineFactory resolvedPlayerEngineFactory =
        playerEngineFactory ?? const MediaKitPlayerEngineFactory();
    final OpenfinPlayerEngineFactory resolvedTrailerPlayerEngineFactory =
        playerEngineFactory ?? const HybridTrailerPlayerEngineFactory();
    // WHY: Ambient detail-header trailers use the compact `ambientTrailer`
    // buffer profile (6 MiB / 1 MiB / 10s) and suppress 4 Hz YouTube WebView
    // `timeupdate` IPC because no timeline scrubber is displayed.
    final OpenfinPlayerEngineFactory resolvedAmbientTrailerPlayerEngineFactory =
        playerEngineFactory ??
        const HybridTrailerPlayerEngineFactory(
          mediaKitProfile: MediaKitEngineProfile.ambientTrailer,
          emitYoutubeProgressEvents: false,
        );
    final PlayerDeviceControlService resolvedPlayerDeviceControlService =
        playerDeviceControlService ?? MobilePlayerDeviceControlService();
    final bool ownsPlayerCastService = playerCastService == null;
    final PlayerCastService resolvedPlayerCastService =
        playerCastService ??
        MethodChannelPlayerCastService(
          isAuthorizedLanRelayUrl:
              resolvedVpnCastRelayService.isAuthorizedActiveRelayUrl,
        );
    final PlayerVideoSurfaceBuilder resolvedPlayerVideoSurfaceBuilder =
        playerVideoSurfaceBuilder ??
        (
          BuildContext context,
          OpenfinPlayerEngine engine,
          PlayerVideoFitMode videoFit,
          SubtitleAppearancePreferences subtitlePreferences,
        ) {
          if (engine is HybridTrailerPlayerEngine) {
            return TrailerVideoSurfaceWidget(
              engine: engine,
              videoFit: videoFit,
              subtitlePreferences: subtitlePreferences,
            );
          }
          if (engine is YoutubeIframePlayerEngine) {
            return YoutubeIframeVideoSurfaceWidget(engine: engine);
          }
          if (engine is MediaKitPlayerEngine) {
            return MediaKitVideoSurfaceWidget(
              engine: engine,
              videoFit: videoFit,
              subtitlePreferences: subtitlePreferences,
            );
          }
          return const ColoredBox(color: _fallbackVideoSurfaceColor);
        };
    final TrailerStreamResolverService resolvedTrailerStreamResolverService =
        trailerStreamResolverService ??
        const DirectTrailerStreamResolverService();
    final ExternalUrlLauncherService resolvedExternalUrlLauncherService =
        externalUrlLauncherService ?? const UrlLauncherExternalUrlService();
    final SeerrConnectionService resolvedSeerrConnectionService =
        seerrConnectionService ??
        DioSeerrConnectionService(
          httpClientAdapter: sharedSeerrHttpClientAdapter,
        );
    final SeerrCatalogueService resolvedSeerrCatalogueService =
        seerrCatalogueService ??
        DioSeerrCatalogueService(
          httpClientAdapter: sharedSeerrHttpClientAdapter,
        );
    final SeerrMediaDetailService resolvedSeerrMediaDetailService =
        seerrMediaDetailService ??
        DioSeerrMediaDetailService(
          httpClientAdapter: sharedSeerrHttpClientAdapter,
        );

    // Pre-create the persistent service instances and run parallel startup
    // hydration through them so their internal memory caches are pre-warmed
    // before Frame 1 mounts.
    final PersistentThemePreferencesService themePreferencesService =
        PersistentThemePreferencesService(keyValueStore: localKeyValueStore);
    final PersistentLanguagePreferenceService languagePreferenceService =
        PersistentLanguagePreferenceService(keyValueStore: localKeyValueStore);
    // Uses PersistentFeatureFlagService's default OpenfinAppPlatform.mobile
    // scope so mobile-only Cast flags stay active while TV-only flags remain
    // hidden and disabled.
    final PersistentFeatureFlagService featureFlagService =
        PersistentFeatureFlagService(
          definitions: flagDefinitions,
          keyValueStore: localKeyValueStore,
        );
    final PersistentComponentVariantPreferencesService
    componentVariantPreferencesService =
        PersistentComponentVariantPreferencesService(
          keyValueStore: localKeyValueStore,
        );
    final PersistentMediaDetailPreferencesService
    mediaDetailPreferencesService = PersistentMediaDetailPreferencesService(
      keyValueStore: localKeyValueStore,
    );
    final PersistentSubtitlePreferencesService subtitlePreferencesService =
        PersistentSubtitlePreferencesService(keyValueStore: localKeyValueStore);
    final NetworkTransportPreferencesService
    resolvedNetworkTransportPreferencesService =
        networkTransportPreferencesService ??
        PersistentNetworkTransportPreferencesService(
          keyValueStore: localKeyValueStore,
          secureKeyValueStore: resolvedSecureStore,
        );

    final LocalStartupPreferencesHydrationService hydrationService =
        LocalStartupPreferencesHydrationService(
          themePreferencesService: themePreferencesService,
          languagePreferenceService: languagePreferenceService,
          featureFlagService: featureFlagService,
          componentVariantPreferencesService:
              componentVariantPreferencesService,
          mediaDetailPreferencesService: mediaDetailPreferencesService,
          subtitlePreferencesService: subtitlePreferencesService,
          networkTransportPreferencesService:
              resolvedNetworkTransportPreferencesService,
        );

    final ObjectResult<StartupPreferencesSnapshot> hydrationResult =
        await hydrationService.hydrateStartupPreferences(
          const HydrateStartupPreferencesRequest(),
        );

    final StartupPreferencesSnapshot resolvedSnapshot =
        hydrationResult.data ??
        StartupPreferencesSnapshot(
          themePreferences: OpenfinThemePreferences.defaultPreferences,
          themeRecoveryError: hydrationResult.error,
          languagePreference: OpenfinLanguagePreference.system,
          featureFlags: const <FeatureFlagState>[],
        );

    return ProviderScope(
      key: scopeKey,
      overrides: [
        openfinAppPlatformProvider.overrideWithValue(OpenfinAppPlatform.mobile),
        mobileRootNavigatorKeyProvider.overrideWithValue(rootNavigatorKey),
        localKeyValueStoreProvider.overrideWithValue(localKeyValueStore),
        secureKeyValueStoreProvider.overrideWithValue(resolvedSecureStore),
        networkTransportPreferencesServiceProvider.overrideWithValue(
          resolvedNetworkTransportPreferencesService,
        ),
        wireguardProfileVaultServiceProvider.overrideWithValue(
          resolvedWireguardVaultService,
        ),
        wireguardTunnelServiceProvider.overrideWithValue(
          resolvedWireguardTunnelService,
        ),
        wireguardProfileImportServiceProvider.overrideWithValue(
          resolvedWireguardImportService,
        ),
        networkConnectivityObserverProvider.overrideWith((Ref ref) {
          if (ownsConnectivityObserver) {
            ref.onDispose(() {
              unawaited(resolvedNetworkConnectivityObserver.disposeObserver());
            });
          }
          return resolvedNetworkConnectivityObserver;
        }),
        companionOnboardingServerServiceProvider.overrideWith((Ref ref) {
          if (ownsCompanionOnboardingServerService) {
            ref.onDispose(() {
              unawaited(
                resolvedCompanionOnboardingServerService.stopSession(
                  const StopCompanionOnboardingRequest(reason: 'app_disposed'),
                ),
              );
            });
          }
          return resolvedCompanionOnboardingServerService;
        }),
        jellyfinConnectionServiceProvider.overrideWithValue(
          resolvedJellyfinConnectionService,
        ),
        jellyfinLibraryMoviesServiceProvider.overrideWithValue(
          resolvedJellyfinMoviesService,
        ),
        jellyfinLibrarySeriesServiceProvider.overrideWithValue(
          resolvedJellyfinSeriesService,
        ),
        jellyfinMediaDetailServiceProvider.overrideWithValue(
          resolvedJellyfinMediaDetailService,
        ),
        libraryMediaDetailPreferencesProvider.overrideWith(
          (Ref ref) => ref.watch(
            mediaDetailPreferencesProvider.select(
              (MediaDetailPreferencesViewState state) => state.preferences,
            ),
          ),
        ),
        libraryActiveDetailVariantProvider.overrideWith(
          (Ref ref) => ref.watch(
            resolvedComponentVariantProvider(ComponentSlotIds.mediaDetail),
          ),
        ),
        libraryResetDetailVariantCallbackProvider.overrideWith(
          (Ref ref) =>
              () => ref
                  .read(componentVariantPreferencesProvider.notifier)
                  .resetSlot(ComponentSlotIds.mediaDetail),
        ),
        libraryJellyfinSessionProvider.overrideWith((Ref ref) {
          final ({
            JellyfinConnectionStatus status,
            JellyfinSessionCredentials? credentials,
          })
          connectionSlice = ref.watch(
            jellyfinConnectionProvider.select(
              (JellyfinConnectionViewState state) =>
                  (status: state.status, credentials: state.credentials),
            ),
          );
          final ({
            NetworkTransportMode effectiveMode,
            bool hasHydrated,
            bool isVpnSetupRequired,
            bool isVpnDisconnected,
            bool isConnectingOrReconnecting,
            WireguardConnectionStatus status,
            String? loopbackBridgeBaseUrl,
            String? registeredOrigin,
            String allowedIpSignature,
          })
          routingSlice = ref.watch(
            networkTransportProvider.select(_selectJellyfinRoutingSnapshot),
          );
          final JellyfinConnectionViewState connectionState = ref.read(
            jellyfinConnectionProvider,
          );
          final NetworkTransportViewState transportState = ref.read(
            networkTransportProvider,
          );
          final JellyfinSessionCredentials? credentials =
              connectionSlice.credentials;
          final bool isTunnelConnecting =
              routingSlice.effectiveMode == NetworkTransportMode.vpn &&
              (!routingSlice.hasHydrated ||
                  routingSlice.isConnectingOrReconnecting);
          final bool isRestoring =
              (connectionSlice.status == JellyfinConnectionStatus.connecting &&
                  credentials == null) ||
              (credentials != null && isTunnelConnecting);
          final String? wireServerUrl = connectionState.resolveWireBaseUrl(
            effectiveMode: routingSlice.effectiveMode,
            telemetry: transportState.telemetry,
            allowedIpBlocks: transportState.allowedIpBlocks,
          );
          final bool isMissingActiveModeUrl = connectionState
              .isMissingServerUrlForMode(routingSlice.effectiveMode);
          return LibraryJellyfinSessionState(
            isConfigured:
                credentials != null &&
                connectionSlice.status != JellyfinConnectionStatus.unconfigured,
            serverUrl: wireServerUrl,
            userId: credentials?.userId,
            deviceId: credentials?.deviceId,
            accessToken: credentials?.accessToken,
            isRestoring: isRestoring,
            isVpnSetupRequired:
                routingSlice.hasHydrated && routingSlice.isVpnSetupRequired,
            isVpnDisconnected:
                routingSlice.hasHydrated &&
                !isTunnelConnecting &&
                routingSlice.isVpnDisconnected,
            isMissingActiveModeUrl: isMissingActiveModeUrl,
          );
        }),
        libraryFeatureFlagsProvider.overrideWith((Ref ref) {
          return ref.watch(
            featureFlagsProvider.select((FeatureFlagsViewState flagsState) {
              final Map<String, bool> effectiveFlags =
                  flagsState.effectiveFlagsMap;
              final bool isModuleEnabled =
                  effectiveFlags[FeatureFlagIds.moduleLibrary] ?? true;
              final bool isDetailTrailersEnabled =
                  effectiveFlags[FeatureFlagIds.capabilityDetailTrailers] ??
                  true;
              return (
                isModuleEnabled: isModuleEnabled,
                isFiltersEnabled:
                    isModuleEnabled &&
                    (effectiveFlags[FeatureFlagIds.sectionLibraryFilters] ??
                        true),
                isPlayerEnabled:
                    effectiveFlags[FeatureFlagIds.capabilityPlayerEnabled] ??
                    true,
                isDetailTrailersEnabled: isDetailTrailersEnabled,
                isBackgroundTrailerAutoplayEnabled:
                    isDetailTrailersEnabled &&
                    (effectiveFlags[FeatureFlagIds
                            .detailFeatureBackgroundTrailerAutoplay] ??
                        true),
                isDetailCreditsEnabled:
                    effectiveFlags[FeatureFlagIds.capabilityDetailCredits] ??
                    true,
              );
            }),
          );
        }),
        libraryAmbientTrailerDependenciesProvider.overrideWith((Ref ref) {
          final AmbientTrailerFocusCoordinator focusCoordinator = ref.watch(
            ambientTrailerFocusCoordinatorProvider,
          );
          return (
            streamResolverService: resolvedTrailerStreamResolverService,
            playerEngineFactory: resolvedAmbientTrailerPlayerEngineFactory,
            focusCoordinator: focusCoordinator,
            videoSurfaceBuilder:
                (BuildContext context, OpenfinPlayerEngine engine) =>
                    resolvedPlayerVideoSurfaceBuilder(
                      context,
                      engine,
                      PlayerVideoFitMode.cover,
                      SubtitleAppearancePreferences.defaults,
                    ),
          );
        }),
        libraryOpenTrailerCallbackProvider.overrideWith((Ref ref) {
          final bool isTrailersEnabled = ref.watch(
            featureFlagsProvider.select(
              (FeatureFlagsViewState flagsState) =>
                  flagsState.effectiveFlagsMap[FeatureFlagIds
                      .capabilityDetailTrailers] ??
                  true,
            ),
          );
          if (!isTrailersEnabled) {
            return null;
          }
          return (TrailerPlaybackIntent intent) async {
            ref.read(ambientTrailerFocusCoordinatorProvider).notifyFocusLost();
            await ref
                .read(openfinMobileRouterProvider)
                .push<void>(OpenfinRoutePaths.trailerPlayer, extra: intent);
          };
        }),
        libraryPlaybackCallbackProvider.overrideWith((Ref ref) {
          final bool isPlayerEnabled = ref.watch(
            featureFlagsProvider.select(
              (FeatureFlagsViewState flagsState) =>
                  flagsState.effectiveFlagsMap[FeatureFlagIds
                      .capabilityPlayerEnabled] ??
                  true,
            ),
          );
          if (!isPlayerEnabled) {
            return null;
          }
          return (MediaPlaybackIntent intent) async {
            ref.read(ambientTrailerFocusCoordinatorProvider).notifyFocusLost();
            await ref
                .read(openfinMobileRouterProvider)
                .push<void>(OpenfinRoutePaths.player, extra: intent);
          };
        }),
        jellyfinPlaybackServiceProvider.overrideWithValue(
          resolvedJellyfinPlaybackService,
        ),
        playerEngineFactoryProvider.overrideWithValue(
          resolvedPlayerEngineFactory,
        ),
        trailerPlayerEngineFactoryProvider.overrideWithValue(
          resolvedTrailerPlayerEngineFactory,
        ),
        playerDeviceControlServiceProvider.overrideWithValue(
          resolvedPlayerDeviceControlService,
        ),
        playerCastServiceProvider.overrideWith((Ref ref) {
          if (ownsPlayerCastService) {
            ref.onDispose(() {
              unawaited(
                resolvedPlayerCastService.disposeService(
                  const CastPlaybackCommandRequest(),
                ),
              );
            });
          }
          return resolvedPlayerCastService;
        }),
        vpnCastRelayServiceProvider.overrideWith((Ref ref) {
          if (ownsVpnCastRelayService &&
              resolvedVpnCastRelayService is UserspaceVpnCastRelayService) {
            ref.onDispose(() {
              unawaited(resolvedVpnCastRelayService.dispose());
            });
          }
          return resolvedVpnCastRelayService;
        }),
        vpnCastForegroundKeeperServiceProvider.overrideWith((Ref ref) {
          if (ownsVpnCastForegroundKeeperService) {
            ref.onDispose(() {
              unawaited(
                resolvedVpnCastForegroundKeeperService.disposeService(
                  const StopVpnCastForegroundRequest(reason: 'app_disposed'),
                ),
              );
            });
          }
          return resolvedVpnCastForegroundKeeperService;
        }),
        playerVideoSurfaceBuilderProvider.overrideWithValue(
          resolvedPlayerVideoSurfaceBuilder,
        ),
        trailerStreamResolverServiceProvider.overrideWithValue(
          resolvedTrailerStreamResolverService,
        ),
        externalUrlLauncherServiceProvider.overrideWithValue(
          resolvedExternalUrlLauncherService,
        ),
        trailerCapabilityEnabledProvider.overrideWith(
          (Ref ref) => ref.watch(
            featureFlagsProvider.select(
              (FeatureFlagsViewState flagsState) =>
                  flagsState.effectiveFlagsMap[FeatureFlagIds
                      .capabilityDetailTrailers] ??
                  true,
            ),
          ),
        ),
        playerJellyfinSessionProvider.overrideWith((Ref ref) {
          final ({
            JellyfinConnectionStatus status,
            JellyfinSessionCredentials? credentials,
          })
          connectionSlice = ref.watch(
            jellyfinConnectionProvider.select(
              (JellyfinConnectionViewState state) =>
                  (status: state.status, credentials: state.credentials),
            ),
          );
          final ({
            NetworkTransportMode effectiveMode,
            bool hasHydrated,
            bool isVpnSetupRequired,
            bool isVpnDisconnected,
            bool isConnectingOrReconnecting,
            WireguardConnectionStatus status,
            String? loopbackBridgeBaseUrl,
            String? registeredOrigin,
            String allowedIpSignature,
          })
          routingSlice = ref.watch(
            networkTransportProvider.select(_selectJellyfinRoutingSnapshot),
          );
          final JellyfinConnectionViewState connectionState = ref.read(
            jellyfinConnectionProvider,
          );
          final NetworkTransportViewState transportState = ref.read(
            networkTransportProvider,
          );
          final JellyfinSessionCredentials? credentials =
              connectionSlice.credentials;
          final String? wireServerUrl = connectionState.resolveWireBaseUrl(
            effectiveMode: routingSlice.effectiveMode,
            telemetry: transportState.telemetry,
            allowedIpBlocks: transportState.allowedIpBlocks,
          );
          final String? resolvedVpnUpstreamOrigin =
              routingSlice.effectiveMode == NetworkTransportMode.vpn
              ? (routingSlice.registeredOrigin ??
                    OpenfinServerUrlValidator.extractCanonicalOrigin(
                      credentials?.resolveLogicalServerUrl(
                            NetworkTransportMode.vpn,
                          ) ??
                          '',
                    ))
              : null;
          return PlayerJellyfinSessionState(
            isConfigured:
                wireServerUrl != null &&
                credentials != null &&
                connectionSlice.status != JellyfinConnectionStatus.unconfigured,
            serverUrl: wireServerUrl,
            vpnUpstreamOrigin: resolvedVpnUpstreamOrigin,
            userId: credentials?.userId,
            deviceId: credentials?.deviceId,
            accessToken: credentials?.accessToken,
          );
        }),
        playerFeatureFlagsProvider.overrideWith((Ref ref) {
          final ({
            bool isPlayerEnabled,
            bool isSkipSegmentsEnabled,
            bool isAutoplayNextEnabled,
            bool isCastEnabled,
            bool isCastVpnRelayEnabled,
          })
          playerFlagSlice = ref.watch(
            featureFlagsProvider.select((FeatureFlagsViewState flagsState) {
              final Map<String, bool> effectiveFlags =
                  flagsState.effectiveFlagsMap;
              final bool isPlayerEnabled =
                  effectiveFlags[FeatureFlagIds.capabilityPlayerEnabled] ??
                  true;
              final bool isCastEnabled =
                  isPlayerEnabled &&
                  (effectiveFlags[FeatureFlagIds.playerFeatureCast] ?? true);
              final bool isWireguardEnabled =
                  effectiveFlags[FeatureFlagIds
                      .capabilityVpnWireguardEnabled] ??
                  true;
              return (
                isPlayerEnabled: isPlayerEnabled,
                isSkipSegmentsEnabled:
                    isPlayerEnabled &&
                    (effectiveFlags[FeatureFlagIds.playerFeatureSkipSegments] ??
                        true),
                isAutoplayNextEnabled:
                    isPlayerEnabled &&
                    (effectiveFlags[FeatureFlagIds
                            .playerFeatureAutoplayNextEpisode] ??
                        true),
                isCastEnabled: isCastEnabled,
                isCastVpnRelayEnabled:
                    isCastEnabled &&
                    isWireguardEnabled &&
                    (effectiveFlags[FeatureFlagIds.playerFeatureCastVpnRelay] ??
                        true),
              );
            }),
          );
          final bool isVpnTransportActive = ref.watch(
            networkTransportProvider.select(
              (NetworkTransportViewState state) =>
                  state.effectiveMode == NetworkTransportMode.vpn,
            ),
          );
          return PlayerFeatureFlagsState(
            isPlayerEnabled: playerFlagSlice.isPlayerEnabled,
            isSkipSegmentsEnabled: playerFlagSlice.isSkipSegmentsEnabled,
            isAutoplayNextEnabled: playerFlagSlice.isAutoplayNextEnabled,
            isCastEnabled: playerFlagSlice.isCastEnabled,
            isCastVpnRelayEnabled: playerFlagSlice.isCastVpnRelayEnabled,
            isVpnTransportActive: isVpnTransportActive,
          );
        }),
        playerSubtitlePreferencesProvider.overrideWith(
          (Ref ref) => ref.watch(
            subtitlePreferencesProvider.select(
              (SubtitlePreferencesViewState state) => state.preferences,
            ),
          ),
        ),
        playerActiveHudVariantProvider.overrideWith(
          (Ref ref) => ref.watch(
            resolvedComponentVariantProvider(ComponentSlotIds.videoPlayerHud),
          ),
        ),
        seerrConnectionServiceProvider.overrideWithValue(
          resolvedSeerrConnectionService,
        ),
        seerrCatalogueServiceProvider.overrideWithValue(
          resolvedSeerrCatalogueService,
        ),
        seerrMediaDetailServiceProvider.overrideWithValue(
          resolvedSeerrMediaDetailService,
        ),
        catalogueMediaDetailPreferencesProvider.overrideWith(
          (Ref ref) => ref.watch(
            mediaDetailPreferencesProvider.select(
              (MediaDetailPreferencesViewState state) => state.preferences,
            ),
          ),
        ),
        catalogueActiveDetailVariantProvider.overrideWith(
          (Ref ref) => ref.watch(
            resolvedComponentVariantProvider(ComponentSlotIds.mediaDetail),
          ),
        ),
        catalogueResetDetailVariantCallbackProvider.overrideWith(
          (Ref ref) =>
              () => ref
                  .read(componentVariantPreferencesProvider.notifier)
                  .resetSlot(ComponentSlotIds.mediaDetail),
        ),
        catalogueActiveCarouselVariantProvider.overrideWith(
          (Ref ref) => ref.watch(
            resolvedComponentVariantProvider(ComponentSlotIds.mediaCarousel),
          ),
        ),
        catalogueResetCarouselVariantCallbackProvider.overrideWith(
          (Ref ref) =>
              () => ref
                  .read(componentVariantPreferencesProvider.notifier)
                  .resetSlot(ComponentSlotIds.mediaCarousel),
        ),
        catalogueJellyfinSeedResolverProvider.overrideWith((Ref ref) {
          // WHY: Select strictly the recommendations flag boolean and active
          // Jellyfin wire-routing credentials tuple so RX/TX byte counter ticks
          // and unrelated flag toggles never allocate a fresh closure or
          // restart `CatalogueForYouRailNotifier(recommendations)`.
          final bool isRecommendationsAllowed = ref.watch(
            featureFlagsProvider.select((FeatureFlagsViewState flagsState) {
              final Map<String, bool> effectiveFlags =
                  flagsState.effectiveFlagsMap;
              return (effectiveFlags[FeatureFlagIds.moduleCatalogue] ?? true) &&
                  (effectiveFlags[FeatureFlagIds
                          .sectionCatalogueRecommendations] ??
                      true);
            }),
          );
          if (!isRecommendationsAllowed) {
            return null;
          }
          final ({
            bool isConfigured,
            String? userId,
            String? deviceId,
            String? accessToken,
            String? webServerUrl,
            String? vpnServerUrl,
            bool useSameUrlForVpn,
          })
          credentialSlice = ref.watch(
            jellyfinConnectionProvider.select(
              (JellyfinConnectionViewState state) => (
                isConfigured:
                    state.credentials != null &&
                    state.status != JellyfinConnectionStatus.unconfigured,
                userId: state.credentials?.userId,
                deviceId: state.credentials?.deviceId,
                accessToken: state.credentials?.accessToken,
                webServerUrl: state.credentials?.serverUrl,
                vpnServerUrl: state.credentials?.vpnServerUrl,
                useSameUrlForVpn: state.credentials?.useSameUrlForVpn ?? true,
              ),
            ),
          );
          ref.watch(
            networkTransportProvider.select(_selectJellyfinRoutingSnapshot),
          );
          final JellyfinConnectionViewState jellyfinConnection = ref.read(
            jellyfinConnectionProvider,
          );
          final NetworkTransportViewState transportState = ref.read(
            networkTransportProvider,
          );
          final String? wireServerUrl = jellyfinConnection.resolveWireBaseUrl(
            effectiveMode: transportState.effectiveMode,
            telemetry: transportState.telemetry,
            allowedIpBlocks: transportState.allowedIpBlocks,
          );
          if (!credentialSlice.isConfigured ||
              wireServerUrl == null ||
              credentialSlice.userId == null ||
              credentialSlice.deviceId == null ||
              credentialSlice.accessToken == null) {
            return null;
          }
          final String resolvedUserId = credentialSlice.userId!;
          final String resolvedDeviceId = credentialSlice.deviceId!;
          final String resolvedAccessToken = credentialSlice.accessToken!;
          return ({
            int limit = GetJellyfinRecommendationSeedsRequest.defaultSeedLimit,
          }) {
            return resolvedJellyfinRecommendationSeedService
                .getRecommendationSeeds(
                  GetJellyfinRecommendationSeedsRequest(
                    serverUrl: wireServerUrl,
                    userId: resolvedUserId,
                    deviceId: resolvedDeviceId,
                    accessToken: resolvedAccessToken,
                    limit: limit,
                  ),
                );
          };
        }),
        catalogueJellyfinCrossLinkResolverProvider.overrideWith((Ref ref) {
          // WHY: Select strictly the cross-link flag boolean and active
          // Jellyfin wire-routing credentials tuple so RX/TX telemetry ticks
          // and unrelated flag toggles never allocate a fresh closure or
          // re-trigger cross-link lookups in `CatalogueMediaDetailNotifier`.
          final bool isCrossLinkAllowed = ref.watch(
            featureFlagsProvider.select((FeatureFlagsViewState flagsState) {
              final Map<String, bool> effectiveFlags =
                  flagsState.effectiveFlagsMap;
              return (effectiveFlags[FeatureFlagIds.moduleCatalogue] ?? true) &&
                  (effectiveFlags[FeatureFlagIds.moduleLibrary] ?? true) &&
                  (effectiveFlags[FeatureFlagIds
                          .sectionDetailJellyfinCrossLink] ??
                      true);
            }),
          );
          if (!isCrossLinkAllowed) {
            return null;
          }
          final ({
            bool isConfigured,
            String? userId,
            String? deviceId,
            String? accessToken,
            String? webServerUrl,
            String? vpnServerUrl,
            bool useSameUrlForVpn,
          })
          credentialSlice = ref.watch(
            jellyfinConnectionProvider.select(
              (JellyfinConnectionViewState state) => (
                isConfigured:
                    state.credentials != null &&
                    state.status != JellyfinConnectionStatus.unconfigured,
                userId: state.credentials?.userId,
                deviceId: state.credentials?.deviceId,
                accessToken: state.credentials?.accessToken,
                webServerUrl: state.credentials?.serverUrl,
                vpnServerUrl: state.credentials?.vpnServerUrl,
                useSameUrlForVpn: state.credentials?.useSameUrlForVpn ?? true,
              ),
            ),
          );
          ref.watch(
            networkTransportProvider.select(_selectJellyfinRoutingSnapshot),
          );
          final JellyfinConnectionViewState jellyfinConnection = ref.read(
            jellyfinConnectionProvider,
          );
          final NetworkTransportViewState transportState = ref.read(
            networkTransportProvider,
          );
          final String? wireServerUrl = jellyfinConnection.resolveWireBaseUrl(
            effectiveMode: transportState.effectiveMode,
            telemetry: transportState.telemetry,
            allowedIpBlocks: transportState.allowedIpBlocks,
          );
          if (!credentialSlice.isConfigured ||
              wireServerUrl == null ||
              credentialSlice.userId == null ||
              credentialSlice.deviceId == null ||
              credentialSlice.accessToken == null) {
            return null;
          }
          final JellyfinMediaDetailService jellyfinDetailService = ref.watch(
            jellyfinMediaDetailServiceProvider,
          );
          final String resolvedUserId = credentialSlice.userId!;
          final String resolvedDeviceId = credentialSlice.deviceId!;
          final String resolvedAccessToken = credentialSlice.accessToken!;
          return ({
            required SeerrMediaType mediaType,
            required int tmdbId,
            String? imdbId,
          }) {
            return jellyfinDetailService.findItemByExternalIds(
              FindJellyfinItemByExternalIdsRequest(
                serverUrl: wireServerUrl,
                userId: resolvedUserId,
                deviceId: resolvedDeviceId,
                accessToken: resolvedAccessToken,
                mediaType: mediaType,
                tmdbId: tmdbId,
                imdbId: imdbId,
              ),
            );
          };
        }),
        catalogueOpenOnJellyfinCallbackProvider.overrideWith((Ref ref) {
          return (JellyfinCrossLinkMatch match) {
            ref.read(ambientTrailerFocusCoordinatorProvider).notifyFocusLost();
            final Uri targetUri = Uri(
              path: OpenfinRoutePaths.library,
              queryParameters: <String, String>{
                'openItemId': match.jellyfinItemId,
                'openMediaType': match.isSeries ? 'tv' : 'movie',
              },
            );
            ref.read(openfinMobileRouterProvider).go(targetUri.toString());
          };
        }),
        catalogueAmbientTrailerDependenciesProvider.overrideWith((Ref ref) {
          final AmbientTrailerFocusCoordinator focusCoordinator = ref.watch(
            ambientTrailerFocusCoordinatorProvider,
          );
          return (
            streamResolverService: resolvedTrailerStreamResolverService,
            playerEngineFactory: resolvedAmbientTrailerPlayerEngineFactory,
            focusCoordinator: focusCoordinator,
            videoSurfaceBuilder:
                (BuildContext context, OpenfinPlayerEngine engine) =>
                    resolvedPlayerVideoSurfaceBuilder(
                      context,
                      engine,
                      PlayerVideoFitMode.cover,
                      SubtitleAppearancePreferences.defaults,
                    ),
          );
        }),
        catalogueOpenTrailerCallbackProvider.overrideWith((Ref ref) {
          final bool isTrailersEnabled = ref.watch(
            featureFlagsProvider.select(
              (FeatureFlagsViewState flagsState) =>
                  flagsState.effectiveFlagsMap[FeatureFlagIds
                      .capabilityDetailTrailers] ??
                  true,
            ),
          );
          if (!isTrailersEnabled) {
            return null;
          }
          return (TrailerPlaybackIntent intent) async {
            ref.read(ambientTrailerFocusCoordinatorProvider).notifyFocusLost();
            await ref
                .read(openfinMobileRouterProvider)
                .push<void>(OpenfinRoutePaths.trailerPlayer, extra: intent);
          };
        }),
        catalogueSeerrSessionProvider.overrideWith((Ref ref) {
          final ({
            SeerrConnectionStatus status,
            SeerrSessionCredentials? credentials,
            String? profileUserId,
            int userPermissions,
          })
          connectionSlice = ref.watch(
            seerrConnectionProvider.select(
              (SeerrConnectionViewState state) => (
                status: state.status,
                credentials: state.credentials,
                profileUserId: state.userProfile?.userId,
                userPermissions: state.userProfile?.permissions ?? 0,
              ),
            ),
          );
          final ({
            NetworkTransportMode effectiveMode,
            bool hasHydrated,
            bool isVpnSetupRequired,
            bool isVpnDisconnected,
            bool isConnectingOrReconnecting,
            WireguardConnectionStatus status,
            String? loopbackBridgeBaseUrl,
            String? registeredOrigin,
            String allowedIpSignature,
          })
          routingSlice = ref.watch(
            networkTransportProvider.select(_selectSeerrRoutingSnapshot),
          );
          final OpenfinLanguagePreference languagePreference = ref.watch(
            languagePreferenceProvider.select(
              (LanguagePreferenceViewState state) => state.preference,
            ),
          );
          final SeerrConnectionViewState connectionState = ref.read(
            seerrConnectionProvider,
          );
          final NetworkTransportViewState transportState = ref.read(
            networkTransportProvider,
          );
          final SeerrSessionCredentials? credentials =
              connectionSlice.credentials;
          final String resolvedLanguageCode =
              languagePreference.languageCode ??
              simulatedOsLocale?.languageCode ??
              WidgetsBinding.instance.platformDispatcher.locale.languageCode;
          final String normalizedLanguageCode =
              resolvedLanguageCode.toLowerCase() == 'fr' ? 'fr' : 'en';
          final bool isTunnelConnecting =
              routingSlice.effectiveMode == NetworkTransportMode.vpn &&
              (!routingSlice.hasHydrated ||
                  routingSlice.isConnectingOrReconnecting);
          final bool isRestoring =
              (connectionSlice.status == SeerrConnectionStatus.connecting &&
                  credentials == null) ||
              (credentials != null && isTunnelConnecting);
          final String? wireServerUrl = connectionState.resolveWireBaseUrl(
            effectiveMode: routingSlice.effectiveMode,
            telemetry: transportState.telemetry,
            allowedIpBlocks: transportState.allowedIpBlocks,
          );
          final bool isMissingActiveModeUrl = connectionState
              .isMissingServerUrlForMode(routingSlice.effectiveMode);
          final int? parsedProfileUserId = int.tryParse(
            connectionSlice.profileUserId?.trim() ?? '',
          );
          final int? parsedCredentialUserId = int.tryParse(
            credentials?.userId.trim() ?? '',
          );
          final int? resolvedUserId =
              (parsedProfileUserId != null && parsedProfileUserId > 0)
              ? parsedProfileUserId
              : (parsedCredentialUserId != null && parsedCredentialUserId > 0)
              ? parsedCredentialUserId
              : null;
          return CatalogueSeerrSessionState(
            isConfigured:
                credentials != null &&
                connectionSlice.status != SeerrConnectionStatus.unconfigured,
            languageCode: normalizedLanguageCode,
            serverUrl: wireServerUrl,
            sessionCredential: credentials?.sessionCredential,
            userId: resolvedUserId,
            userPermissions: connectionSlice.userPermissions,
            isRestoring: isRestoring,
            isVpnSetupRequired:
                routingSlice.hasHydrated && routingSlice.isVpnSetupRequired,
            isVpnDisconnected:
                routingSlice.hasHydrated &&
                !isTunnelConnecting &&
                routingSlice.isVpnDisconnected,
            isMissingActiveModeUrl: isMissingActiveModeUrl,
          );
        }),
        catalogueFeatureFlagsProvider.overrideWith((Ref ref) {
          return ref.watch(
            featureFlagsProvider.select((FeatureFlagsViewState flagsState) {
              final Map<String, bool> effectiveFlags =
                  flagsState.effectiveFlagsMap;
              final bool isModuleEnabled =
                  effectiveFlags[FeatureFlagIds.moduleCatalogue] ?? true;
              final bool isLibraryEnabled =
                  effectiveFlags[FeatureFlagIds.moduleLibrary] ?? true;
              final bool isDetailTrailersEnabled =
                  effectiveFlags[FeatureFlagIds.capabilityDetailTrailers] ??
                  true;
              return CatalogueFeatureFlagsState(
                isModuleEnabled: isModuleEnabled,
                isFiltersEnabled:
                    isModuleEnabled &&
                    (effectiveFlags[FeatureFlagIds.sectionCatalogueFilters] ??
                        true),
                isTrendingEnabled:
                    isModuleEnabled &&
                    (effectiveFlags[FeatureFlagIds.sectionCatalogueTrending] ??
                        true),
                isRecommendationsEnabled:
                    isModuleEnabled &&
                    (effectiveFlags[FeatureFlagIds
                            .sectionCatalogueRecommendations] ??
                        true),
                isWatchlistEnabled:
                    isModuleEnabled &&
                    (effectiveFlags[FeatureFlagIds.sectionCatalogueWatchlist] ??
                        true),
                isRecentRequestsEnabled:
                    isModuleEnabled &&
                    (effectiveFlags[FeatureFlagIds
                            .sectionCatalogueRecentRequests] ??
                        true),
                isPopularMoviesEnabled:
                    isModuleEnabled &&
                    (effectiveFlags[FeatureFlagIds
                            .sectionCataloguePopularMovies] ??
                        true),
                isPopularSeriesEnabled:
                    isModuleEnabled &&
                    (effectiveFlags[FeatureFlagIds
                            .sectionCataloguePopularSeries] ??
                        true),
                isUpcomingMoviesEnabled:
                    isModuleEnabled &&
                    (effectiveFlags[FeatureFlagIds
                            .sectionCatalogueUpcomingMovies] ??
                        true),
                isUpcomingSeriesEnabled:
                    isModuleEnabled &&
                    (effectiveFlags[FeatureFlagIds
                            .sectionCatalogueUpcomingSeries] ??
                        true),
                isJellyfinCrossLinkEnabled:
                    isModuleEnabled &&
                    isLibraryEnabled &&
                    (effectiveFlags[FeatureFlagIds
                            .sectionDetailJellyfinCrossLink] ??
                        true),
                isDetailTrailersEnabled: isDetailTrailersEnabled,
                isBackgroundTrailerAutoplayEnabled:
                    isDetailTrailersEnabled &&
                    (effectiveFlags[FeatureFlagIds
                            .detailFeatureBackgroundTrailerAutoplay] ??
                        true),
                isDetailCreditsEnabled:
                    effectiveFlags[FeatureFlagIds.capabilityDetailCredits] ??
                    true,
              );
            }),
          );
        }),
        themePreferencesServiceProvider.overrideWithValue(
          themePreferencesService,
        ),
        languagePreferenceServiceProvider.overrideWithValue(
          languagePreferenceService,
        ),
        featureFlagServiceProvider.overrideWithValue(featureFlagService),
        componentVariantPreferencesServiceProvider.overrideWithValue(
          componentVariantPreferencesService,
        ),
        mediaDetailPreferencesServiceProvider.overrideWithValue(
          mediaDetailPreferencesService,
        ),
        subtitlePreferencesServiceProvider.overrideWithValue(
          subtitlePreferencesService,
        ),
        componentRegistryProvider.overrideWithValue(resolvedComponentRegistry),
        startupPreferencesSnapshotProvider.overrideWithValue(resolvedSnapshot),
        mobileModuleRegistryProvider.overrideWithValue(resolvedRegistry),
        featureFlagDefinitionsProvider.overrideWithValue(flagDefinitions),
      ],
      child: OpenfinMobileApp(locale: simulatedOsLocale),
    );
  }

  /// Projects strictly Jellyfin-routing-relevant fields from
  /// [NetworkTransportViewState] so live RX/TX byte counter ticks, handshake
  /// timestamp refreshes, form toggles, and unrelated errors never trigger
  /// downstream Jellyfin session or cross-link/seed resolver recomputations.
  static ({
    NetworkTransportMode effectiveMode,
    bool hasHydrated,
    bool isVpnSetupRequired,
    bool isVpnDisconnected,
    bool isConnectingOrReconnecting,
    WireguardConnectionStatus status,
    String? loopbackBridgeBaseUrl,
    String? registeredOrigin,
    String allowedIpSignature,
  })
  _selectJellyfinRoutingSnapshot(NetworkTransportViewState state) {
    return (
      effectiveMode: state.effectiveMode,
      hasHydrated: state.hasHydrated,
      isVpnSetupRequired: state.isVpnSetupRequired,
      isVpnDisconnected: state.isVpnDisconnected,
      isConnectingOrReconnecting:
          state.telemetry.status.isConnectingOrReconnecting,
      status: state.telemetry.status,
      loopbackBridgeBaseUrl: state.telemetry.loopbackBridgeBaseUrl,
      registeredOrigin:
          state.telemetry.registeredOriginsBySlot[VpnOriginSlot.jellyfin],
      allowedIpSignature:
          state.storedProfile?.peerConfig.allowedIps.join(',') ?? '',
    );
  }

  /// Projects strictly Seerr-routing-relevant fields from
  /// [NetworkTransportViewState] so live RX/TX byte counter ticks, handshake
  /// timestamp refreshes, form toggles, and unrelated errors never trigger
  /// downstream Catalogue/For You session reloads.
  static ({
    NetworkTransportMode effectiveMode,
    bool hasHydrated,
    bool isVpnSetupRequired,
    bool isVpnDisconnected,
    bool isConnectingOrReconnecting,
    WireguardConnectionStatus status,
    String? loopbackBridgeBaseUrl,
    String? registeredOrigin,
    String allowedIpSignature,
  })
  _selectSeerrRoutingSnapshot(NetworkTransportViewState state) {
    return (
      effectiveMode: state.effectiveMode,
      hasHydrated: state.hasHydrated,
      isVpnSetupRequired: state.isVpnSetupRequired,
      isVpnDisconnected: state.isVpnDisconnected,
      isConnectingOrReconnecting:
          state.telemetry.status.isConnectingOrReconnecting,
      status: state.telemetry.status,
      loopbackBridgeBaseUrl: state.telemetry.loopbackBridgeBaseUrl,
      registeredOrigin:
          state.telemetry.registeredOriginsBySlot[VpnOriginSlot.seerr],
      allowedIpSignature:
          state.storedProfile?.peerConfig.allowedIps.join(',') ?? '',
    );
  }
}
