import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_movies/feature_movies.dart';
import 'package:feature_series/feature_series.dart';
import 'package:feature_settings/feature_settings.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_connector_jellyfin/openfin_connector_jellyfin.dart';
import 'package:openfin_connector_seerr/openfin_connector_seerr.dart';
import 'package:openfin_core/openfin_core.dart';

import '../module/mobile_module_catalog.dart';
import '../module/mobile_module_registry_provider.dart';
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
    SeerrConnectionService? seerrConnectionService,
    SeerrCatalogueService? seerrCatalogueService,
    ModuleRegistry? moduleRegistry,
    ComponentRegistry? componentRegistry,
    Locale? simulatedOsLocale,
    Key? scopeKey,
  }) async {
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
    final SeerrConnectionService resolvedSeerrConnectionService =
        seerrConnectionService ?? DioSeerrConnectionService();
    final SeerrCatalogueService resolvedSeerrCatalogueService =
        seerrCatalogueService ?? DioSeerrCatalogueService();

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

    final LocalStartupPreferencesHydrationService hydrationService =
        LocalStartupPreferencesHydrationService(
          themePreferencesService: themePreferencesService,
          languagePreferenceService: languagePreferenceService,
          featureFlagService: featureFlagService,
          componentVariantPreferencesService:
              componentVariantPreferencesService,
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
        jellyfinMoviesServiceProvider.overrideWithValue(
          resolvedJellyfinMoviesService,
        ),
        moviesJellyfinSessionProvider.overrideWith((Ref ref) {
          final JellyfinConnectionViewState connectionState = ref.watch(
            jellyfinConnectionProvider,
          );
          final JellyfinSessionCredentials? credentials =
              connectionState.credentials;
          final bool isRestoring =
              connectionState.status == JellyfinConnectionStatus.connecting &&
              credentials == null;
          return MoviesJellyfinSessionState(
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
        moviesFeatureFlagsProvider.overrideWith((Ref ref) {
          final Map<String, bool> effectiveFlags = ref
              .watch(featureFlagsProvider)
              .effectiveFlagsMap;
          final bool isModuleEnabled =
              effectiveFlags[FeatureFlagIds.moduleMovies] ?? true;
          return (
            isModuleEnabled: isModuleEnabled,
            isFiltersEnabled:
                isModuleEnabled &&
                (effectiveFlags[FeatureFlagIds.sectionMoviesFilters] ?? true),
          );
        }),
        jellyfinSeriesServiceProvider.overrideWithValue(
          resolvedJellyfinSeriesService,
        ),
        seriesJellyfinSessionProvider.overrideWith((Ref ref) {
          final JellyfinConnectionViewState connectionState = ref.watch(
            jellyfinConnectionProvider,
          );
          final JellyfinSessionCredentials? credentials =
              connectionState.credentials;
          final bool isRestoring =
              connectionState.status == JellyfinConnectionStatus.connecting &&
              credentials == null;
          return SeriesJellyfinSessionState(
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
        seriesFeatureFlagsProvider.overrideWith((Ref ref) {
          final Map<String, bool> effectiveFlags = ref
              .watch(featureFlagsProvider)
              .effectiveFlagsMap;
          final bool isModuleEnabled =
              effectiveFlags[FeatureFlagIds.moduleSeries] ?? true;
          return (
            isModuleEnabled: isModuleEnabled,
            isFiltersEnabled:
                isModuleEnabled &&
                (effectiveFlags[FeatureFlagIds.sectionSeriesFilters] ?? true),
          );
        }),
        seerrConnectionServiceProvider.overrideWithValue(
          resolvedSeerrConnectionService,
        ),
        seerrCatalogueServiceProvider.overrideWithValue(
          resolvedSeerrCatalogueService,
        ),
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
          return CatalogueSeerrSessionState(
            isConfigured:
                credentials != null &&
                connectionState.status != SeerrConnectionStatus.unconfigured,
            languageCode: normalizedLanguageCode,
            serverUrl: credentials?.serverUrl,
            sessionCredential: credentials?.sessionCredential,
            isRestoring: isRestoring,
          );
        }),
        catalogueFeatureFlagsProvider.overrideWith((Ref ref) {
          final Map<String, bool> effectiveFlags = ref
              .watch(featureFlagsProvider)
              .effectiveFlagsMap;
          final bool isModuleEnabled =
              effectiveFlags[FeatureFlagIds.moduleCatalogue] ?? true;
          return (
            isModuleEnabled: isModuleEnabled,
            isFiltersEnabled:
                isModuleEnabled &&
                (effectiveFlags[FeatureFlagIds.sectionCatalogueFilters] ??
                    true),
            isTrendingEnabled:
                isModuleEnabled &&
                (effectiveFlags[FeatureFlagIds.sectionCatalogueTrending] ??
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
        componentRegistryProvider.overrideWithValue(resolvedComponentRegistry),
        startupPreferencesSnapshotProvider.overrideWithValue(resolvedSnapshot),
        mobileModuleRegistryProvider.overrideWithValue(resolvedRegistry),
        featureFlagDefinitionsProvider.overrideWithValue(flagDefinitions),
      ],
      child: OpenfinMobileApp(locale: simulatedOsLocale),
    );
  }
}
