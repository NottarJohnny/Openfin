import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('InMemoryThemePreferencesServiceTest', () {
    // Context: A freshly created InMemoryThemePreferencesService is queried via getThemePreferences.
    // Expected result: Returns success with OpenfinThemePreferences.defaultPreferences.
    test(
      'getThemePreferences_initialState_returnsDefaultPreferences',
      () async {
        final InMemoryThemePreferencesService preferencesService =
            InMemoryThemePreferencesService();

        final ObjectResult<OpenfinThemePreferences> initialResult =
            await preferencesService.getThemePreferences(
              const GetThemePreferencesRequest(),
            );

        expect(initialResult.isSuccess, isTrue);
        expect(initialResult.status, ResultStatus.success);
        expect(initialResult.actionType, ResultActionType.fetch);
        expect(initialResult.data, OpenfinThemePreferences.defaultPreferences);
        expect(initialResult.data?.isDefault, isTrue);
      },
    );

    // Context: updateThemePreferences is called with a valid dark mode and 3 opaque ARGB colors.
    // Expected result: Persists and returns the updated OpenfinThemePreferences.
    test(
      'updateThemePreferences_validModeAndPalette_returnsUpdatedPreferences',
      () async {
        final InMemoryThemePreferencesService preferencesService =
            InMemoryThemePreferencesService();

        final ObjectResult<OpenfinThemePreferences>
        updateResult = await preferencesService.updateThemePreferences(
          const UpdateThemePreferencesRequest(
            themeMode: OpenfinThemeMode.dark,
            primaryColorValue: OpenfinAccentPalettePresets.emeraldSwatch,
            secondaryColorValue: OpenfinAccentPalettePresets.oceanCyanSwatch,
            tertiaryColorValue: OpenfinAccentPalettePresets.sunsetAmberSwatch,
          ),
        );

        expect(updateResult.isSuccess, isTrue);
        expect(updateResult.actionType, ResultActionType.update);
        expect(updateResult.data?.themeMode, OpenfinThemeMode.dark);
        expect(
          updateResult.data?.accentPalette,
          const OpenfinAccentPalette(
            primaryColorValue: OpenfinAccentPalettePresets.emeraldSwatch,
            secondaryColorValue: OpenfinAccentPalettePresets.oceanCyanSwatch,
            tertiaryColorValue: OpenfinAccentPalettePresets.sunsetAmberSwatch,
          ),
        );
        expect(updateResult.data?.isDefault, isFalse);

        final ObjectResult<OpenfinThemePreferences> persistedResult =
            await preferencesService.getThemePreferences(
              const GetThemePreferencesRequest(),
            );
        expect(persistedResult.data, updateResult.data);
      },
    );

    // Context: updateThemePreferences receives a valid theme mode alongside an invalid non-opaque color.
    // Expected result: Fails atomically with validationError and preserves the previous valid state.
    test(
      'updateThemePreferences_invalidColor_returnsValidationErrorAndPreservesState',
      () async {
        final InMemoryThemePreferencesService preferencesService =
            InMemoryThemePreferencesService();

        await preferencesService.updateThemePreferences(
          const UpdateThemePreferencesRequest(
            themeMode: OpenfinThemeMode.light,
            primaryColorValue: OpenfinAccentPalettePresets.royalVioletSwatch,
          ),
        );

        final ObjectResult<OpenfinThemePreferences> failedResult =
            await preferencesService.updateThemePreferences(
              const UpdateThemePreferencesRequest(
                themeMode: OpenfinThemeMode.dark,
                secondaryColorValue: 0x80FFFFFF,
              ),
            );

        expect(failedResult.isFailure, isTrue);
        expect(failedResult.status, ResultStatus.validationError);
        expect(failedResult.data, isNull);
        expect(failedResult.error?.code, OpenfinErrorCodes.invalidAccentColor);
        expect(
          failedResult.error?.localizationKey,
          OpenfinErrorLocalizationKeys.invalidAccentColor,
        );

        final ObjectResult<OpenfinThemePreferences> preservedResult =
            await preferencesService.getThemePreferences(
              const GetThemePreferencesRequest(),
            );
        expect(preservedResult.data?.themeMode, OpenfinThemeMode.light);
        expect(
          preservedResult.data?.accentPalette.primaryColorValue,
          OpenfinAccentPalettePresets.royalVioletSwatch,
        );
        expect(
          preservedResult.data?.accentPalette.secondaryColorValue,
          OpenfinAccentPalette.defaultSecondaryColorValue,
        );
      },
    );

    // Context: updateThemePreferences is called with an empty request containing no changes.
    // Expected result: Returns validationError with emptyThemePreferencesUpdate error code.
    test(
      'updateThemePreferences_emptyRequest_returnsValidationError',
      () async {
        final InMemoryThemePreferencesService preferencesService =
            InMemoryThemePreferencesService();

        final ObjectResult<OpenfinThemePreferences> emptyUpdateResult =
            await preferencesService.updateThemePreferences(
              const UpdateThemePreferencesRequest(),
            );

        expect(emptyUpdateResult.isFailure, isTrue);
        expect(emptyUpdateResult.status, ResultStatus.validationError);
        expect(emptyUpdateResult.data, isNull);
        expect(
          emptyUpdateResult.error?.code,
          OpenfinErrorCodes.emptyThemePreferencesUpdate,
        );
        expect(
          emptyUpdateResult.error?.localizationKey,
          OpenfinErrorLocalizationKeys.emptyThemePreferencesUpdate,
        );
      },
    );

    // Context: Theme preferences are modified and then reset partially and fully.
    // Expected result: Partial reset restores only the requested section; full reset restores defaults.
    test(
      'resetThemePreferences_modifiedState_restoresDefaultPreferences',
      () async {
        final InMemoryThemePreferencesService preferencesService =
            InMemoryThemePreferencesService();

        await preferencesService.updateThemePreferences(
          const UpdateThemePreferencesRequest(
            themeMode: OpenfinThemeMode.dark,
            primaryColorValue: OpenfinAccentPalettePresets.crimsonRoseSwatch,
            secondaryColorValue: OpenfinAccentPalettePresets.sunsetAmberSwatch,
            tertiaryColorValue: OpenfinAccentPalettePresets.emeraldSwatch,
          ),
        );

        final ObjectResult<OpenfinThemePreferences> paletteOnlyResetResult =
            await preferencesService.resetThemePreferences(
              const ResetThemePreferencesRequest(resetThemeMode: false),
            );
        expect(paletteOnlyResetResult.isSuccess, isTrue);
        expect(paletteOnlyResetResult.data?.themeMode, OpenfinThemeMode.dark);
        expect(
          paletteOnlyResetResult.data?.accentPalette,
          OpenfinAccentPalette.defaultPalette,
        );

        final ObjectResult<OpenfinThemePreferences> fullResetResult =
            await preferencesService.resetThemePreferences(
              const ResetThemePreferencesRequest(),
            );
        expect(fullResetResult.isSuccess, isTrue);
        expect(
          fullResetResult.data,
          OpenfinThemePreferences.defaultPreferences,
        );
        expect(fullResetResult.data?.isDefault, isTrue);
      },
    );

    // Context: updateReducedTransparency is called to enable and then disable Reduced Transparency.
    // Expected result: Returns success with updated reducedTransparency persisted in memory and restores isDefault when turned off.
    test(
      'updateReducedTransparency_toggleOnAndOff_persistsStateAndUpdatesDefaultFlag',
      () async {
        final InMemoryThemePreferencesService preferencesService =
            InMemoryThemePreferencesService();

        final ObjectResult<OpenfinThemePreferences> enabledResult =
            await preferencesService.updateReducedTransparency(
              const UpdateReducedTransparencyRequest(reducedTransparency: true),
            );

        expect(enabledResult.isSuccess, isTrue);
        expect(enabledResult.actionType, ResultActionType.update);
        expect(enabledResult.data?.reducedTransparency, isTrue);
        expect(enabledResult.data?.isDefault, isFalse);

        final ObjectResult<OpenfinThemePreferences> persistedEnabledResult =
            await preferencesService.getThemePreferences(
              const GetThemePreferencesRequest(),
            );
        expect(persistedEnabledResult.data?.reducedTransparency, isTrue);

        final ObjectResult<OpenfinThemePreferences> disabledResult =
            await preferencesService.updateReducedTransparency(
              const UpdateReducedTransparencyRequest(
                reducedTransparency: false,
              ),
            );

        expect(disabledResult.isSuccess, isTrue);
        expect(disabledResult.data?.reducedTransparency, isFalse);
        expect(disabledResult.data?.isDefault, isTrue);
      },
    );

    // Context: updateThemePreferences receives only reducedTransparency with no mode or color fields.
    // Expected result: Accepts the single-field update and returns success with reducedTransparency set to true.
    test(
      'updateThemePreferences_onlyReducedTransparency_returnsUpdatedPreferences',
      () async {
        final InMemoryThemePreferencesService preferencesService =
            InMemoryThemePreferencesService();

        final ObjectResult<OpenfinThemePreferences> updateResult =
            await preferencesService.updateThemePreferences(
              const UpdateThemePreferencesRequest(reducedTransparency: true),
            );

        expect(updateResult.isSuccess, isTrue);
        expect(updateResult.data?.reducedTransparency, isTrue);
        expect(updateResult.data?.themeMode, OpenfinThemeMode.system);
        expect(
          updateResult.data?.accentPalette,
          OpenfinAccentPalette.defaultPalette,
        );
      },
    );

    // Context: updateThemePreferences receives reducedTransparency true alongside an invalid non-opaque tertiary color.
    // Expected result: Fails atomically with invalidAccentColor and keeps reducedTransparency unchanged at false.
    test(
      'updateThemePreferences_reducedTransparencyWithInvalidColor_rollsBackAllFields',
      () async {
        final InMemoryThemePreferencesService preferencesService =
            InMemoryThemePreferencesService();

        final ObjectResult<OpenfinThemePreferences> failedResult =
            await preferencesService.updateThemePreferences(
              const UpdateThemePreferencesRequest(
                reducedTransparency: true,
                tertiaryColorValue: 0x00123456,
              ),
            );

        expect(failedResult.isFailure, isTrue);
        expect(failedResult.status, ResultStatus.validationError);
        expect(failedResult.error?.code, OpenfinErrorCodes.invalidAccentColor);

        final ObjectResult<OpenfinThemePreferences> preservedResult =
            await preferencesService.getThemePreferences(
              const GetThemePreferencesRequest(),
            );
        expect(preservedResult.data?.reducedTransparency, isFalse);
        expect(
          preservedResult.data,
          OpenfinThemePreferences.defaultPreferences,
        );
      },
    );

    // Context: Reduced Transparency is enabled alongside custom mode/palette, then reset with preserveReducedTransparency and full default reset.
    // Expected result: Partial reset preserves reducedTransparency true while resetting mode/palette; full reset restores reducedTransparency false.
    test(
      'resetThemePreferences_reducedTransparencyEnabled_supportsPreserveAndFullReset',
      () async {
        final InMemoryThemePreferencesService preferencesService =
            InMemoryThemePreferencesService();

        await preferencesService.updateThemePreferences(
          const UpdateThemePreferencesRequest(
            themeMode: OpenfinThemeMode.dark,
            primaryColorValue: OpenfinAccentPalettePresets.cobaltBlueSwatch,
            reducedTransparency: true,
          ),
        );

        final ObjectResult<OpenfinThemePreferences>
        preservedTransparencyResult = await preferencesService
            .resetThemePreferences(
              const ResetThemePreferencesRequest(
                resetReducedTransparency: false,
              ),
            );

        expect(preservedTransparencyResult.isSuccess, isTrue);
        expect(
          preservedTransparencyResult.data?.themeMode,
          OpenfinThemeMode.system,
        );
        expect(
          preservedTransparencyResult.data?.accentPalette,
          OpenfinAccentPalette.defaultPalette,
        );
        expect(preservedTransparencyResult.data?.reducedTransparency, isTrue);
        expect(preservedTransparencyResult.data?.isDefault, isFalse);

        final ObjectResult<OpenfinThemePreferences> fullResetResult =
            await preferencesService.resetThemePreferences(
              const ResetThemePreferencesRequest(),
            );

        expect(fullResetResult.isSuccess, isTrue);
        expect(fullResetResult.data?.reducedTransparency, isFalse);
        expect(
          fullResetResult.data,
          OpenfinThemePreferences.defaultPreferences,
        );
        expect(fullResetResult.data?.isDefault, isTrue);
      },
    );
  });
}
