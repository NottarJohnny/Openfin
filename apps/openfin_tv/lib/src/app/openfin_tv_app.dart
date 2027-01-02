import 'dart:async';

import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_library/feature_library.dart';
import 'package:feature_player/feature_player.dart';
import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../l10n/generated/openfin_tv_localizations.dart';
import '../navigation/openfin_tv_router_provider.dart';
import '../theme/openfin_tv_theme_mapper.dart';

/// Root Flutter widget for `apps/openfin_tv` wrapping `MaterialApp.router`
/// inside `OpenfinLayoutScope(formFactor: OpenfinFormFactor.tv,
/// defaultMediaDetailMode: AdaptiveDetailPresentationMode.fullscreen)`,
/// dynamic Dark Cinema / Warm Alabaster Liquid Glass themes, live EN/FR locale
/// switching, and foreground WireGuard tunnel resume handling.
final class OpenfinTvApp extends ConsumerStatefulWidget {
  /// Creates an [OpenfinTvApp].
  ///
  /// Supplying [locale] simulates an OS locale override when
  /// `OpenfinLanguagePreference.system` is active (useful in tests).
  const OpenfinTvApp({this.locale, super.key});

  /// Fallback locale applied whenever the host TV OS requests an unsupported
  /// language.
  static const Locale fallbackLocale = Locale('en');

  /// Optional simulated OS locale applied when `languagePreference` is
  /// `system`.
  final Locale? locale;

  @override
  ConsumerState<OpenfinTvApp> createState() => _OpenfinTvAppState();
}

final class _OpenfinTvAppState extends ConsumerState<OpenfinTvApp>
    with WidgetsBindingObserver {
  OpenfinThemePreferences? _cachedThemePreferences;
  ThemeData? _cachedLightTheme;
  ThemeData? _cachedDarkTheme;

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
    if (!mounted) {
      return;
    }
    if (lifecycleState == AppLifecycleState.resumed) {
      unawaited(ref.read(networkTransportProvider.notifier).handleAppResumed());
      return;
    }
    if (lifecycleState == AppLifecycleState.paused ||
        lifecycleState == AppLifecycleState.detached) {
      // WHY: Immediately close any active ephemeral LAN onboarding listener
      // (revoking its 256-bit token) and wipe any in-memory Quick Connect
      // secret when the TV app leaves the foreground (ADR-0017).
      unawaited(
        ref.read(companionOnboardingProvider.notifier).handleAppBackgrounded(),
      );
      ref.read(jellyfinQuickConnectProvider.notifier).handleAppBackgrounded();
    }
  }

  @override
  Widget build(BuildContext context) {
    final OpenfinThemePreferences activePreferences = ref.watch(
      themePreferencesProvider.select(
        (ThemePreferencesViewState state) => state.preferences,
      ),
    );
    final OpenfinLanguagePreference activeLanguagePreference = ref.watch(
      languagePreferenceProvider.select(
        (LanguagePreferenceViewState state) => state.preference,
      ),
    );
    final GoRouter router = ref.watch(openfinTvRouterProvider);

    if (_cachedThemePreferences != activePreferences ||
        _cachedLightTheme == null ||
        _cachedDarkTheme == null) {
      _cachedThemePreferences = activePreferences;
      _cachedLightTheme = OpenfinTvThemeMapper.buildThemeData(
        preferences: activePreferences,
        brightness: Brightness.light,
      );
      _cachedDarkTheme = OpenfinTvThemeMapper.buildThemeData(
        preferences: activePreferences,
        brightness: Brightness.dark,
      );
    }

    final ThemeData lightTheme = _cachedLightTheme!;
    final ThemeData darkTheme = _cachedDarkTheme!;
    final ThemeMode resolvedThemeMode = OpenfinTvThemeMapper.toFlutterThemeMode(
      activePreferences.themeMode,
    );

    final Locale? effectiveLocale = switch (activeLanguagePreference) {
      OpenfinLanguagePreference.system => widget.locale,
      OpenfinLanguagePreference.english => const Locale('en'),
      OpenfinLanguagePreference.french => const Locale('fr'),
    };

    return OpenfinLayoutScope(
      formFactor: OpenfinFormFactor.tv,
      defaultMediaDetailMode: AdaptiveDetailPresentationMode.fullscreen,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        locale: effectiveLocale,
        supportedLocales: OpenfinTvLocalizations.supportedLocales,
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          ...OpenfinTvLocalizations.localizationsDelegates,
          FeatureCatalogueLocalizations.delegate,
          FeatureLibraryLocalizations.delegate,
          FeaturePlayerLocalizations.delegate,
          FeatureSettingsLocalizations.delegate,
        ],
        localeResolutionCallback: _resolveSupportedLocale,
        onGenerateTitle: (BuildContext titleContext) =>
            OpenfinTvLocalizations.of(titleContext).appTitle,
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: resolvedThemeMode,
        routerConfig: router,
      ),
    );
  }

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
    return OpenfinTvApp.fallbackLocale;
  }
}
