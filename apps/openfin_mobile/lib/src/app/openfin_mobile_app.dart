import 'dart:async';

import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_library/feature_library.dart';
import 'package:feature_player/feature_player.dart';
import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import '../l10n/generated/openfin_mobile_localizations.dart';
import '../navigation/openfin_mobile_router_provider.dart';
import '../theme/openfin_mobile_theme_mapper.dart';

/// Root Flutter widget composing `MaterialApp.router`, dynamic Light
/// Pearlescent & Dark Cinema Liquid Glass themes from `openfin_design_system`,
/// live language preference switching (`System` / `English` / `Français`),
/// foreground WireGuard UDP tunnel resume observation, and dynamic `GoRouter`
/// navigation driven by `ModuleRegistry` and `featureFlagsProvider`.
final class OpenfinMobileApp extends ConsumerStatefulWidget {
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
  ConsumerState<OpenfinMobileApp> createState() => _OpenfinMobileAppState();
}

final class _OpenfinMobileAppState extends ConsumerState<OpenfinMobileApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.resumed && mounted) {
      unawaited(ref.read(networkTransportProvider.notifier).handleAppResumed());
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemePreferencesViewState themeState = ref.watch(
      themePreferencesProvider,
    );
    final LanguagePreferenceViewState languageState = ref.watch(
      languagePreferenceProvider,
    );
    final GoRouter router = ref.watch(openfinMobileRouterProvider);
    final OpenfinThemePreferences activePreferences = themeState.preferences;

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
      OpenfinLanguagePreference.system => widget.locale,
      OpenfinLanguagePreference.english => const Locale('en'),
      OpenfinLanguagePreference.french => const Locale('fr'),
    };

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      locale: effectiveLocale,
      supportedLocales: OpenfinMobileLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        ...OpenfinMobileLocalizations.localizationsDelegates,
        FeatureCatalogueLocalizations.delegate,
        FeatureLibraryLocalizations.delegate,
        FeaturePlayerLocalizations.delegate,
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
  }

  /// Matches [deviceLocale] against [supportedLocales] by primary language code
  /// (`en` or `fr`), falling back cleanly to [OpenfinMobileApp.fallbackLocale]
  /// (`en`) for any unsupported device locale.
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
    return OpenfinMobileApp.fallbackLocale;
  }
}
