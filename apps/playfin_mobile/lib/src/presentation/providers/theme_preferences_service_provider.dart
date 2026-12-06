import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playfin_core/playfin_core.dart';

/// Riverpod composition binding supplying the active [ThemePreferencesService]
/// implementation to the mobile application.
///
/// Overridable in tests via `ProviderScope(overrides: [...])`.
final Provider<ThemePreferencesService> themePreferencesServiceProvider =
    Provider<ThemePreferencesService>((ref) {
      return InMemoryThemePreferencesService();
    });
