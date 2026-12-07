import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_mobile/src/presentation/providers/theme_preferences_notifier.dart';
import 'package:openfin_mobile/src/presentation/state/theme_preferences_view_state.dart';

void main() {
  group('ThemePreferencesNotifierTest', () {
    // Context: After an invalid color error is active, updateThemeMode is called with OpenfinThemeMode.dark.
    // Expected result: Theme mode updates to dark, lastError is cleared, and isUpdating returns to false.
    test('updateThemeMode_validMode_updatesStateAndClearsError', () async {
      final ProviderContainer providerContainer = ProviderContainer();
      addTearDown(providerContainer.dispose);

      final ThemePreferencesNotifier themeNotifier = providerContainer.read(
        themePreferencesProvider.notifier,
      );

      await themeNotifier.updateAccentRoleColor(
        role: OpenfinAccentRole.primary,
        colorValue: 0x00FF0000,
      );
      expect(
        providerContainer.read(themePreferencesProvider).lastError,
        isNotNull,
      );

      await themeNotifier.updateThemeMode(OpenfinThemeMode.dark);
      final ThemePreferencesViewState updatedState = providerContainer.read(
        themePreferencesProvider,
      );

      expect(updatedState.preferences.themeMode, OpenfinThemeMode.dark);
      expect(updatedState.lastError, isNull);
      expect(updatedState.isUpdating, isFalse);
    });

    // Context: A valid primary color is applied, followed by an invalid non-opaque secondary color update.
    // Expected result: lastError holds invalidAccentColor, previous valid palette is preserved, and dismissError clears lastError.
    test(
      'updateAccentRoleColor_invalidColor_setsLastErrorAndKeepsPreviousPalette',
      () async {
        final ProviderContainer providerContainer = ProviderContainer();
        addTearDown(providerContainer.dispose);

        final ThemePreferencesNotifier themeNotifier = providerContainer.read(
          themePreferencesProvider.notifier,
        );

        await themeNotifier.updateAccentRoleColor(
          role: OpenfinAccentRole.primary,
          colorValue: OpenfinAccentPalettePresets.crimsonRoseSwatch,
        );

        final OpenfinAccentPalette validPaletteBeforeFailure = providerContainer
            .read(themePreferencesProvider)
            .preferences
            .accentPalette;

        await themeNotifier.updateAccentRoleColor(
          role: OpenfinAccentRole.secondary,
          colorValue: 0x4000FF00,
        );

        final ThemePreferencesViewState failedState = providerContainer.read(
          themePreferencesProvider,
        );
        expect(failedState.isUpdating, isFalse);
        expect(
          failedState.preferences.accentPalette,
          validPaletteBeforeFailure,
        );
        expect(
          failedState.lastError?.code,
          OpenfinErrorCodes.invalidAccentColor,
        );
        expect(
          failedState.lastError?.localizationKey,
          OpenfinErrorLocalizationKeys.invalidAccentColor,
        );

        themeNotifier.dismissError();
        expect(
          providerContainer.read(themePreferencesProvider).lastError,
          isNull,
        );
      },
    );

    // Context: A curated 3-role preset (Cinema Violet) is applied through the notifier.
    // Expected result: All three accent roles update atomically to match the Cinema Violet palette.
    test(
      'applyAccentPalettePreset_cinemaViolet_updatesAllThreeRoles',
      () async {
        final ProviderContainer providerContainer = ProviderContainer();
        addTearDown(providerContainer.dispose);

        final ThemePreferencesNotifier themeNotifier = providerContainer.read(
          themePreferencesProvider.notifier,
        );

        await themeNotifier.applyAccentPalettePreset(
          OpenfinAccentPalettePresets.cinemaViolet,
        );

        final ThemePreferencesViewState updatedState = providerContainer.read(
          themePreferencesProvider,
        );
        expect(
          updatedState.preferences.accentPalette,
          OpenfinAccentPalettePresets.cinemaViolet.palette,
        );
        expect(updatedState.lastError, isNull);
        expect(updatedState.isUpdating, isFalse);
      },
    );

    // Context: Theme mode and accent palette are customized, then resetToDefaults is invoked.
    // Expected result: Preferences return to OpenfinThemePreferences.defaultPreferences with no error.
    test('resetToDefaults_modifiedState_restoresDefaults', () async {
      final ProviderContainer providerContainer = ProviderContainer();
      addTearDown(providerContainer.dispose);

      final ThemePreferencesNotifier themeNotifier = providerContainer.read(
        themePreferencesProvider.notifier,
      );

      await themeNotifier.updateThemeMode(OpenfinThemeMode.dark);
      await themeNotifier.applyAccentPalettePreset(
        OpenfinAccentPalettePresets.sunsetAmber,
      );

      expect(
        providerContainer.read(themePreferencesProvider).preferences.isDefault,
        isFalse,
      );

      await themeNotifier.resetToDefaults();
      final ThemePreferencesViewState restoredState = providerContainer.read(
        themePreferencesProvider,
      );

      expect(
        restoredState.preferences,
        OpenfinThemePreferences.defaultPreferences,
      );
      expect(restoredState.preferences.isDefault, isTrue);
      expect(restoredState.lastError, isNull);
      expect(restoredState.isUpdating, isFalse);
    });

    // Context: After an invalid color error is active, updateReducedTransparency toggles true and then false.
    // Expected result: Updates reducedTransparency live, clears lastError, and updates isDefault accurately.
    test(
      'updateReducedTransparency_toggleOnAndOff_updatesStateAndClearsError',
      () async {
        final ProviderContainer providerContainer = ProviderContainer();
        addTearDown(providerContainer.dispose);

        final ThemePreferencesNotifier themeNotifier = providerContainer.read(
          themePreferencesProvider.notifier,
        );

        await themeNotifier.updateAccentRoleColor(
          role: OpenfinAccentRole.primary,
          colorValue: 0x10FF0000,
        );
        expect(
          providerContainer.read(themePreferencesProvider).lastError,
          isNotNull,
        );

        await themeNotifier.updateReducedTransparency(true);
        final ThemePreferencesViewState enabledState = providerContainer.read(
          themePreferencesProvider,
        );
        expect(enabledState.preferences.reducedTransparency, isTrue);
        expect(enabledState.preferences.isDefault, isFalse);
        expect(enabledState.lastError, isNull);
        expect(enabledState.isUpdating, isFalse);

        await themeNotifier.updateReducedTransparency(false);
        final ThemePreferencesViewState disabledState = providerContainer.read(
          themePreferencesProvider,
        );
        expect(disabledState.preferences.reducedTransparency, isFalse);
        expect(disabledState.preferences.isDefault, isTrue);
        expect(disabledState.isUpdating, isFalse);
      },
    );

    // Context: Theme mode, accent palette, and Reduced Transparency are customized, then resetToDefaults is invoked with resetReducedTransparency false and then true.
    // Expected result: Partial reset preserves reducedTransparency true; full reset restores all defaults including reducedTransparency false.
    test(
      'resetToDefaults_withReducedTransparencyEnabled_supportsPartialAndFullReset',
      () async {
        final ProviderContainer providerContainer = ProviderContainer();
        addTearDown(providerContainer.dispose);

        final ThemePreferencesNotifier themeNotifier = providerContainer.read(
          themePreferencesProvider.notifier,
        );

        await themeNotifier.updateThemeMode(OpenfinThemeMode.light);
        await themeNotifier.applyAccentPalettePreset(
          OpenfinAccentPalettePresets.emeraldStudio,
        );
        await themeNotifier.updateReducedTransparency(true);

        await themeNotifier.resetToDefaults(resetReducedTransparency: false);
        final ThemePreferencesViewState partialResetState = providerContainer
            .read(themePreferencesProvider);
        expect(
          partialResetState.preferences.themeMode,
          OpenfinThemeMode.system,
        );
        expect(
          partialResetState.preferences.accentPalette,
          OpenfinAccentPalette.defaultPalette,
        );
        expect(partialResetState.preferences.reducedTransparency, isTrue);
        expect(partialResetState.preferences.isDefault, isFalse);

        await themeNotifier.resetToDefaults();
        final ThemePreferencesViewState fullResetState = providerContainer.read(
          themePreferencesProvider,
        );
        expect(
          fullResetState.preferences,
          OpenfinThemePreferences.defaultPreferences,
        );
        expect(fullResetState.preferences.reducedTransparency, isFalse);
        expect(fullResetState.preferences.isDefault, isTrue);
      },
    );
  });
}
