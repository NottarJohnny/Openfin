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

import '../data/method_channel_player_cast_service.dart';
import '../data/mobile_player_device_control_service.dart';
import '../data/url_launcher_external_url_service.dart';
import '../module/mobile_module_catalog.dart';
import '../module/mobile_module_registry_provider.dart';
import '../navigation/openfin_mobile_router_provider.dart';
import '../presentation/providers/ambient_trailer_focus_coordinator_provider.dart';
import 'openfin_mobile_app.dart';

/// Pre-first-frame composition helper for `openfin_mobile`.
///
/// Constructs Openfin Mobile's [ModuleRegistry], pre-warms persistent theme,
/// language, and feature-flag services against [LocalKeyValueStore], executes
/// parallel startup hydration via [LocalStartupPreferencesHydrationService]
/// before `runApp`, and returns a configured root [ProviderScope] so Frame 1
/// renders immediately with persisted preferences, locale, dock items, and
/// initial route without startup flashes.
abstract final class OpenfinMobileBootstrap {
  /// Pure cinema black fallback surface color used when a non-`media_kit`
  /// fake player engine is injected in headless widget tests.
  static const Color _fallbackVideoSurfaceColor = Color(0xFF000000);

  /// Hydrates persisted non-sensitive startup preferences and returns a
  /// ready-to-mount root [ProviderScope] wrapping [OpenfinMobileApp].
  ///
  /// Injects pre-warmed [PersistentThemePreferencesService],
  /// [PersistentLanguagePreferenceService], [PersistentFeatureFlagService], and
  /// [PersistentComponentVariantPreferencesService] instances alongside
  /// [startupPreferencesSnapshotProvider], [componentRegistryProvider], and an
  /// isolated [SecureKeyValueStore] so runtime mutations post-hydration
  /// continue on the exact same service caches.
  static Future<ProviderScope> createRootScope({
    required LocalKeyValueStore localKeyValueStore,
    SecureKeyValueStore? secureKeyValueStore,
    JellyfinConnectionService? jellyfinConnectionService,
    JellyfinMoviesService? jellyfinMoviesService,
    JellyfinSeriesService? jellyfinSeriesService,
    JellyfinMediaDetailService? jellyfinMediaDetailService,
    JellyfinPlaybackService? jellyfinPlaybackService,
    JellyfinRecommendationSeedService? jellyfinRecommendationSeedService,
    OpenfinPlayerEngineFactory? playerEngineFactory,
    PlayerDeviceControlService? playerDeviceControlService,
    PlayerCastService? playerCastService,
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
    if (initializeMediaKit) {
      OpenfinPlayerBootstrap.ensureInitialized();
    }

    final ModuleRegistry resolvedRegistry =
        moduleRegistry ?? MobileModuleCatalog.buildRegistry();
    final ComponentRegistry resolvedComponentRegistry =
        componentRegistry ?? DefaultComponentCatalog.buildRegistry();
    final List<FeatureFlagDefinition> flagDefinitions =
        resolvedRegistry.registeredFeatureFlags;
    final SecureKeyValueStore resolvedSecureStore =
        secureKeyValueStore ?? InMemorySecureKeyValueStore();
    final JellyfinConnectionService resolvedJellyfinConnectionService =
        jellyfinConnectionService ?? DioJellyfinConnectionService();
    final JellyfinMoviesService resolvedJellyfinMoviesService =
        jellyfinMoviesService ?? DioJellyfinMoviesService();
    final JellyfinSeriesService resolvedJellyfinSeriesService =
        jellyfinSeriesService ?? DioJellyfinSeriesService();
    final JellyfinMediaDetailService resolvedJellyfinMediaDetailService =
        jellyfinMediaDetailService ?? DioJellyfinMediaDetailService();
    final JellyfinPlaybackService resolvedJellyfinPlaybackService =
        jellyfinPlaybackService ?? DioJellyfinPlaybackService();
    final JellyfinRecommendationSeedService
    resolvedJellyfinRecommendationSeedService =
        jellyfinRecommendationSeedService ??
        DioJellyfinRecommendationSeedService();
    final OpenfinPlayerEngineFactory resolvedPlayerEngineFactory =
        playerEngineFactory ?? const MediaKitPlayerEngineFactory();
    final OpenfinPlayerEngineFactory resolvedTrailerPlayerEngineFactory =
        playerEngineFactory ?? const HybridTrailerPlayerEngineFactory();
    final PlayerDeviceControlService resolvedPlayerDeviceControlService =
        playerDeviceControlService ?? MobilePlayerDeviceControlService();
    final PlayerCastService resolvedPlayerCastService =
        playerCastService ?? MethodChannelPlayerCastService();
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
        seerrConnectionService ?? DioSeerrConnectionService();
    final SeerrCatalogueService resolvedSeerrCatalogueService =
        seerrCatalogueService ?? DioSeerrCatalogueService();
    final SeerrMediaDetailService resolvedSeerrMediaDetailService =
        seerrMediaDetailService ?? DioSeerrMediaDetailService();

    // Pre-create the persistent service instances and run parallel startup
    // hydration through them so their internal memory caches are pre-warmed
    // before Frame 1 mounts.
    final PersistentThemePreferencesService themePreferencesService =
        PersistentThemePreferencesService(keyValueStore: localKeyValueStore);
    final PersistentLanguagePreferenceService languagePreferenceService =
        PersistentLanguagePreferenceService(keyValueStore: localKeyValueStore);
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

    final LocalStartupPreferencesHydrationService hydrationService =
        LocalStartupPreferencesHydrationService(
          themePreferencesService: themePreferencesService,
          languagePreferenceService: languagePreferenceService,
          featureFlagService: featureFlagService,
          componentVariantPreferencesService:
              componentVariantPreferencesService,
          mediaDetailPreferencesService: mediaDetailPreferencesService,
          subtitlePreferencesService: subtitlePreferencesService,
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
        localKeyValueStoreProvider.overrideWithValue(localKeyValueStore),
        secureKeyValueStoreProvider.overrideWithValue(resolvedSecureStore),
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
          (Ref ref) => ref.watch(mediaDetailPreferencesProvider).preferences,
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
          final JellyfinConnectionViewState connectionState = ref.watch(
            jellyfinConnectionProvider,
          );
          final JellyfinSessionCredentials? credentials =
              connectionState.credentials;
          final bool isRestoring =
              connectionState.status == JellyfinConnectionStatus.connecting &&
              credentials == null;
          return LibraryJellyfinSessionState(
            isConfigured:
                credentials != null &&
                connectionState.status != JellyfinConnectionStatus.unconfigured,
            serverUrl: credentials?.serverUrl,
            userId: credentials?.userId,
            deviceId: credentials?.deviceId,
            accessToken: credentials?.accessToken,
            isRestoring: isRestoring,
          );
        }),
        libraryFeatureFlagsProvider.overrideWith((Ref ref) {
          final Map<String, bool> effectiveFlags = ref
              .watch(featureFlagsProvider)
              .effectiveFlagsMap;
          final bool isModuleEnabled =
              effectiveFlags[FeatureFlagIds.moduleLibrary] ?? true;
          final bool isDetailTrailersEnabled =
              effectiveFlags[FeatureFlagIds.capabilityDetailTrailers] ?? true;
          return (
            isModuleEnabled: isModuleEnabled,
            isFiltersEnabled:
                isModuleEnabled &&
                (effectiveFlags[FeatureFlagIds.sectionLibraryFilters] ?? true),
            isPlayerEnabled:
                effectiveFlags[FeatureFlagIds.capabilityPlayerEnabled] ?? true,
            isDetailTrailersEnabled: isDetailTrailersEnabled,
            isBackgroundTrailerAutoplayEnabled:
                isDetailTrailersEnabled &&
                (effectiveFlags[FeatureFlagIds
                        .detailFeatureBackgroundTrailerAutoplay] ??
                    true),
          );
        }),
        libraryAmbientTrailerDependenciesProvider.overrideWith((Ref ref) {
          final AmbientTrailerFocusCoordinator focusCoordinator = ref.watch(
            ambientTrailerFocusCoordinatorProvider,
          );
          return (
            streamResolverService: resolvedTrailerStreamResolverService,
            playerEngineFactory: resolvedTrailerPlayerEngineFactory,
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
          final bool isTrailersEnabled =
              ref
                  .watch(featureFlagsProvider)
                  .effectiveFlagsMap[FeatureFlagIds.capabilityDetailTrailers] ??
              true;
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
          final bool isPlayerEnabled =
              ref
                  .watch(featureFlagsProvider)
                  .effectiveFlagsMap[FeatureFlagIds.capabilityPlayerEnabled] ??
              true;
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
        playerCastServiceProvider.overrideWithValue(resolvedPlayerCastService),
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
          (Ref ref) =>
              ref
                  .watch(featureFlagsProvider)
                  .effectiveFlagsMap[FeatureFlagIds.capabilityDetailTrailers] ??
              true,
        ),
        playerJellyfinSessionProvider.overrideWith((Ref ref) {
          final JellyfinConnectionViewState connectionState = ref.watch(
            jellyfinConnectionProvider,
          );
          final JellyfinSessionCredentials? credentials =
              connectionState.credentials;
          return PlayerJellyfinSessionState(
            isConfigured:
                credentials != null &&
                connectionState.status != JellyfinConnectionStatus.unconfigured,
            serverUrl: credentials?.serverUrl,
            userId: credentials?.userId,
            deviceId: credentials?.deviceId,
            accessToken: credentials?.accessToken,
          );
        }),
        playerFeatureFlagsProvider.overrideWith((Ref ref) {
          final Map<String, bool> effectiveFlags = ref
              .watch(featureFlagsProvider)
              .effectiveFlagsMap;
          final bool isPlayerEnabled =
              effectiveFlags[FeatureFlagIds.capabilityPlayerEnabled] ?? true;
          return PlayerFeatureFlagsState(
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
            isCastEnabled:
                isPlayerEnabled &&
                (effectiveFlags[FeatureFlagIds.playerFeatureCast] ?? true),
          );
        }),
        playerSubtitlePreferencesProvider.overrideWith(
          (Ref ref) => ref.watch(subtitlePreferencesProvider).preferences,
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
          (Ref ref) => ref.watch(mediaDetailPreferencesProvider).preferences,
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
          final Map<String, bool> effectiveFlags = ref
              .watch(featureFlagsProvider)
              .effectiveFlagsMap;
          final bool isRecommendationsAllowed =
              (effectiveFlags[FeatureFlagIds.moduleCatalogue] ?? true) &&
              (effectiveFlags[FeatureFlagIds.sectionCatalogueRecommendations] ??
                  true);
          final JellyfinConnectionViewState jellyfinConnection = ref.watch(
            jellyfinConnectionProvider,
          );
          final JellyfinSessionCredentials? credentials =
              jellyfinConnection.credentials;
          if (!isRecommendationsAllowed ||
              credentials == null ||
              jellyfinConnection.status ==
                  JellyfinConnectionStatus.unconfigured) {
            return null;
          }
          return ({
            int limit = GetJellyfinRecommendationSeedsRequest.defaultSeedLimit,
          }) {
            return resolvedJellyfinRecommendationSeedService
                .getRecommendationSeeds(
                  GetJellyfinRecommendationSeedsRequest(
                    serverUrl: credentials.serverUrl,
                    userId: credentials.userId,
                    deviceId: credentials.deviceId,
                    accessToken: credentials.accessToken,
                    limit: limit,
                  ),
                );
          };
        }),
        // Cross-module Jellyfin enrichment bridge: connects Seerr Catalogue
        // Detail to Jellyfin external-ID lookup strictly at the composition
        // root (zero horizontal feature_catalogue -> feature_library imports)
        // and reacts live to `section.detail.jellyfin_cross_link`.
        catalogueJellyfinCrossLinkResolverProvider.overrideWith((Ref ref) {
          final Map<String, bool> effectiveFlags = ref
              .watch(featureFlagsProvider)
              .effectiveFlagsMap;
          final bool isCrossLinkAllowed =
              (effectiveFlags[FeatureFlagIds.moduleCatalogue] ?? true) &&
              (effectiveFlags[FeatureFlagIds.moduleLibrary] ?? true) &&
              (effectiveFlags[FeatureFlagIds.sectionDetailJellyfinCrossLink] ??
                  true);
          final JellyfinConnectionViewState jellyfinConnection = ref.watch(
            jellyfinConnectionProvider,
          );
          final JellyfinSessionCredentials? credentials =
              jellyfinConnection.credentials;
          if (!isCrossLinkAllowed ||
              credentials == null ||
              jellyfinConnection.status ==
                  JellyfinConnectionStatus.unconfigured) {
            return null;
          }
          final JellyfinMediaDetailService jellyfinDetailService = ref.watch(
            jellyfinMediaDetailServiceProvider,
          );
          return ({
            required SeerrMediaType mediaType,
            required int tmdbId,
            String? imdbId,
          }) {
            return jellyfinDetailService.findItemByExternalIds(
              FindJellyfinItemByExternalIdsRequest(
                serverUrl: credentials.serverUrl,
                userId: credentials.userId,
                deviceId: credentials.deviceId,
                accessToken: credentials.accessToken,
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
            playerEngineFactory: resolvedTrailerPlayerEngineFactory,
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
          final bool isTrailersEnabled =
              ref
                  .watch(featureFlagsProvider)
                  .effectiveFlagsMap[FeatureFlagIds.capabilityDetailTrailers] ??
              true;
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
          final SeerrConnectionViewState connectionState = ref.watch(
            seerrConnectionProvider,
          );
          final LanguagePreferenceViewState languageState = ref.watch(
            languagePreferenceProvider,
          );
          final SeerrSessionCredentials? credentials =
              connectionState.credentials;
          final String resolvedLanguageCode =
              languageState.preference.languageCode ??
              simulatedOsLocale?.languageCode ??
              WidgetsBinding.instance.platformDispatcher.locale.languageCode;
          final String normalizedLanguageCode =
              resolvedLanguageCode.toLowerCase() == 'fr' ? 'fr' : 'en';
          final bool isRestoring =
              connectionState.status == SeerrConnectionStatus.connecting &&
              credentials == null;
          // WHY: Prefer the freshly validated positive numeric `userProfile.userId`,
          // falling back to `credentials.userId` when `userProfile` is not yet
          // hydrated or carries a blank/invalid ID so user-scoped Seerr rails
          // ("My Recent Requests", "My Watchlist") resolve reliably.
          final int? parsedProfileUserId = int.tryParse(
            connectionState.userProfile?.userId.trim() ?? '',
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
                connectionState.status != SeerrConnectionStatus.unconfigured,
            languageCode: normalizedLanguageCode,
            serverUrl: credentials?.serverUrl,
            sessionCredential: credentials?.sessionCredential,
            userId: resolvedUserId,
            userPermissions: connectionState.userProfile?.permissions ?? 0,
            isRestoring: isRestoring,
          );
        }),
        catalogueFeatureFlagsProvider.overrideWith((Ref ref) {
          final Map<String, bool> effectiveFlags = ref
              .watch(featureFlagsProvider)
              .effectiveFlagsMap;
          final bool isModuleEnabled =
              effectiveFlags[FeatureFlagIds.moduleCatalogue] ?? true;
          final bool isLibraryEnabled =
              effectiveFlags[FeatureFlagIds.moduleLibrary] ?? true;
          final bool isDetailTrailersEnabled =
              effectiveFlags[FeatureFlagIds.capabilityDetailTrailers] ?? true;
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
                (effectiveFlags[FeatureFlagIds.sectionCataloguePopularMovies] ??
                    true),
            isPopularSeriesEnabled:
                isModuleEnabled &&
                (effectiveFlags[FeatureFlagIds.sectionCataloguePopularSeries] ??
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
}
