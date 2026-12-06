import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../theme/openfin_mobile_breakpoints.dart';
import '../../theme/openfin_mobile_spacing.dart';
import '../providers/bootstrap_greeting_provider.dart';
import '../providers/theme_preferences_notifier.dart';
import '../state/theme_preferences_view_state.dart';
import '../widgets/accent_palette_controls_card_widget.dart';
import '../widgets/bootstrap_error_banner_widget.dart';
import '../widgets/bootstrap_greeting_card_widget.dart';
import '../widgets/theme_mode_selector_card_widget.dart';

/// Responsive, `SafeArea`-aware Phase 1 bootstrap screen rendering Openfin's
/// localized Hello World greeting and live appearance verification controls.
final class BootstrapHomePage extends ConsumerWidget {
  /// Creates a [BootstrapHomePage] requesting greeting metadata for
  /// [requestedLocaleTag].
  const BootstrapHomePage({required this.requestedLocaleTag, super.key});

  /// Original device or overridden BCP-47 locale tag passed to `openfin_core`
  /// so fallback detection remains accurate even after `MaterialApp` resolves
  /// an unsupported language to English.
  final String requestedLocaleTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final ThemePreferencesViewState themeState = ref.watch(
      themePreferencesProvider,
    );
    final ThemePreferencesNotifier themeNotifier = ref.read(
      themePreferencesProvider.notifier,
    );
    final AsyncValue<ObjectResult<BootstrapGreeting>> greetingAsyncValue = ref
        .watch(bootstrapGreetingProvider(requestedLocaleTag));

    final BootstrapGreeting? resolvedGreeting = greetingAsyncValue.maybeWhen(
      data: (ObjectResult<BootstrapGreeting> result) => result.data,
      orElse: () => null,
    );

    final OpenfinError? greetingError = greetingAsyncValue.when(
      data: (ObjectResult<BootstrapGreeting> result) {
        if (!result.isFailure) {
          return null;
        }
        return result.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.unexpected,
              localizationKey: OpenfinErrorLocalizationKeys.unexpected,
              technicalMessage:
                  'BootstrapGreetingService returned a failed result without a '
                  'structured OpenfinError payload.',
            );
      },
      loading: () => null,
      error: (Object error, StackTrace stackTrace) => OpenfinError(
        code: OpenfinErrorCodes.unexpected,
        localizationKey: OpenfinErrorLocalizationKeys.unexpected,
        technicalMessage: error.toString(),
        cause: error,
        stackTrace: stackTrace,
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(localizations.appTitle), centerTitle: false),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints viewportConstraints) {
            final bool isCompactViewport = OpenfinMobileBreakpoints.isCompact(
              viewportConstraints.maxWidth,
            );
            final double horizontalPadding = isCompactViewport
                ? OpenfinMobileSpacing.regular
                : OpenfinMobileSpacing.extraLarge;

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: OpenfinMobileSpacing.regular,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: OpenfinMobileSpacing.maximumContentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (greetingError != null) ...<Widget>[
                        BootstrapErrorBannerWidget(error: greetingError),
                        const SizedBox(height: OpenfinMobileSpacing.regular),
                      ],
                      if (themeState.lastError != null) ...<Widget>[
                        BootstrapErrorBannerWidget(
                          error: themeState.lastError!,
                          onDismiss: themeNotifier.dismissError,
                        ),
                        const SizedBox(height: OpenfinMobileSpacing.regular),
                      ],
                      BootstrapGreetingCardWidget(
                        accentPalette: themeState.preferences.accentPalette,
                        greeting: resolvedGreeting,
                        isLoading: greetingAsyncValue.isLoading,
                      ),
                      const SizedBox(height: OpenfinMobileSpacing.regular),
                      ThemeModeSelectorCardWidget(
                        selectedThemeMode: themeState.preferences.themeMode,
                        onThemeModeSelected: themeNotifier.updateThemeMode,
                      ),
                      const SizedBox(height: OpenfinMobileSpacing.regular),
                      AccentPaletteControlsCardWidget(
                        activePalette: themeState.preferences.accentPalette,
                        onPresetSelected:
                            themeNotifier.applyAccentPalettePreset,
                        onRoleColorSelected:
                            (OpenfinAccentRole role, int colorValue) {
                              themeNotifier.updateAccentRoleColor(
                                role: role,
                                colorValue: colorValue,
                              );
                            },
                        onResetToDefault: () {
                          themeNotifier.resetToDefaults(resetThemeMode: false);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
