import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('FeatureFlagsNotifierTest', () {
    List<FeatureFlagDefinition> buildTestDefinitions() {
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
          id: FeatureFlagIds.sectionSettingsGlassGallery,
          scope: FeatureFlagScope.section,
          lifecycle: FeatureFlagLifecycle.experimental,
          defaultEnabled: false,
          titleKey: 'gallery',
          descriptionKey: 'galleryDesc',
          dependsOnFlags: const <String>[FeatureFlagIds.moduleSettings],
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
      ];
    }

    ProviderContainer createContainer({InMemoryKeyValueStore? store}) {
      return ProviderContainer(
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(
            store ?? InMemoryKeyValueStore(),
          ),
          featureFlagDefinitionsProvider.overrideWithValue(
            buildTestDefinitions(),
          ),
        ],
      );
    }

    // Context: FeatureFlagsNotifier initializes against an empty InMemoryKeyValueStore.
    // Expected result: Synchronously exposes default flag states and hydrates cleanly without errors.
    test('build_emptyStore_exposesDefaultFlagStates', () async {
      final ProviderContainer container = createContainer();
      addTearDown(container.dispose);

      final FeatureFlagsViewState initialState = container.read(
        featureFlagsProvider,
      );
      expect(
        initialState.isEffectiveEnabled(FeatureFlagIds.moduleLibrary),
        isTrue,
      );
      expect(
        initialState.isEffectiveEnabled(
          FeatureFlagIds.sectionSettingsGlassGallery,
        ),
        isFalse,
      );

      await container.read(featureFlagsProvider.notifier).loadFlags();
      final FeatureFlagsViewState hydratedState = container.read(
        featureFlagsProvider,
      );
      expect(hydratedState.lastError, isNull);
      expect(hydratedState.areAllDefaults, isTrue);
    });

    // Context: User toggles module.library OFF and then back ON via FeatureFlagsNotifier.
    // Expected result: Parent toggle cascades to dependent child section and restores it when re-enabled.
    test(
      'setFlag_toggleParentOffAndOn_updatesEffectiveStateAndCascades',
      () async {
        final ProviderContainer container = createContainer();
        addTearDown(container.dispose);
        final FeatureFlagsNotifier notifier = container.read(
          featureFlagsProvider.notifier,
        );

        await notifier.setFlag(
          flagId: FeatureFlagIds.moduleLibrary,
          isEnabled: false,
        );
        FeatureFlagsViewState state = container.read(featureFlagsProvider);
        expect(state.isEffectiveEnabled(FeatureFlagIds.moduleLibrary), isFalse);
        expect(
          state.isEffectiveEnabled(FeatureFlagIds.sectionLibraryFilters),
          isFalse,
        );
        expect(state.areAllDefaults, isFalse);

        await notifier.setFlag(
          flagId: FeatureFlagIds.moduleLibrary,
          isEnabled: true,
        );
        state = container.read(featureFlagsProvider);
        expect(state.isEffectiveEnabled(FeatureFlagIds.moduleLibrary), isTrue);
        expect(
          state.isEffectiveEnabled(FeatureFlagIds.sectionLibraryFilters),
          isTrue,
        );
        expect(state.lastError, isNull);
      },
    );

    // Context: Caller attempts to disable core-required module.settings via FeatureFlagsNotifier.
    // Expected result: Settings remains enabled, lastError exposes coreModuleCannotBeDisabled, and dismissError clears it.
    test('setFlag_coreRequiredDisable_setsErrorAndKeepsEnabled', () async {
      final ProviderContainer container = createContainer();
      addTearDown(container.dispose);
      final FeatureFlagsNotifier notifier = container.read(
        featureFlagsProvider.notifier,
      );

      await notifier.setFlag(
        flagId: FeatureFlagIds.moduleSettings,
        isEnabled: false,
      );

      final FeatureFlagsViewState errorState = container.read(
        featureFlagsProvider,
      );
      expect(
        errorState.isEffectiveEnabled(FeatureFlagIds.moduleSettings),
        isTrue,
      );
      expect(
        errorState.lastError?.code,
        OpenfinErrorCodes.coreModuleCannotBeDisabled,
      );

      notifier.dismissError();
      expect(container.read(featureFlagsProvider).lastError, isNull);
    });

    // Context: Flags are customized and resetToDefaults is invoked.
    // Expected result: All flags return to their defaultEnabled values and areAllDefaults becomes true.
    test('resetToDefaults_afterChanges_restoresDefaultFlags', () async {
      final ProviderContainer container = createContainer();
      addTearDown(container.dispose);
      final FeatureFlagsNotifier notifier = container.read(
        featureFlagsProvider.notifier,
      );

      await notifier.setFlag(
        flagId: FeatureFlagIds.sectionSettingsGlassGallery,
        isEnabled: true,
      );
      expect(
        container
            .read(featureFlagsProvider)
            .isEffectiveEnabled(FeatureFlagIds.sectionSettingsGlassGallery),
        isTrue,
      );

      await notifier.resetToDefaults();
      final FeatureFlagsViewState resetState = container.read(
        featureFlagsProvider,
      );
      expect(
        resetState.isEffectiveEnabled(
          FeatureFlagIds.sectionSettingsGlassGallery,
        ),
        isFalse,
      );
      expect(resetState.areAllDefaults, isTrue);
    });
  });
}
