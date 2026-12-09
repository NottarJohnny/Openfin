import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../state/theme_preferences_view_state.dart';
import '../bootstrap/startup_preferences_snapshot_provider.dart';
import 'theme_preferences_service_provider.dart';

/// Riverpod provider exposing reactive [ThemePreferencesViewState] and live
/// appearance mutation commands via [ThemePreferencesNotifier].
final NotifierProvider<ThemePreferencesNotifier, ThemePreferencesViewState>
themePreferencesProvider =
    NotifierProvider<ThemePreferencesNotifier, ThemePreferencesViewState>(
      ThemePreferencesNotifier.new,
    );

/// Riverpod notifier orchestrating live theme mode switches, 3-role accent
/// color updates, curated presets, Reduced Transparency toggles, persistence
/// hydration, defaults reset, and non-blocking error state.
final class ThemePreferencesNotifier
    extends Notifier<ThemePreferencesViewState> {
  @override
  ThemePreferencesViewState build() {
    final StartupPreferencesSnapshot? startupSnapshot = ref.watch(
      startupPreferencesSnapshotProvider,
    );
    if (startupSnapshot != null) {
      // Seed Frame 1 synchronously from pre-first-frame bootstrap hydration
      // (preserving any `partialSuccess` recovery notice) without scheduling a
      // redundant asynchronous storage read.
      return ThemePreferencesViewState(
        preferences: startupSnapshot.themePreferences,
        lastError: startupSnapshot.themeRecoveryError,
      );
    }

    // Fallback for standalone widget test harnesses that do not execute
    // pre-first-frame bootstrap hydration.
    unawaited(Future<void>.microtask(loadPreferences));
    return const ThemePreferencesViewState(
      preferences: OpenfinThemePreferences.defaultPreferences,
    );
  }

  /// Reloads the persisted [OpenfinThemePreferences] from
  /// [ThemePreferencesService].
  Future<void> loadPreferences() async {
    final ThemePreferencesService preferencesService = ref.read(
      themePreferencesServiceProvider,
    );
    final ObjectResult<OpenfinThemePreferences> result =
        await preferencesService.getThemePreferences(
          const GetThemePreferencesRequest(),
        );
    if (!ref.mounted) {
      return;
    }
    _applyPreferencesResult(result);
  }

  /// Updates the active theme brightness mode (**System**, **Light**, or
  /// **Dark**) via [ThemePreferencesService].
  Future<void> updateThemeMode(OpenfinThemeMode themeMode) async {
    state = state.copyWith(isUpdating: true);
    final ThemePreferencesService preferencesService = ref.read(
      themePreferencesServiceProvider,
    );
    final ObjectResult<OpenfinThemePreferences> result =
        await preferencesService.updateThemePreferences(
          UpdateThemePreferencesRequest(themeMode: themeMode),
        );
    if (!ref.mounted) {
      return;
    }
    _applyPreferencesResult(result);
  }

  /// Updates a single semantic accent [role] to the 32-bit opaque ARGB
  /// [colorValue].
  Future<void> updateAccentRoleColor({
    required OpenfinAccentRole role,
    required int colorValue,
  }) async {
    state = state.copyWith(isUpdating: true);
    final ThemePreferencesService preferencesService = ref.read(
      themePreferencesServiceProvider,
    );

    final UpdateThemePreferencesRequest updateRequest = switch (role) {
      OpenfinAccentRole.primary => UpdateThemePreferencesRequest(
        primaryColorValue: colorValue,
      ),
      OpenfinAccentRole.secondary => UpdateThemePreferencesRequest(
        secondaryColorValue: colorValue,
      ),
      OpenfinAccentRole.tertiary => UpdateThemePreferencesRequest(
        tertiaryColorValue: colorValue,
      ),
    };

    final ObjectResult<OpenfinThemePreferences> result =
        await preferencesService.updateThemePreferences(updateRequest);
    if (!ref.mounted) {
      return;
    }
    _applyPreferencesResult(result);
  }

  /// Atomically applies all three accent roles defined by [preset].
  Future<void> applyAccentPalettePreset(
    OpenfinAccentPalettePreset preset,
  ) async {
    state = state.copyWith(isUpdating: true);
    final ThemePreferencesService preferencesService = ref.read(
      themePreferencesServiceProvider,
    );
    final ObjectResult<OpenfinThemePreferences> result =
        await preferencesService.updateThemePreferences(
          UpdateThemePreferencesRequest(
            primaryColorValue: preset.palette.primaryColorValue,
            secondaryColorValue: preset.palette.secondaryColorValue,
            tertiaryColorValue: preset.palette.tertiaryColorValue,
          ),
        );
    if (!ref.mounted) {
      return;
    }
    _applyPreferencesResult(result);
  }

  /// Enables or disables global user-level Reduced Transparency via
  /// [ThemePreferencesService].
  Future<void> updateReducedTransparency(bool reducedTransparency) async {
    state = state.copyWith(isUpdating: true);
    final ThemePreferencesService preferencesService = ref.read(
      themePreferencesServiceProvider,
    );
    final ObjectResult<OpenfinThemePreferences> result =
        await preferencesService.updateReducedTransparency(
          UpdateReducedTransparencyRequest(
            reducedTransparency: reducedTransparency,
          ),
        );
    if (!ref.mounted) {
      return;
    }
    _applyPreferencesResult(result);
  }

  /// Restores default theme mode, default 3-role accent palette, and/or
  /// default Reduced Transparency via [ThemePreferencesService].
  Future<void> resetToDefaults({
    bool resetThemeMode = true,
    bool resetAccentPalette = true,
    bool resetReducedTransparency = true,
  }) async {
    state = state.copyWith(isUpdating: true);
    final ThemePreferencesService preferencesService = ref.read(
      themePreferencesServiceProvider,
    );
    final ObjectResult<OpenfinThemePreferences> result =
        await preferencesService.resetThemePreferences(
          ResetThemePreferencesRequest(
            resetThemeMode: resetThemeMode,
            resetAccentPalette: resetAccentPalette,
            resetReducedTransparency: resetReducedTransparency,
          ),
        );
    if (!ref.mounted) {
      return;
    }
    _applyPreferencesResult(result);
  }

  /// Dismisses the currently displayed non-blocking appearance error.
  void dismissError() {
    state = state.copyWith(clearError: true);
  }

  void _applyPreferencesResult(ObjectResult<OpenfinThemePreferences> result) {
    final OpenfinThemePreferences? resolvedPreferences = result.data;
    if (result.isSuccess && resolvedPreferences != null) {
      // Preserve recovery notices when storage returned `partialSuccess` so
      // users see a dismissible notice banner without losing defaults.
      state = state.copyWith(
        preferences: resolvedPreferences,
        lastError: result.error,
        clearError: result.error == null,
        isUpdating: false,
      );
      return;
    }

    state = state.copyWith(
      lastError:
          result.error ??
          const OpenfinError(
            code: OpenfinErrorCodes.unexpected,
            localizationKey: OpenfinErrorLocalizationKeys.unexpected,
            technicalMessage:
                'ThemePreferencesService returned a failed result without a '
                'structured OpenfinError payload.',
          ),
      isUpdating: false,
    );
  }
}
