import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import '../l10n/generated/openfin_mobile_localizations.dart';
import '../module/mobile_module_registry_provider.dart';
import '../navigation/openfin_mobile_router_provider.dart';
import '../theme/openfin_mobile_theme_mapper.dart';

/// Root Flutter widget composing `MaterialApp.router`, dynamic Light
/// Pearlescent & Dark Cinema Liquid Glass themes from `openfin_design_system`,
/// live language preference switching (`System` / `English` / `Français`), and
/// dynamic `GoRouter` navigation driven by `ModuleRegistry` and
/// `featureFlagsProvider`.
final class OpenfinMobileApp extends StatelessWidget {
  /// Creates an [OpenfinMobileApp].
  ///
  /// Supplying [locale] simulates an operating system locale override when
  /// `OpenfinLanguagePreference.system` is active (useful in tests).
  const OpenfinMobileApp({this.locale, super.key});

  /// Fallback locale applied whenever the host device requests an unsupported
  /// language.
  static const Locale fallbackLocale = Locale('en');

  /// Optional simulated OS locale applied when `languagePreference` is
  /// `system`.
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    // Ensure `featureFlagDefinitionsProvider` always mirrors the active
    // `mobileModuleRegistryProvider` even in tests that mount
    // `ProviderScope(child: OpenfinMobileApp())` without manual overrides.
    return ProviderScope(
      overrides: [
        featureFlagDefinitionsProvider.overrideWith(
          (Ref ref) =>
              ref.watch(mobileModuleRegistryProvider).registeredFeatureFlags,
        ),
      ],
      child: Consumer(
        builder: (BuildContext consumerContext, WidgetRef ref, Widget? child) {
          final ThemePreferencesViewState themeState = ref.watch(
            themePreferencesProvider,
          );
          final LanguagePreferenceViewState languageState = ref.watch(
            languagePreferenceProvider,
          );
          final GoRouter router = ref.watch(openfinMobileRouterProvider);
          final OpenfinThemePreferences activePreferences =
              themeState.preferences;

          final ThemeData lightTheme = OpenfinMobileThemeMapper.buildThemeData(
            preferences: activePreferences,
            brightness: Brightness.light,
          );
          final ThemeData darkTheme = OpenfinMobileThemeMapper.buildThemeData(
            preferences: activePreferences,
            brightness: Brightness.dark,
          );
          final ThemeMode resolvedThemeMode =
              OpenfinMobileThemeMapper.toFlutterThemeMode(
                activePreferences.themeMode,
              );

          final Locale? effectiveLocale = switch (languageState.preference) {
            OpenfinLanguagePreference.system => locale,
            OpenfinLanguagePreference.english => const Locale('en'),
            OpenfinLanguagePreference.french => const Locale('fr'),
          };

          return MaterialApp.router(
            debugShowCheckedModeBanner: false,
            locale: effectiveLocale,
            supportedLocales: OpenfinMobileLocalizations.supportedLocales,
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              ...OpenfinMobileLocalizations.localizationsDelegates,
              FeatureSettingsLocalizations.delegate,
            ],
            localeResolutionCallback: _resolveSupportedLocale,
            onGenerateTitle: (BuildContext titleContext) =>
                OpenfinMobileLocalizations.of(titleContext).appTitle,
            theme: lightTheme,
            darkTheme: darkTheme,
            themeMode: resolvedThemeMode,
            routerConfig: router,
          );
        },
      ),
    );
  }

  /// Matches [deviceLocale] against [supportedLocales] by primary language code
  /// (`en` or `fr`), falling back cleanly to [fallbackLocale] (`en`) for any
  /// unsupported device locale.
  static Locale _resolveSupportedLocale(
    Locale? deviceLocale,
    Iterable<Locale> supportedLocales,
  ) {
    if (deviceLocale != null) {
      for (final Locale candidateLocale in supportedLocales) {
        if (candidateLocale.languageCode == deviceLocale.languageCode) {
          return candidateLocale;
        }
      }
    }
    return fallbackLocale;
  }
}
