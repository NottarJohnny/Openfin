import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playfin_core/playfin_core.dart';

import '../state/theme_preferences_view_state.dart';
import 'theme_preferences_service_provider.dart';

/// Riverpod provider exposing reactive [ThemePreferencesViewState] and mutation
/// commands via [ThemePreferencesNotifier].
final NotifierProvider<ThemePreferencesNotifier, ThemePreferencesViewState>
themePreferencesProvider =
    NotifierProvider<ThemePreferencesNotifier, ThemePreferencesViewState>(
      ThemePreferencesNotifier.new,
    );

/// Riverpod notifier orchestrating live theme mode switches, 3-role accent
/// color updates, curated presets, defaults reset, and non-blocking error state.
final class ThemePreferencesNotifier
    extends Notifier<ThemePreferencesViewState> {
  @override
  ThemePreferencesViewState build() {
    return const ThemePreferencesViewState(
      preferences: PlayfinThemePreferences.defaultPreferences,
    );
  }

  /// Reloads the current [PlayfinThemePreferences] from
  /// [ThemePreferencesService].
  Future<void> loadPreferences() async {
    state = state.copyWith(isUpdating: true);
    final ThemePreferencesService preferencesService = ref.read(
      themePreferencesServiceProvider,
    );
    final ObjectResult<PlayfinThemePreferences> result =
        await preferencesService.getThemePreferences(
          const GetThemePreferencesRequest(),
        );
    _applyPreferencesResult(result);
  }

  /// Updates the active theme brightness mode (**System**, **Light**, or
  /// **Dark**) via [ThemePreferencesService].
  Future<void> updateThemeMode(PlayfinThemeMode themeMode) async {
    state = state.copyWith(isUpdating: true);
    final ThemePreferencesService preferencesService = ref.read(
      themePreferencesServiceProvider,
    );
    final ObjectResult<PlayfinThemePreferences> result =
        await preferencesService.updateThemePreferences(
          UpdateThemePreferencesRequest(themeMode: themeMode),
        );
    _applyPreferencesResult(result);
  }

  /// Updates a single semantic accent [role] to the 32-bit opaque ARGB
  /// [colorValue].
  ///
  /// If validation fails in `playfin_core`, the previous valid appearance is
  /// preserved and `state.lastError` is populated for non-blocking display.
  Future<void> updateAccentRoleColor({
    required PlayfinAccentRole role,
    required int colorValue,
  }) async {
    state = state.copyWith(isUpdating: true);
    final ThemePreferencesService preferencesService = ref.read(
      themePreferencesServiceProvider,
    );

    final UpdateThemePreferencesRequest updateRequest = switch (role) {
      PlayfinAccentRole.primary => UpdateThemePreferencesRequest(
        primaryColorValue: colorValue,
      ),
      PlayfinAccentRole.secondary => UpdateThemePreferencesRequest(
        secondaryColorValue: colorValue,
      ),
      PlayfinAccentRole.tertiary => UpdateThemePreferencesRequest(
        tertiaryColorValue: colorValue,
      ),
    };

    final ObjectResult<PlayfinThemePreferences> result =
        await preferencesService.updateThemePreferences(updateRequest);
    _applyPreferencesResult(result);
  }

  /// Atomically applies all three accent roles defined by [preset].
  Future<void> applyAccentPalettePreset(
    PlayfinAccentPalettePreset preset,
  ) async {
    state = state.copyWith(isUpdating: true);
    final ThemePreferencesService preferencesService = ref.read(
      themePreferencesServiceProvider,
    );
    final ObjectResult<PlayfinThemePreferences> result =
        await preferencesService.updateThemePreferences(
          UpdateThemePreferencesRequest(
            primaryColorValue: preset.palette.primaryColorValue,
            secondaryColorValue: preset.palette.secondaryColorValue,
            tertiaryColorValue: preset.palette.tertiaryColorValue,
          ),
        );
    _applyPreferencesResult(result);
  }

  /// Restores default theme mode and/or default 3-role accent palette via
  /// [ThemePreferencesService].
  Future<void> resetToDefaults({
    bool resetThemeMode = true,
    bool resetAccentPalette = true,
  }) async {
    state = state.copyWith(isUpdating: true);
    final ThemePreferencesService preferencesService = ref.read(
      themePreferencesServiceProvider,
    );
    final ObjectResult<PlayfinThemePreferences> result =
        await preferencesService.resetThemePreferences(
          ResetThemePreferencesRequest(
            resetThemeMode: resetThemeMode,
            resetAccentPalette: resetAccentPalette,
          ),
        );
    _applyPreferencesResult(result);
  }

  /// Dismisses the currently displayed non-blocking appearance error.
  void dismissError() {
    state = state.copyWith(clearError: true);
  }

  void _applyPreferencesResult(ObjectResult<PlayfinThemePreferences> result) {
    final PlayfinThemePreferences? resolvedPreferences = result.data;
    if (result.isSuccess && resolvedPreferences != null) {
      state = state.copyWith(
        preferences: resolvedPreferences,
        clearError: true,
        isUpdating: false,
      );
      return;
    }

    // Keep the previously valid appearance state intact and expose only a
    // structured error so the UI never crashes or renders a broken theme.
    state = state.copyWith(
      lastError:
          result.error ??
          const PlayfinError(
            code: PlayfinErrorCodes.unexpected,
            localizationKey: PlayfinErrorLocalizationKeys.unexpected,
            technicalMessage:
                'ThemePreferencesService returned a failed result without a '
                'structured PlayfinError payload.',
          ),
      isUpdating: false,
    );
  }
}
