import 'package:playfin_core/playfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('InMemoryThemePreferencesServiceTest', () {
    // Context: A freshly created InMemoryThemePreferencesService is queried via getThemePreferences.
    // Expected result: Returns success with PlayfinThemePreferences.defaultPreferences.
    test(
      'getThemePreferences_initialState_returnsDefaultPreferences',
      () async {
        final InMemoryThemePreferencesService preferencesService =
            InMemoryThemePreferencesService();

        final ObjectResult<PlayfinThemePreferences> initialResult =
            await preferencesService.getThemePreferences(
              const GetThemePreferencesRequest(),
            );

        expect(initialResult.isSuccess, isTrue);
        expect(initialResult.status, ResultStatus.success);
        expect(initialResult.actionType, ResultActionType.fetch);
        expect(initialResult.data, PlayfinThemePreferences.defaultPreferences);
        expect(initialResult.data?.isDefault, isTrue);
      },
    );

    // Context: updateThemePreferences is called with a valid dark mode and 3 opaque ARGB colors.
    // Expected result: Persists and returns the updated PlayfinThemePreferences.
    test(
      'updateThemePreferences_validModeAndPalette_returnsUpdatedPreferences',
      () async {
        final InMemoryThemePreferencesService preferencesService =
            InMemoryThemePreferencesService();

        final ObjectResult<PlayfinThemePreferences>
        updateResult = await preferencesService.updateThemePreferences(
          const UpdateThemePreferencesRequest(
            themeMode: PlayfinThemeMode.dark,
            primaryColorValue: PlayfinAccentPalettePresets.emeraldSwatch,
            secondaryColorValue: PlayfinAccentPalettePresets.oceanCyanSwatch,
            tertiaryColorValue: PlayfinAccentPalettePresets.sunsetAmberSwatch,
          ),
        );

        expect(updateResult.isSuccess, isTrue);
        expect(updateResult.actionType, ResultActionType.update);
        expect(updateResult.data?.themeMode, PlayfinThemeMode.dark);
        expect(
          updateResult.data?.accentPalette,
          const PlayfinAccentPalette(
            primaryColorValue: PlayfinAccentPalettePresets.emeraldSwatch,
            secondaryColorValue: PlayfinAccentPalettePresets.oceanCyanSwatch,
            tertiaryColorValue: PlayfinAccentPalettePresets.sunsetAmberSwatch,
          ),
        );
        expect(updateResult.data?.isDefault, isFalse);

        final ObjectResult<PlayfinThemePreferences> persistedResult =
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
            themeMode: PlayfinThemeMode.light,
            primaryColorValue: PlayfinAccentPalettePresets.royalVioletSwatch,
          ),
        );

        final ObjectResult<PlayfinThemePreferences> failedResult =
            await preferencesService.updateThemePreferences(
              const UpdateThemePreferencesRequest(
                themeMode: PlayfinThemeMode.dark,
                secondaryColorValue: 0x80FFFFFF,
              ),
            );

        expect(failedResult.isFailure, isTrue);
        expect(failedResult.status, ResultStatus.validationError);
        expect(failedResult.data, isNull);
        expect(failedResult.error?.code, PlayfinErrorCodes.invalidAccentColor);
        expect(
          failedResult.error?.localizationKey,
          PlayfinErrorLocalizationKeys.invalidAccentColor,
        );

        final ObjectResult<PlayfinThemePreferences> preservedResult =
            await preferencesService.getThemePreferences(
              const GetThemePreferencesRequest(),
            );
        expect(preservedResult.data?.themeMode, PlayfinThemeMode.light);
        expect(
          preservedResult.data?.accentPalette.primaryColorValue,
          PlayfinAccentPalettePresets.royalVioletSwatch,
        );
        expect(
          preservedResult.data?.accentPalette.secondaryColorValue,
          PlayfinAccentPalette.defaultSecondaryColorValue,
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

        final ObjectResult<PlayfinThemePreferences> emptyUpdateResult =
            await preferencesService.updateThemePreferences(
              const UpdateThemePreferencesRequest(),
            );

        expect(emptyUpdateResult.isFailure, isTrue);
        expect(emptyUpdateResult.status, ResultStatus.validationError);
        expect(emptyUpdateResult.data, isNull);
        expect(
          emptyUpdateResult.error?.code,
          PlayfinErrorCodes.emptyThemePreferencesUpdate,
        );
        expect(
          emptyUpdateResult.error?.localizationKey,
          PlayfinErrorLocalizationKeys.emptyThemePreferencesUpdate,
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
            themeMode: PlayfinThemeMode.dark,
            primaryColorValue: PlayfinAccentPalettePresets.crimsonRoseSwatch,
            secondaryColorValue: PlayfinAccentPalettePresets.sunsetAmberSwatch,
            tertiaryColorValue: PlayfinAccentPalettePresets.emeraldSwatch,
          ),
        );

        final ObjectResult<PlayfinThemePreferences> paletteOnlyResetResult =
            await preferencesService.resetThemePreferences(
              const ResetThemePreferencesRequest(resetThemeMode: false),
            );
        expect(paletteOnlyResetResult.isSuccess, isTrue);
        expect(paletteOnlyResetResult.data?.themeMode, PlayfinThemeMode.dark);
        expect(
          paletteOnlyResetResult.data?.accentPalette,
          PlayfinAccentPalette.defaultPalette,
        );

        final ObjectResult<PlayfinThemePreferences> fullResetResult =
            await preferencesService.resetThemePreferences(
              const ResetThemePreferencesRequest(),
            );
        expect(fullResetResult.isSuccess, isTrue);
        expect(
          fullResetResult.data,
          PlayfinThemePreferences.defaultPreferences,
        );
        expect(fullResetResult.data?.isDefault, isTrue);
      },
    );
  });
}
