import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playfin_core/playfin_core.dart';

import '../l10n/generated/playfin_mobile_localizations.dart';
import '../presentation/pages/bootstrap_home_page.dart';
import '../presentation/providers/theme_preferences_notifier.dart';
import '../presentation/state/theme_preferences_view_state.dart';
import '../theme/playfin_mobile_theme_builder.dart';

/// Root Flutter widget composing `MaterialApp`, dynamic Light/Dark Material 3
/// themes, reactive [ThemeMode], and EN + FR localization with automatic
/// English fallback.
final class PlayfinMobileApp extends ConsumerWidget {
  /// Creates a [PlayfinMobileApp].
  ///
  /// Supplying [locale] overrides the operating system locale (useful in tests
  /// and future manual language selection).
  const PlayfinMobileApp({this.locale, super.key});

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
    final PlayfinThemePreferences activePreferences = themeState.preferences;

    final ThemeData lightTheme = PlayfinMobileThemeBuilder.buildThemeData(
      preferences: activePreferences,
      brightness: Brightness.light,
    );
    final ThemeData darkTheme = PlayfinMobileThemeBuilder.buildThemeData(
      preferences: activePreferences,
      brightness: Brightness.dark,
    );
    final ThemeMode resolvedThemeMode =
        PlayfinMobileThemeBuilder.resolveThemeMode(activePreferences.themeMode);

    // Capture the originally requested locale tag before MaterialApp's
    // localeResolutionCallback normalizes unsupported locales to English so
    // `playfin_core` can accurately report `isFallbackLocale: true`.
    final Locale effectiveRequestedLocale =
        locale ?? View.of(context).platformDispatcher.locale;
    final String requestedLocaleTag = effectiveRequestedLocale
        .toLanguageTag()
        .trim();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: PlayfinMobileLocalizations.supportedLocales,
      localizationsDelegates: PlayfinMobileLocalizations.localizationsDelegates,
      localeResolutionCallback: _resolveSupportedLocale,
      onGenerateTitle: (BuildContext titleContext) =>
          PlayfinMobileLocalizations.of(titleContext).appTitle,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: resolvedThemeMode,
      home: BootstrapHomePage(requestedLocaleTag: requestedLocaleTag),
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
