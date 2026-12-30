import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

import '../../../support/throwing_key_value_store.dart';

void main() {
  group('PersistentFeatureFlagServiceTest', () {
    List<FeatureFlagDefinition> buildDefinitions() {
      return <FeatureFlagDefinition>[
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
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionLibraryFilters,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'filters',
          descriptionKey: 'filtersDesc',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleLibrary],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.sectionSettingsGlassGallery,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.experimental,
          defaultEnabled: false,
          titleKey: 'gallery',
          descriptionKey: 'galleryDesc',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleSettings],
        ),
      ];
    }

    FeatureFlagState findFlag(
      CollectionResult<FeatureFlagState> result,
      String flagId,
    ) {
      return result.items.firstWhere(
        (FeatureFlagState state) => state.definition.id == flagId,
      );
    }

    // Context: Service starts with empty storage and default definitions.
    // Expected result: getFeatureFlags returns success with each flag matching its defaultEnabled value.
    test('getFeatureFlags_emptyStorage_returnsDefaultStates', () async {
      final PersistentFeatureFlagService service = PersistentFeatureFlagService(
        definitions: buildDefinitions(),
        keyValueStore: InMemoryKeyValueStore(),
      );

      final CollectionResult<FeatureFlagState> result = await service
          .getFeatureFlags(const GetFeatureFlagsRequest());

      expect(result.isSuccess, isTrue);
      expect(result.status, ResultStatus.success);
      expect(
        findFlag(result, FeatureFlagIds.moduleLibrary).effectiveEnabled,
        isTrue,
      );
      expect(
        findFlag(
          result,
          FeatureFlagIds.sectionSettingsGlassGallery,
        ).effectiveEnabled,
        isFalse,
      );
    });

    // Context: Caller attempts to disable a core-required flag (module.settings).
    // Expected result: Returns validationError with coreModuleCannotBeDisabled and leaves Settings enabled.
    test('setFeatureFlag_coreRequiredDisable_returnsValidationError', () async {
      final PersistentFeatureFlagService service = PersistentFeatureFlagService(
        definitions: buildDefinitions(),
        keyValueStore: InMemoryKeyValueStore(),
      );

      final CollectionResult<FeatureFlagState> result = await service
          .setFeatureFlag(
            const SetFeatureFlagRequest(
              flagId: FeatureFlagIds.moduleSettings,
              isEnabled: false,
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.validationError);
      expect(result.error?.code, OpenfinErrorCodes.coreModuleCannotBeDisabled);
      expect(
        result.error?.localizationKey,
        OpenfinErrorLocalizationKeys.coreModuleCannotBeDisabled,
      );
    });

    // Context: Caller attempts to toggle an unregistered feature flag ID.
    // Expected result: Returns notFound with featureFlagNotFound error code.
    test('setFeatureFlag_unknownFlag_returnsNotFound', () async {
      final PersistentFeatureFlagService service = PersistentFeatureFlagService(
        definitions: buildDefinitions(),
        keyValueStore: InMemoryKeyValueStore(),
      );

      final CollectionResult<FeatureFlagState> result = await service
          .setFeatureFlag(
            const SetFeatureFlagRequest(
              flagId: 'module.nonexistent',
              isEnabled: false,
            ),
          );

      expect(result.isFailure, isTrue);
      expect(result.status, ResultStatus.notFound);
      expect(result.error?.code, OpenfinErrorCodes.featureFlagNotFound);
    });

    // Context: Parent module flag (module.library) is disabled while its child section is stored enabled, then re-enabled.
    // Expected result: Disabling parent cascades effectiveEnabled to false with disabledByParentFlagIds populated while preserving storedEnabled; re-enabling parent restores child effectiveEnabled to true.
    test(
      'setFeatureFlag_parentDisabledAndReEnabled_cascadesAndRestoresChild',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final PersistentFeatureFlagService service =
            PersistentFeatureFlagService(
              definitions: buildDefinitions(),
              keyValueStore: store,
            );

        final CollectionResult<FeatureFlagState> disabledResult = await service
            .setFeatureFlag(
              const SetFeatureFlagRequest(
                flagId: FeatureFlagIds.moduleLibrary,
                isEnabled: false,
              ),
            );

        expect(disabledResult.isSuccess, isTrue);
        final FeatureFlagState childWhileParentOff = findFlag(
          disabledResult,
          FeatureFlagIds.sectionLibraryFilters,
        );
        expect(childWhileParentOff.storedEnabled, isTrue);
        expect(childWhileParentOff.effectiveEnabled, isFalse);
        expect(childWhileParentOff.isLockedByParentDependency, isTrue);
        expect(childWhileParentOff.disabledByParentFlagIds, <String>[
          FeatureFlagIds.moduleLibrary,
        ]);

        // Re-create service on the same backing store to verify persistence across restarts.
        final PersistentFeatureFlagService restartedService =
            PersistentFeatureFlagService(
              definitions: buildDefinitions(),
              keyValueStore: store,
            );
        final CollectionResult<FeatureFlagState> reEnabledResult =
            await restartedService.setFeatureFlag(
              const SetFeatureFlagRequest(
                flagId: FeatureFlagIds.moduleLibrary,
                isEnabled: true,
              ),
            );

        final FeatureFlagState childAfterParentOn = findFlag(
          reEnabledResult,
          FeatureFlagIds.sectionLibraryFilters,
        );
        expect(childAfterParentOn.effectiveEnabled, isTrue);
        expect(childAfterParentOn.isLockedByParentDependency, isFalse);
      },
    );

    // Context: Non-core flags are customized and then resetFeatureFlags is invoked.
    // Expected result: All flags return to their defaultEnabled states and persisted overrides are cleared.
    test('resetFeatureFlags_afterCustomizations_restoresDefaults', () async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final PersistentFeatureFlagService service = PersistentFeatureFlagService(
        definitions: buildDefinitions(),
        keyValueStore: store,
      );

      await service.setFeatureFlag(
        const SetFeatureFlagRequest(
          flagId: FeatureFlagIds.moduleLibrary,
          isEnabled: false,
        ),
      );
      await service.setFeatureFlag(
        const SetFeatureFlagRequest(
          flagId: FeatureFlagIds.sectionSettingsGlassGallery,
          isEnabled: true,
        ),
      );

      final CollectionResult<FeatureFlagState> resetResult = await service
          .resetFeatureFlags(const ResetFeatureFlagsRequest());

      expect(resetResult.isSuccess, isTrue);
      expect(
        findFlag(resetResult, FeatureFlagIds.moduleLibrary).effectiveEnabled,
        isTrue,
      );
      expect(
        findFlag(
          resetResult,
          FeatureFlagIds.sectionSettingsGlassGallery,
        ).effectiveEnabled,
        isFalse,
      );
      expect(await store.readString(OpenfinStorageKeys.featureFlags), isNull);
    });

    // Context: Local storage contains malformed JSON payload for feature flags.
    // Expected result: getFeatureFlags recovers safely to default states with ResultStatus.partialSuccess and preferencesStorageCorrupted error.
    test('getFeatureFlags_corruptedJson_recoversWithPartialSuccess', () async {
      final PersistentFeatureFlagService service = PersistentFeatureFlagService(
        definitions: buildDefinitions(),
        keyValueStore: InMemoryKeyValueStore(
          initialEntries: const <String, String>{
            OpenfinStorageKeys.featureFlags: '{not valid json',
          },
        ),
      );

      final CollectionResult<FeatureFlagState> result = await service
          .getFeatureFlags(const GetFeatureFlagsRequest());

      expect(result.isSuccess, isTrue);
      expect(result.status, ResultStatus.partialSuccess);
      expect(result.error?.code, OpenfinErrorCodes.preferencesStorageCorrupted);
      expect(
        findFlag(result, FeatureFlagIds.moduleLibrary).effectiveEnabled,
        isTrue,
      );
    });

    // Context: Backing store throws on write when updating a feature flag.
    // Expected result: setFeatureFlag returns failure with preferencesStorageWriteFailed error code.
    test('setFeatureFlag_storageWriteThrows_returnsWriteFailedError', () async {
      final PersistentFeatureFlagService service = PersistentFeatureFlagService(
        definitions: buildDefinitions(),
        keyValueStore: ThrowingKeyValueStore(throwOnWrite: true),
      );

      final CollectionResult<FeatureFlagState> result = await service
          .setFeatureFlag(
            const SetFeatureFlagRequest(
              flagId: FeatureFlagIds.moduleLibrary,
              isEnabled: false,
            ),
          );

      expect(result.isFailure, isTrue);
      expect(
        result.error?.code,
        OpenfinErrorCodes.preferencesStorageWriteFailed,
      );
    });

    // Context: player.feature.cast_vpn_relay depends on both player.feature.cast (which depends on capability.player.enabled) and capability.vpn.wireguard.enabled.
    // Expected result: Disabling either player.feature.cast or capability.vpn.wireguard.enabled cascades player.feature.cast_vpn_relay effectiveEnabled to false while preserving storedEnabled, and re-enabling restores it.
    test(
      'setFeatureFlag_parentCastOrVpnDisabled_cascadesCastVpnRelayOff',
      () async {
        final List<FeatureFlagDefinition> castVpnDefinitions =
            <FeatureFlagDefinition>[
              FeatureFlagDefinition(
                id: FeatureFlagIds.capabilityPlayerEnabled,
                scope: FeatureFlagScope.capability,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: true,
                titleKey: 'player',
                descriptionKey: 'playerDesc',
              ),
              FeatureFlagDefinition(
                id: FeatureFlagIds.playerFeatureCast,
                scope: FeatureFlagScope.capability,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: true,
                titleKey: 'cast',
                descriptionKey: 'castDesc',
                dependsOnFlags: const <String>[
                  FeatureFlagIds.capabilityPlayerEnabled,
                ],
              ),
              FeatureFlagDefinition(
                id: FeatureFlagIds.capabilityVpnWireguardEnabled,
                scope: FeatureFlagScope.capability,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: true,
                titleKey: 'vpn',
                descriptionKey: 'vpnDesc',
              ),
              FeatureFlagDefinition(
                id: FeatureFlagIds.playerFeatureCastVpnRelay,
                scope: FeatureFlagScope.capability,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: true,
                titleKey: 'castVpnRelay',
                descriptionKey: 'castVpnRelayDesc',
                dependsOnFlags: const <String>[
                  FeatureFlagIds.playerFeatureCast,
                  FeatureFlagIds.capabilityVpnWireguardEnabled,
                ],
              ),
            ];

        final PersistentFeatureFlagService service =
            PersistentFeatureFlagService(
              definitions: castVpnDefinitions,
              keyValueStore: InMemoryKeyValueStore(),
            );

        // Disable parent `player.feature.cast`.
        final CollectionResult<FeatureFlagState> castOffResult = await service
            .setFeatureFlag(
              const SetFeatureFlagRequest(
                flagId: FeatureFlagIds.playerFeatureCast,
                isEnabled: false,
              ),
            );
        final FeatureFlagState relayWithCastOff = findFlag(
          castOffResult,
          FeatureFlagIds.playerFeatureCastVpnRelay,
        );
        expect(relayWithCastOff.storedEnabled, isTrue);
        expect(relayWithCastOff.effectiveEnabled, isFalse);
        expect(relayWithCastOff.isLockedByParentDependency, isTrue);
        expect(
          relayWithCastOff.disabledByParentFlagIds,
          contains(FeatureFlagIds.playerFeatureCast),
        );

        // Re-enable `player.feature.cast` and disable `capability.vpn.wireguard.enabled`.
        await service.setFeatureFlag(
          const SetFeatureFlagRequest(
            flagId: FeatureFlagIds.playerFeatureCast,
            isEnabled: true,
          ),
        );
        final CollectionResult<FeatureFlagState> vpnOffResult = await service
            .setFeatureFlag(
              const SetFeatureFlagRequest(
                flagId: FeatureFlagIds.capabilityVpnWireguardEnabled,
                isEnabled: false,
              ),
            );
        final FeatureFlagState relayWithVpnOff = findFlag(
          vpnOffResult,
          FeatureFlagIds.playerFeatureCastVpnRelay,
        );
        expect(relayWithVpnOff.storedEnabled, isTrue);
        expect(relayWithVpnOff.effectiveEnabled, isFalse);
        expect(relayWithVpnOff.isLockedByParentDependency, isTrue);
        expect(
          relayWithVpnOff.disabledByParentFlagIds,
          contains(FeatureFlagIds.capabilityVpnWireguardEnabled),
        );

        // Re-enable VPN parent and confirm relay flag becomes effectively enabled again.
        final CollectionResult<FeatureFlagState> vpnRestoredResult =
            await service.setFeatureFlag(
              const SetFeatureFlagRequest(
                flagId: FeatureFlagIds.capabilityVpnWireguardEnabled,
                isEnabled: true,
              ),
            );
        final FeatureFlagState relayRestored = findFlag(
          vpnRestoredResult,
          FeatureFlagIds.playerFeatureCastVpnRelay,
        );
        expect(relayRestored.effectiveEnabled, isTrue);
        expect(relayRestored.isLockedByParentDependency, isFalse);
      },
    );

    // Context: Service runs with activePlatform set to OpenfinAppPlatform.tv and definitions include mobileOnly Cast flags alongside tvOnly flags.
    // Expected result: Mobile-only Cast flags resolve storedEnabled=false, effectiveEnabled=false, isSupportedOnActivePlatform=false, canToggle=false while tvOnly flags stay supported and enabled.
    test(
      'getFeatureFlags_tvPlatform_forcesMobileOnlyFlagsDisabledAndUnsupported',
      () async {
        final List<FeatureFlagDefinition> platformDefinitions =
            <FeatureFlagDefinition>[
              FeatureFlagDefinition(
                id: FeatureFlagIds.capabilityPlayerEnabled,
                scope: FeatureFlagScope.capability,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: true,
                titleKey: 'player',
                descriptionKey: 'playerDesc',
              ),
              FeatureFlagDefinition(
                id: FeatureFlagIds.playerFeatureCast,
                scope: FeatureFlagScope.capability,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: true,
                titleKey: 'cast',
                descriptionKey: 'castDesc',
                dependsOnFlags: const <String>[
                  FeatureFlagIds.capabilityPlayerEnabled,
                ],
                supportedPlatforms: OpenfinAppPlatform.mobileOnly,
              ),
              FeatureFlagDefinition(
                id: FeatureFlagIds.tvFeatureOverscanSafeArea,
                scope: FeatureFlagScope.capability,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: true,
                titleKey: 'tvOverscan',
                descriptionKey: 'tvOverscanDesc',
                supportedPlatforms: OpenfinAppPlatform.tvOnly,
              ),
            ];

        final PersistentFeatureFlagService service =
            PersistentFeatureFlagService(
              definitions: platformDefinitions,
              keyValueStore: InMemoryKeyValueStore(),
              activePlatform: OpenfinAppPlatform.tv,
            );

        final CollectionResult<FeatureFlagState> result = await service
            .getFeatureFlags(const GetFeatureFlagsRequest());

        expect(result.isSuccess, isTrue);
        final FeatureFlagState castState = findFlag(
          result,
          FeatureFlagIds.playerFeatureCast,
        );
        expect(castState.isSupportedOnActivePlatform, isFalse);
        expect(castState.storedEnabled, isFalse);
        expect(castState.effectiveEnabled, isFalse);
        expect(castState.canToggle, isFalse);

        final FeatureFlagState overscanState = findFlag(
          result,
          FeatureFlagIds.tvFeatureOverscanSafeArea,
        );
        expect(overscanState.isSupportedOnActivePlatform, isTrue);
        expect(overscanState.storedEnabled, isTrue);
        expect(overscanState.effectiveEnabled, isTrue);
        expect(overscanState.canToggle, isTrue);
      },
    );

    // Context: Service runs with activePlatform set to OpenfinAppPlatform.mobile and definitions include tvOnly flags alongside mobileOnly Cast flags.
    // Expected result: TV-only flags resolve storedEnabled=false, effectiveEnabled=false, isSupportedOnActivePlatform=false, canToggle=false while mobileOnly flags remain enabled.
    test(
      'getFeatureFlags_mobilePlatform_forcesTvOnlyFlagsDisabledAndUnsupported',
      () async {
        final List<FeatureFlagDefinition> platformDefinitions =
            <FeatureFlagDefinition>[
              FeatureFlagDefinition(
                id: FeatureFlagIds.playerFeatureCast,
                scope: FeatureFlagScope.capability,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: true,
                titleKey: 'cast',
                descriptionKey: 'castDesc',
                supportedPlatforms: OpenfinAppPlatform.mobileOnly,
              ),
              FeatureFlagDefinition(
                id: FeatureFlagIds.tvFeatureOverscanSafeArea,
                scope: FeatureFlagScope.capability,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: true,
                titleKey: 'tvOverscan',
                descriptionKey: 'tvOverscanDesc',
                supportedPlatforms: OpenfinAppPlatform.tvOnly,
              ),
              FeatureFlagDefinition(
                id: FeatureFlagIds.tvFeatureCollapsibleNavigationRail,
                scope: FeatureFlagScope.capability,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: true,
                titleKey: 'tvRail',
                descriptionKey: 'tvRailDesc',
                supportedPlatforms: OpenfinAppPlatform.tvOnly,
              ),
            ];

        // Default activePlatform is OpenfinAppPlatform.mobile.
        final PersistentFeatureFlagService service =
            PersistentFeatureFlagService(
              definitions: platformDefinitions,
              keyValueStore: InMemoryKeyValueStore(),
            );

        final CollectionResult<FeatureFlagState> result = await service
            .getFeatureFlags(const GetFeatureFlagsRequest());

        expect(result.isSuccess, isTrue);
        final FeatureFlagState overscanState = findFlag(
          result,
          FeatureFlagIds.tvFeatureOverscanSafeArea,
        );
        expect(overscanState.isSupportedOnActivePlatform, isFalse);
        expect(overscanState.storedEnabled, isFalse);
        expect(overscanState.effectiveEnabled, isFalse);
        expect(overscanState.canToggle, isFalse);

        final FeatureFlagState railState = findFlag(
          result,
          FeatureFlagIds.tvFeatureCollapsibleNavigationRail,
        );
        expect(railState.isSupportedOnActivePlatform, isFalse);
        expect(railState.effectiveEnabled, isFalse);

        final FeatureFlagState castState = findFlag(
          result,
          FeatureFlagIds.playerFeatureCast,
        );
        expect(castState.isSupportedOnActivePlatform, isTrue);
        expect(castState.effectiveEnabled, isTrue);
        expect(castState.canToggle, isTrue);
      },
    );

    // Context: LocalKeyValueStore contains a stale persisted override enabling a mobileOnly flag while running on OpenfinAppPlatform.tv.
    // Expected result: getFeatureFlags returns clean ResultStatus.success with no storage corruption error and forces the out-of-platform flag disabled.
    test(
      'getFeatureFlags_staleOutOfPlatformOverrideInStorage_ignoresWithoutCorruptionError',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore(
          initialEntries: const <String, String>{
            OpenfinStorageKeys.featureFlags:
                '{"${FeatureFlagIds.playerFeatureCast}": true}',
          },
        );
        final PersistentFeatureFlagService service =
            PersistentFeatureFlagService(
              definitions: <FeatureFlagDefinition>[
                FeatureFlagDefinition(
                  id: FeatureFlagIds.playerFeatureCast,
                  scope: FeatureFlagScope.capability,
                  lifecycle: FeatureFlagLifecycle.permanent,
                  defaultEnabled: true,
                  titleKey: 'cast',
                  descriptionKey: 'castDesc',
                  supportedPlatforms: OpenfinAppPlatform.mobileOnly,
                ),
                FeatureFlagDefinition(
                  id: FeatureFlagIds.tvFeatureOverscanSafeArea,
                  scope: FeatureFlagScope.capability,
                  lifecycle: FeatureFlagLifecycle.permanent,
                  defaultEnabled: true,
                  titleKey: 'tvOverscan',
                  descriptionKey: 'tvOverscanDesc',
                  supportedPlatforms: OpenfinAppPlatform.tvOnly,
                ),
              ],
              keyValueStore: store,
              activePlatform: OpenfinAppPlatform.tv,
            );

        final CollectionResult<FeatureFlagState> result = await service
            .getFeatureFlags(const GetFeatureFlagsRequest());

        expect(result.isSuccess, isTrue);
        expect(result.status, ResultStatus.success);
        expect(result.error, isNull);
        final FeatureFlagState castState = findFlag(
          result,
          FeatureFlagIds.playerFeatureCast,
        );
        expect(castState.isSupportedOnActivePlatform, isFalse);
        expect(castState.storedEnabled, isFalse);
        expect(castState.effectiveEnabled, isFalse);
      },
    );

    // Context: Caller attempts to mutate a mobileOnly flag while activePlatform is OpenfinAppPlatform.tv.
    // Expected result: setFeatureFlag returns ResultStatus.validationError with featureFlagUnsupportedOnPlatform and does not modify LocalKeyValueStore.
    test(
      'setFeatureFlag_unsupportedOnActivePlatform_returnsValidationErrorWithoutMutatingStorage',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final PersistentFeatureFlagService service =
            PersistentFeatureFlagService(
              definitions: <FeatureFlagDefinition>[
                FeatureFlagDefinition(
                  id: FeatureFlagIds.playerFeatureCast,
                  scope: FeatureFlagScope.capability,
                  lifecycle: FeatureFlagLifecycle.permanent,
                  defaultEnabled: true,
                  titleKey: 'cast',
                  descriptionKey: 'castDesc',
                  supportedPlatforms: OpenfinAppPlatform.mobileOnly,
                ),
              ],
              keyValueStore: store,
              activePlatform: OpenfinAppPlatform.tv,
            );

        final CollectionResult<FeatureFlagState> result = await service
            .setFeatureFlag(
              const SetFeatureFlagRequest(
                flagId: FeatureFlagIds.playerFeatureCast,
                isEnabled: true,
              ),
            );

        expect(result.isFailure, isTrue);
        expect(result.status, ResultStatus.validationError);
        expect(
          result.error?.code,
          OpenfinErrorCodes.featureFlagUnsupportedOnPlatform,
        );
        expect(
          result.error?.localizationKey,
          OpenfinErrorLocalizationKeys.featureFlagUnsupportedOnPlatform,
        );
        expect(await store.readString(OpenfinStorageKeys.featureFlags), isNull);
      },
    );

    // Context: Service runs on OpenfinAppPlatform.tv with capability.onboarding.phone_companion configured with defaultEnabled=false and tv platform override=true.
    // Expected result: Resolves storedEnabled=true, effectiveEnabled=true, defaultEnabledOnActivePlatform=true, and clean default state without storage overrides.
    test(
      'getFeatureFlags_tvPlatformOverride_resolvesTrueByDefaultAndCleanDefaultState',
      () async {
        final List<FeatureFlagDefinition> companionDefinitions =
            <FeatureFlagDefinition>[
              FeatureFlagDefinition(
                id: FeatureFlagIds.moduleSettings,
                scope: FeatureFlagScope.module,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: true,
                titleKey: 'settings',
                descriptionKey: 'settingsDesc',
                isCoreRequired: true,
              ),
              FeatureFlagDefinition(
                id: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
                scope: FeatureFlagScope.capability,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: false,
                titleKey: 'companion',
                descriptionKey: 'companionDesc',
                dependsOnFlags: const <String>[FeatureFlagIds.moduleSettings],
                supportedPlatforms: OpenfinAppPlatform.nativeOnly,
                platformDefaultOverrides: const <OpenfinAppPlatform, bool>{
                  OpenfinAppPlatform.tv: true,
                },
              ),
            ];

        final PersistentFeatureFlagService service =
            PersistentFeatureFlagService(
              definitions: companionDefinitions,
              keyValueStore: InMemoryKeyValueStore(),
              activePlatform: OpenfinAppPlatform.tv,
            );

        final CollectionResult<FeatureFlagState> result = await service
            .getFeatureFlags(const GetFeatureFlagsRequest());

        expect(result.isSuccess, isTrue);
        final FeatureFlagState companionState = findFlag(
          result,
          FeatureFlagIds.capabilityOnboardingPhoneCompanion,
        );
        expect(companionState.isSupportedOnActivePlatform, isTrue);
        expect(companionState.defaultEnabledOnActivePlatform, isTrue);
        expect(companionState.storedEnabled, isTrue);
        expect(companionState.effectiveEnabled, isTrue);
        expect(
          companionState.storedEnabled,
          companionState.defaultEnabledOnActivePlatform,
        );
      },
    );

    // Context: Service runs on OpenfinAppPlatform.mobile with capability.onboarding.phone_companion configured with defaultEnabled=false and tv override=true.
    // Expected result: Resolves supported=true, defaultEnabledOnActivePlatform=false, storedEnabled=false, effectiveEnabled=false, and canToggle=true.
    test(
      'getFeatureFlags_mobilePlatform_resolvesFalseByDefaultForPhoneCompanion',
      () async {
        final List<FeatureFlagDefinition> companionDefinitions =
            <FeatureFlagDefinition>[
              FeatureFlagDefinition(
                id: FeatureFlagIds.moduleSettings,
                scope: FeatureFlagScope.module,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: true,
                titleKey: 'settings',
                descriptionKey: 'settingsDesc',
                isCoreRequired: true,
              ),
              FeatureFlagDefinition(
                id: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
                scope: FeatureFlagScope.capability,
                lifecycle: FeatureFlagLifecycle.permanent,
                defaultEnabled: false,
                titleKey: 'companion',
                descriptionKey: 'companionDesc',
                dependsOnFlags: const <String>[FeatureFlagIds.moduleSettings],
                supportedPlatforms: OpenfinAppPlatform.nativeOnly,
                platformDefaultOverrides: const <OpenfinAppPlatform, bool>{
                  OpenfinAppPlatform.tv: true,
                },
              ),
            ];

        final PersistentFeatureFlagService service =
            PersistentFeatureFlagService(
              definitions: companionDefinitions,
              keyValueStore: InMemoryKeyValueStore(),
            );

        final CollectionResult<FeatureFlagState> result = await service
            .getFeatureFlags(const GetFeatureFlagsRequest());

        expect(result.isSuccess, isTrue);
        final FeatureFlagState companionState = findFlag(
          result,
          FeatureFlagIds.capabilityOnboardingPhoneCompanion,
        );
        expect(companionState.isSupportedOnActivePlatform, isTrue);
        expect(companionState.defaultEnabledOnActivePlatform, isFalse);
        expect(companionState.storedEnabled, isFalse);
        expect(companionState.effectiveEnabled, isFalse);
        expect(companionState.canToggle, isTrue);
      },
    );

    // Context: Service runs on OpenfinAppPlatform.web with a nativeOnly flag (capability.onboarding.phone_companion).
    // Expected result: Hides and disables the nativeOnly flag with isSupportedOnActivePlatform=false, effectiveEnabled=false, and canToggle=false.
    test(
      'getFeatureFlags_webPlatform_hidesAndDisablesNativeOnlyFlag',
      () async {
        final PersistentFeatureFlagService service =
            PersistentFeatureFlagService(
              definitions: <FeatureFlagDefinition>[
                FeatureFlagDefinition(
                  id: FeatureFlagIds.moduleSettings,
                  scope: FeatureFlagScope.module,
                  lifecycle: FeatureFlagLifecycle.permanent,
                  defaultEnabled: true,
                  titleKey: 'settings',
                  descriptionKey: 'settingsDesc',
                  isCoreRequired: true,
                ),
                FeatureFlagDefinition(
                  id: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
                  scope: FeatureFlagScope.capability,
                  lifecycle: FeatureFlagLifecycle.permanent,
                  defaultEnabled: false,
                  titleKey: 'companion',
                  descriptionKey: 'companionDesc',
                  dependsOnFlags: const <String>[FeatureFlagIds.moduleSettings],
                  supportedPlatforms: OpenfinAppPlatform.nativeOnly,
                  platformDefaultOverrides: const <OpenfinAppPlatform, bool>{
                    OpenfinAppPlatform.tv: true,
                  },
                ),
              ],
              keyValueStore: InMemoryKeyValueStore(),
              activePlatform: OpenfinAppPlatform.web,
            );

        final CollectionResult<FeatureFlagState> result = await service
            .getFeatureFlags(const GetFeatureFlagsRequest());

        expect(result.isSuccess, isTrue);
        final FeatureFlagState companionState = findFlag(
          result,
          FeatureFlagIds.capabilityOnboardingPhoneCompanion,
        );
        expect(companionState.isSupportedOnActivePlatform, isFalse);
        expect(companionState.defaultEnabledOnActivePlatform, isFalse);
        expect(companionState.storedEnabled, isFalse);
        expect(companionState.effectiveEnabled, isFalse);
        expect(companionState.canToggle, isFalse);
      },
    );

    // Context: On TV, user disables capability.onboarding.phone_companion (persisting false) and then re-enables it to match the TV platform default (true).
    // Expected result: Persists the false override while customized, then prunes the redundant entry cleanly from storage when restored to the active platform default.
    test(
      'setFeatureFlag_matchingPlatformDefault_prunesRedundantStorageOverride',
      () async {
        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        final PersistentFeatureFlagService service =
            PersistentFeatureFlagService(
              definitions: <FeatureFlagDefinition>[
                FeatureFlagDefinition(
                  id: FeatureFlagIds.moduleSettings,
                  scope: FeatureFlagScope.module,
                  lifecycle: FeatureFlagLifecycle.permanent,
                  defaultEnabled: true,
                  titleKey: 'settings',
                  descriptionKey: 'settingsDesc',
                  isCoreRequired: true,
                ),
                FeatureFlagDefinition(
                  id: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
                  scope: FeatureFlagScope.capability,
                  lifecycle: FeatureFlagLifecycle.permanent,
                  defaultEnabled: false,
                  titleKey: 'companion',
                  descriptionKey: 'companionDesc',
                  dependsOnFlags: const <String>[FeatureFlagIds.moduleSettings],
                  supportedPlatforms: OpenfinAppPlatform.nativeOnly,
                  platformDefaultOverrides: const <OpenfinAppPlatform, bool>{
                    OpenfinAppPlatform.tv: true,
                  },
                ),
              ],
              keyValueStore: store,
              activePlatform: OpenfinAppPlatform.tv,
            );

        final CollectionResult<FeatureFlagState> disabledResult = await service
            .setFeatureFlag(
              const SetFeatureFlagRequest(
                flagId: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
                isEnabled: false,
              ),
            );
        expect(disabledResult.isSuccess, isTrue);
        expect(
          findFlag(
            disabledResult,
            FeatureFlagIds.capabilityOnboardingPhoneCompanion,
          ).effectiveEnabled,
          isFalse,
        );
        expect(
          await store.readString(OpenfinStorageKeys.featureFlags),
          '{"${FeatureFlagIds.capabilityOnboardingPhoneCompanion}":false}',
        );

        final CollectionResult<FeatureFlagState> restoredResult = await service
            .setFeatureFlag(
              const SetFeatureFlagRequest(
                flagId: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
                isEnabled: true,
              ),
            );
        expect(restoredResult.isSuccess, isTrue);
        expect(
          findFlag(
            restoredResult,
            FeatureFlagIds.capabilityOnboardingPhoneCompanion,
          ).effectiveEnabled,
          isTrue,
        );
        expect(await store.readString(OpenfinStorageKeys.featureFlags), '{}');
      },
    );
  });
}
