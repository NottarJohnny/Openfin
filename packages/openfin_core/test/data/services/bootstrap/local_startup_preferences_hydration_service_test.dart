import 'dart:convert';

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../../support/throwing_feature_flag_service.dart';
import '../../../support/throwing_key_value_store.dart';

void main() {
  group('LocalStartupPreferencesHydrationServiceTest', () {
    List<FeatureFlagDefinition> buildDefinitions() {
      return <FeatureFlagDefinition>[
        FeatureFlagDefinition(
          id: FeatureFlagIds.moduleCatalogue,
          scope: FeatureFlagScope.module,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'catalogue',
          descriptionKey: 'catalogueDesc',
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.moduleLibrary,
          scope: FeatureFlagScope.module,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'library',
          descriptionKey: 'libraryDesc',
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.moduleSettings,
          scope: FeatureFlagScope.module,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'settings',
          descriptionKey: 'settingsDesc',
          isCoreRequired: true,
        ),
      ];
    }

    LocalStartupPreferencesHydrationService buildService(
      LocalKeyValueStore store, {
      FeatureFlagService? featureFlagService,
      ComponentVariantPreferencesService? componentVariantPreferencesService,
      SubtitlePreferencesService? subtitlePreferencesService,
      NetworkTransportPreferencesService? networkTransportPreferencesService,
    }) {
      return LocalStartupPreferencesHydrationService(
        themePreferencesService: PersistentThemePreferencesService(
          keyValueStore: store,
        ),
        languagePreferenceService: PersistentLanguagePreferenceService(
          keyValueStore: store,
        ),
        featureFlagService:
            featureFlagService ??
            PersistentFeatureFlagService(
              definitions: buildDefinitions(),
              keyValueStore: store,
            ),
        componentVariantPreferencesService:
            componentVariantPreferencesService ??
            PersistentComponentVariantPreferencesService(keyValueStore: store),
        subtitlePreferencesService:
            subtitlePreferencesService ??
            PersistentSubtitlePreferencesService(keyValueStore: store),
        networkTransportPreferencesService: networkTransportPreferencesService,
      );
    }

    Future<ObjectResult<StartupPreferencesSnapshot>> hydrate(
      LocalStartupPreferencesHydrationService service,
    ) {
      return service.hydrateStartupPreferences(
        const HydrateStartupPreferencesRequest(),
      );
    }

    bool isFlagEffective(StartupPreferencesSnapshot snapshot, String flagId) {
      return snapshot.featureFlags
          .firstWhere((FeatureFlagState state) => state.definition.id == flagId)
          .effectiveEnabled;
    }

    // Context: Local storage is empty on first launch.
    // Expected result: Hydration succeeds with default theme, system language, default flags, and zero recovery errors.
    test(
      'hydrateStartupPreferences_emptyStore_returnsSuccessWithDefaults',
      () async {
        final ObjectResult<StartupPreferencesSnapshot> result = await hydrate(
          buildService(InMemoryKeyValueStore()),
        );

        expect(result.isSuccess, isTrue);
        expect(result.status, ResultStatus.success);
        expect(result.error, isNull);
        expect(result.actionType, ResultActionType.fetch);
        final StartupPreferencesSnapshot snapshot = result.data!;
        expect(snapshot.hasRecoveryErrors, isFalse);
        expect(snapshot.primaryRecoveryError, isNull);
        expect(
          snapshot.themePreferences,
          OpenfinThemePreferences.defaultPreferences,
        );
        expect(snapshot.languagePreference, OpenfinLanguagePreference.system);
        expect(snapshot.featureFlags, hasLength(3));
        expect(
          isFlagEffective(snapshot, FeatureFlagIds.moduleCatalogue),
          isTrue,
        );
      },
    );

    // Context: Valid theme, language, and feature-flag overrides were persisted by a previous session.
    // Expected result: Hydration returns plain success with every persisted value restored verbatim.
    test(
      'hydrateStartupPreferences_validPersistedGroups_returnsSuccessWithPersistedValues',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        await PersistentThemePreferencesService(
          keyValueStore: store,
        ).updateThemePreferences(
          const UpdateThemePreferencesRequest(
            themeMode: OpenfinThemeMode.light,
            primaryColorValue: 0xFF1D4ED8,
            reducedTransparency: true,
          ),
        );
        await PersistentLanguagePreferenceService(
          keyValueStore: store,
        ).updateLanguagePreference(
          const UpdateLanguagePreferenceRequest(
            languagePreference: OpenfinLanguagePreference.french,
          ),
        );
        await PersistentFeatureFlagService(
          definitions: buildDefinitions(),
          keyValueStore: store,
        ).setFeatureFlag(
          const SetFeatureFlagRequest(
            flagId: FeatureFlagIds.moduleCatalogue,
            isEnabled: false,
          ),
        );

        final ObjectResult<StartupPreferencesSnapshot> result = await hydrate(
          buildService(store),
        );

        expect(result.status, ResultStatus.success);
        final StartupPreferencesSnapshot snapshot = result.data!;
        expect(snapshot.themePreferences.themeMode, OpenfinThemeMode.light);
        expect(
          snapshot.themePreferences.accentPalette.primaryColorValue,
          0xFF1D4ED8,
        );
        expect(snapshot.themePreferences.reducedTransparency, isTrue);
        expect(snapshot.languagePreference, OpenfinLanguagePreference.french);
        expect(
          isFlagEffective(snapshot, FeatureFlagIds.moduleCatalogue),
          isFalse,
        );
        expect(isFlagEffective(snapshot, FeatureFlagIds.moduleLibrary), isTrue);
        expect(snapshot.hasRecoveryErrors, isFalse);
      },
    );

    // Context: Only the persisted theme payload is corrupted; language and flags are valid.
    // Expected result: partialSuccess; theme falls back to defaults with a recovery error while language and flags are preserved.
    test(
      'hydrateStartupPreferences_corruptedThemeOnly_recoversThemeAndKeepsSiblings',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore(
          initialEntries: <String, String>{
            OpenfinStorageKeys.themePreferences: '{not-json',
            OpenfinStorageKeys.languagePreference: 'fr',
            OpenfinStorageKeys.featureFlags: jsonEncode(<String, bool>{
              FeatureFlagIds.moduleLibrary: false,
            }),
          },
        );

        final ObjectResult<StartupPreferencesSnapshot> result = await hydrate(
          buildService(store),
        );

        expect(result.isSuccess, isTrue);
        expect(result.status, ResultStatus.partialSuccess);
        final StartupPreferencesSnapshot snapshot = result.data!;
        expect(
          snapshot.themePreferences,
          OpenfinThemePreferences.defaultPreferences,
        );
        expect(
          snapshot.themeRecoveryError?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );
        expect(snapshot.languageRecoveryError, isNull);
        expect(snapshot.featureFlagsRecoveryError, isNull);
        expect(snapshot.languagePreference, OpenfinLanguagePreference.french);
        expect(
          isFlagEffective(snapshot, FeatureFlagIds.moduleLibrary),
          isFalse,
        );
        expect(result.error, snapshot.themeRecoveryError);
      },
    );

    // Context: Only the persisted language value is unrecognized; theme and flags are valid.
    // Expected result: partialSuccess; language falls back to system with a recovery error while theme and flags are preserved.
    test(
      'hydrateStartupPreferences_corruptedLanguageOnly_recoversLanguageAndKeepsSiblings',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        await PersistentThemePreferencesService(
          keyValueStore: store,
        ).updateThemePreferences(
          const UpdateThemePreferencesRequest(themeMode: OpenfinThemeMode.dark),
        );
        await store.writeString(
          OpenfinStorageKeys.languagePreference,
          'klingon',
        );

        final ObjectResult<StartupPreferencesSnapshot> result = await hydrate(
          buildService(store),
        );

        expect(result.status, ResultStatus.partialSuccess);
        final StartupPreferencesSnapshot snapshot = result.data!;
        expect(snapshot.languagePreference, OpenfinLanguagePreference.system);
        expect(snapshot.languageRecoveryError, isNotNull);
        expect(snapshot.themeRecoveryError, isNull);
        expect(snapshot.featureFlagsRecoveryError, isNull);
        expect(snapshot.themePreferences.themeMode, OpenfinThemeMode.dark);
      },
    );

    // Context: A tampered payload disables core-required `module.settings` while also disabling Library.
    // Expected result: partialSuccess; Settings stays enabled, the valid Library override is preserved, and a flags recovery error is recorded.
    test(
      'hydrateStartupPreferences_tamperedCoreFlag_keepsSettingsEnabledAndSiblingOverrides',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore(
          initialEntries: <String, String>{
            OpenfinStorageKeys.languagePreference: 'en',
            OpenfinStorageKeys.featureFlags: jsonEncode(<String, bool>{
              FeatureFlagIds.moduleSettings: false,
              FeatureFlagIds.moduleLibrary: false,
            }),
          },
        );

        final ObjectResult<StartupPreferencesSnapshot> result = await hydrate(
          buildService(store),
        );

        expect(result.status, ResultStatus.partialSuccess);
        final StartupPreferencesSnapshot snapshot = result.data!;
        expect(
          isFlagEffective(snapshot, FeatureFlagIds.moduleSettings),
          isTrue,
        );
        expect(
          isFlagEffective(snapshot, FeatureFlagIds.moduleLibrary),
          isFalse,
        );
        expect(
          snapshot.featureFlagsRecoveryError?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );
        expect(snapshot.themeRecoveryError, isNull);
        expect(snapshot.languageRecoveryError, isNull);
        expect(snapshot.languagePreference, OpenfinLanguagePreference.english);
      },
    );

    // Context: Theme, language, and flag payloads are all corrupted at once.
    // Expected result: partialSuccess with three recovery errors; primaryRecoveryError prefers the flags error and defaults are restored.
    test(
      'hydrateStartupPreferences_allGroupsCorrupted_restoresDefaultsWithThreeErrors',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore(
          initialEntries: <String, String>{
            OpenfinStorageKeys.themePreferences: 'garbage',
            OpenfinStorageKeys.languagePreference: 'garbage',
            OpenfinStorageKeys.featureFlags: '[1,2,3]',
          },
        );

        final ObjectResult<StartupPreferencesSnapshot> result = await hydrate(
          buildService(store),
        );

        expect(result.status, ResultStatus.partialSuccess);
        final StartupPreferencesSnapshot snapshot = result.data!;
        expect(snapshot.themeRecoveryError, isNotNull);
        expect(snapshot.languageRecoveryError, isNotNull);
        expect(snapshot.featureFlagsRecoveryError, isNotNull);
        expect(
          snapshot.primaryRecoveryError,
          snapshot.featureFlagsRecoveryError,
        );
        expect(
          snapshot.themePreferences,
          OpenfinThemePreferences.defaultPreferences,
        );
        expect(snapshot.languagePreference, OpenfinLanguagePreference.system);
        expect(isFlagEffective(snapshot, FeatureFlagIds.moduleLibrary), isTrue);
      },
    );

    // Context: The underlying local store throws on every read.
    // Expected result: Hydration never throws; every group recovers to defaults with a recovery error.
    test(
      'hydrateStartupPreferences_unreadableStore_recoversEveryGroup',
      () async {
        final ObjectResult<StartupPreferencesSnapshot> result = await hydrate(
          buildService(ThrowingKeyValueStore(throwOnRead: true)),
        );

        expect(result.isSuccess, isTrue);
        expect(result.status, ResultStatus.partialSuccess);
        final StartupPreferencesSnapshot snapshot = result.data!;
        expect(snapshot.themeRecoveryError, isNotNull);
        expect(snapshot.languageRecoveryError, isNotNull);
        expect(snapshot.featureFlagsRecoveryError, isNotNull);
        expect(
          snapshot.themePreferences,
          OpenfinThemePreferences.defaultPreferences,
        );
        expect(snapshot.languagePreference, OpenfinLanguagePreference.system);
      },
    );

    // Context: A collaborating service throws an unexpected exception instead of returning a result.
    // Expected result: Hydration still returns partialSuccess with a safe fallback snapshot and a preferencesStorageCorrupted error carrying the cause.
    test(
      'hydrateStartupPreferences_unexpectedServiceCrash_returnsSafeFallbackSnapshot',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();

        final ObjectResult<StartupPreferencesSnapshot> result = await hydrate(
          buildService(
            store,
            featureFlagService: const ThrowingFeatureFlagService(),
          ),
        );

        expect(result.isSuccess, isTrue);
        expect(result.status, ResultStatus.partialSuccess);
        expect(
          result.error?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );
        expect(result.error?.cause, isA<StateError>());
        final StartupPreferencesSnapshot snapshot = result.data!;
        expect(
          snapshot.themePreferences,
          OpenfinThemePreferences.defaultPreferences,
        );
        expect(snapshot.languagePreference, OpenfinLanguagePreference.system);
        expect(snapshot.featureFlags, isEmpty);
        expect(snapshot.themeRecoveryError, result.error);
      },
    );

    // Context: The snapshot exposes its feature flag list to callers.
    // Expected result: The list is unmodifiable so Frame 1 state cannot be mutated after hydration.
    test('hydrateStartupPreferences_featureFlags_isUnmodifiable', () async {
      final ObjectResult<StartupPreferencesSnapshot> result = await hydrate(
        buildService(InMemoryKeyValueStore()),
      );

      expect(
        () => result.data!.featureFlags.removeLast(),
        throwsUnsupportedError,
      );
    });

    // Context: A valid component variant override is persisted alongside other preference groups.
    // Expected result: Hydration returns plain success with the persisted component variant restored verbatim.
    test(
      'hydrateStartupPreferences_validComponentVariants_restoresComponentSelections',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        await PersistentComponentVariantPreferencesService(
          keyValueStore: store,
        ).selectComponentVariant(
          const SelectComponentVariantRequest(
            slotId: ComponentSlotIds.mediaCarousel,
            variantId: ComponentVariantIds.carouselSpotlightBackdrop,
          ),
        );

        final ObjectResult<StartupPreferencesSnapshot> result = await hydrate(
          buildService(store),
        );

        expect(result.isSuccess, isTrue);
        expect(result.status, ResultStatus.success);
        expect(result.data!.hasRecoveryErrors, isFalse);
        expect(result.data!.componentVariantRecoveryError, isNull);
        expect(
          result.data!.componentVariantPreferences.selectedVariantIdForSlot(
            ComponentSlotIds.mediaCarousel,
          ),
          ComponentVariantIds.carouselSpotlightBackdrop,
        );
      },
    );

    // Context: Only the component variants payload is corrupted while theme, language, and flags are valid.
    // Expected result: partialSuccess; component variants fall back to empty defaults with a recovery error while sibling groups stay intact.
    test(
      'hydrateStartupPreferences_corruptedComponentVariantsOnly_recoversVariantsAndKeepsSiblings',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore(
          initialEntries: <String, String>{
            OpenfinStorageKeys.languagePreference: 'fr',
            OpenfinStorageKeys.featureFlags: jsonEncode(<String, bool>{
              FeatureFlagIds.moduleLibrary: false,
            }),
            OpenfinStorageKeys.componentVariants: '["not-a-map"]',
          },
        );

        final ObjectResult<StartupPreferencesSnapshot> result = await hydrate(
          buildService(store),
        );

        expect(result.isSuccess, isTrue);
        expect(result.status, ResultStatus.partialSuccess);
        final StartupPreferencesSnapshot snapshot = result.data!;
        expect(
          snapshot.componentVariantPreferences,
          ComponentVariantPreferences.empty,
        );
        expect(
          snapshot.componentVariantRecoveryError?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );
        expect(snapshot.themeRecoveryError, isNull);
        expect(snapshot.languageRecoveryError, isNull);
        expect(snapshot.featureFlagsRecoveryError, isNull);
        expect(snapshot.languagePreference, OpenfinLanguagePreference.french);
        expect(
          isFlagEffective(snapshot, FeatureFlagIds.moduleLibrary),
          isFalse,
        );
        expect(result.error, snapshot.componentVariantRecoveryError);
      },
    );

    // Context: Valid subtitle appearance preferences are persisted alongside other preference groups.
    // Expected result: Hydration restores subtitlePreferences verbatim in parallel with zero recovery errors.
    test(
      'hydrateStartupPreferences_validSubtitlePreferences_restoresSubtitlePreferences',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        await PersistentSubtitlePreferencesService(
          keyValueStore: store,
        ).updateSubtitlePreferences(
          const UpdateSubtitlePreferencesRequest(
            showBackground: false,
            backgroundOpacity: 0.35,
            fontSize: 32.0,
          ),
        );

        final ObjectResult<StartupPreferencesSnapshot> result = await hydrate(
          buildService(store),
        );

        expect(result.isSuccess, isTrue);
        expect(result.status, ResultStatus.success);
        expect(result.data!.hasRecoveryErrors, isFalse);
        expect(result.data!.subtitlePreferencesRecoveryError, isNull);
        expect(
          result.data!.subtitlePreferences,
          const SubtitleAppearancePreferences(
            showBackground: false,
            backgroundOpacity: 0.35,
            fontSize: 32.0,
          ),
        );
      },
    );

    // Context: Only the subtitle preferences payload is corrupted while sibling preference groups are valid.
    // Expected result: partialSuccess; subtitlePreferences falls back to defaults with a recovery error while sibling groups remain intact.
    test(
      'hydrateStartupPreferences_corruptedSubtitlePreferencesOnly_recoversSubtitlesAndKeepsSiblings',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore(
          initialEntries: <String, String>{
            OpenfinStorageKeys.languagePreference: 'fr',
            OpenfinStorageKeys.subtitlePreferences: '{broken-json',
          },
        );

        final ObjectResult<StartupPreferencesSnapshot> result = await hydrate(
          buildService(store),
        );

        expect(result.isSuccess, isTrue);
        expect(result.status, ResultStatus.partialSuccess);
        final StartupPreferencesSnapshot snapshot = result.data!;
        expect(
          snapshot.subtitlePreferences,
          SubtitleAppearancePreferences.defaults,
        );
        expect(
          snapshot.subtitlePreferencesRecoveryError?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );
        expect(snapshot.themeRecoveryError, isNull);
        expect(snapshot.languageRecoveryError, isNull);
        expect(snapshot.featureFlagsRecoveryError, isNull);
        expect(snapshot.languagePreference, OpenfinLanguagePreference.french);
        expect(result.error, snapshot.subtitlePreferencesRecoveryError);
      },
    );

    // Context: Persisted network transport mode is VPN (or corrupted while a WireGuard profile exists in SecureKeyValueStore).
    // Expected result: Pre-Frame-1 hydration populates StartupPreferencesSnapshot.networkTransportMode as NetworkTransportMode.vpn synchronously.
    test(
      'hydrateStartupPreferences_persistedVpnMode_armsSnapshotBeforeFrame1',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore(
              initialEntries: <String, String>{
                OpenfinSecureStorageKeys.wireguardTunnelProfile:
                    '{"profileName":"Home"}',
              },
            );
        final PersistentNetworkTransportPreferencesService transportService =
            PersistentNetworkTransportPreferencesService(
              keyValueStore: store,
              secureKeyValueStore: secureStore,
            );
        await transportService.setTransportMode(
          const SetNetworkTransportModeRequest(mode: NetworkTransportMode.vpn),
        );

        final ObjectResult<StartupPreferencesSnapshot> cleanVpnResult =
            await hydrate(
              buildService(
                store,
                networkTransportPreferencesService: transportService,
              ),
            );
        expect(cleanVpnResult.status, ResultStatus.success);
        expect(
          cleanVpnResult.data!.networkTransportMode,
          NetworkTransportMode.vpn,
        );
        expect(cleanVpnResult.data!.networkTransportRecoveryError, isNull);

        await store.writeString(
          OpenfinStorageKeys.networkTransportMode,
          'corrupted-transport',
        );
        final ObjectResult<StartupPreferencesSnapshot> corruptedVpnResult =
            await hydrate(
              buildService(
                store,
                networkTransportPreferencesService: transportService,
              ),
            );
        expect(corruptedVpnResult.status, ResultStatus.partialSuccess);
        expect(
          corruptedVpnResult.data!.networkTransportMode,
          NetworkTransportMode.vpn,
        );
        expect(
          corruptedVpnResult.data!.networkTransportRecoveryError?.code,
          OpenfinErrorCodes.preferencesStorageCorrupted,
        );
      },
    );
  });
}
