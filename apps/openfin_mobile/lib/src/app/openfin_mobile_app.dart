import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import '../l10n/generated/openfin_mobile_localizations.dart';
import '../presentation/pages/openfin_showcase_shell_page.dart';
import '../presentation/providers/theme_preferences_notifier.dart';
import '../presentation/state/theme_preferences_view_state.dart';
import '../theme/openfin_mobile_theme_mapper.dart';

/// Root Flutter widget composing `MaterialApp`, dynamic Light Pearlescent &
/// Dark Cinema Liquid Glass themes from `openfin_design_system`, reactive
/// [ThemeMode], and EN + FR localization with automatic English fallback.
final class OpenfinMobileApp extends ConsumerWidget {
  /// Creates an [OpenfinMobileApp].
  ///
  /// Supplying [locale] overrides the operating system locale (useful in tests
  /// and future manual language selection).
  const OpenfinMobileApp({this.locale, super.key});

  /// Fallback locale applied whenever the host device requests an unsupported
  /// language.
  static const Locale fallbackLocale = Locale('en');

  /// Optional explicit locale override; when `null`, the OS locale is used.
  final Locale? locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemePreferencesViewState themeState = ref.watch(
      themePreferencesProvider,
    );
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

    // Capture the originally requested locale tag before MaterialApp's
    // localeResolutionCallback normalizes unsupported locales to English so
    // `openfin_core` can accurately report `isFallbackLocale: true`.
    final Locale effectiveRequestedLocale =
        locale ?? View.of(context).platformDispatcher.locale;
    final String requestedLocaleTag = effectiveRequestedLocale
        .toLanguageTag()
        .trim();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: OpenfinMobileLocalizations.supportedLocales,
      localizationsDelegates: OpenfinMobileLocalizations.localizationsDelegates,
      localeResolutionCallback: _resolveSupportedLocale,
      onGenerateTitle: (BuildContext titleContext) =>
          OpenfinMobileLocalizations.of(titleContext).appTitle,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: resolvedThemeMode,
      home: OpenfinShowcaseShellPage(requestedLocaleTag: requestedLocaleTag),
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
