import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playfin_core/playfin_core.dart';
import 'package:playfin_mobile/src/presentation/providers/theme_preferences_notifier.dart';
import 'package:playfin_mobile/src/presentation/state/theme_preferences_view_state.dart';

void main() {
  group('ThemePreferencesNotifierTest', () {
    // Context: After an invalid color error is active, updateThemeMode is called with PlayfinThemeMode.dark.
    // Expected result: Theme mode updates to dark, lastError is cleared, and isUpdating returns to false.
    test('updateThemeMode_validMode_updatesStateAndClearsError', () async {
      final ProviderContainer providerContainer = ProviderContainer();
      addTearDown(providerContainer.dispose);

      final ThemePreferencesNotifier themeNotifier = providerContainer.read(
        themePreferencesProvider.notifier,
      );

      await themeNotifier.updateAccentRoleColor(
        role: PlayfinAccentRole.primary,
        colorValue: 0x00FF0000,
      );
      expect(
        providerContainer.read(themePreferencesProvider).lastError,
        isNotNull,
      );

      await themeNotifier.updateThemeMode(PlayfinThemeMode.dark);
      final ThemePreferencesViewState updatedState = providerContainer.read(
        themePreferencesProvider,
      );

      expect(updatedState.preferences.themeMode, PlayfinThemeMode.dark);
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
          role: PlayfinAccentRole.primary,
          colorValue: PlayfinAccentPalettePresets.crimsonRoseSwatch,
        );

        final PlayfinAccentPalette validPaletteBeforeFailure = providerContainer
            .read(themePreferencesProvider)
            .preferences
            .accentPalette;

        await themeNotifier.updateAccentRoleColor(
          role: PlayfinAccentRole.secondary,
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
          PlayfinErrorCodes.invalidAccentColor,
        );
        expect(
          failedState.lastError?.localizationKey,
          PlayfinErrorLocalizationKeys.invalidAccentColor,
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
          PlayfinAccentPalettePresets.cinemaViolet,
        );

        final ThemePreferencesViewState updatedState = providerContainer.read(
          themePreferencesProvider,
        );
        expect(
          updatedState.preferences.accentPalette,
          PlayfinAccentPalettePresets.cinemaViolet.palette,
        );
        expect(updatedState.lastError, isNull);
        expect(updatedState.isUpdating, isFalse);
      },
    );

    // Context: Theme mode and accent palette are customized, then resetToDefaults is invoked.
    // Expected result: Preferences return to PlayfinThemePreferences.defaultPreferences with no error.
    test('resetToDefaults_modifiedState_restoresDefaults', () async {
      final ProviderContainer providerContainer = ProviderContainer();
      addTearDown(providerContainer.dispose);

      final ThemePreferencesNotifier themeNotifier = providerContainer.read(
        themePreferencesProvider.notifier,
      );

      await themeNotifier.updateThemeMode(PlayfinThemeMode.dark);
      await themeNotifier.applyAccentPalettePreset(
        PlayfinAccentPalettePresets.sunsetAmber,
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
        PlayfinThemePreferences.defaultPreferences,
      );
      expect(restoredState.preferences.isDefault, isTrue);
      expect(restoredState.lastError, isNull);
      expect(restoredState.isUpdating, isFalse);
    });
  });
}
