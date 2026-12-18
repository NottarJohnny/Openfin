import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../l10n/openfin_error_message_resolver.dart';

/// Non-blocking, dismissible Glass notice banner surfaced at the top of the
/// mobile shell whenever theme, language, or feature-flag preferences report a
/// structured [OpenfinError] (such as storage corruption recovery or write
/// failure).
final class ShellErrorBannerWidget extends ConsumerWidget {
  /// Creates a [ShellErrorBannerWidget].
  const ShellErrorBannerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final OpenfinError? themeError = ref.watch(
      themePreferencesProvider.select(
        (ThemePreferencesViewState state) => state.lastError,
      ),
    );
    final OpenfinError? languageError = ref.watch(
      languagePreferenceProvider.select(
        (LanguagePreferenceViewState state) => state.lastError,
      ),
    );
    final OpenfinError? featureFlagError = ref.watch(
      featureFlagsProvider.select(
        (FeatureFlagsViewState state) => state.lastError,
      ),
    );
    final OpenfinError? networkRecoveryError = ref.watch(
      networkTransportProvider.select(
        (NetworkTransportViewState state) =>
            state.lastError?.code ==
                OpenfinErrorCodes.preferencesStorageCorrupted
            ? state.lastError
            : null,
      ),
    );

    final OpenfinError? activeError =
        featureFlagError ?? networkRecoveryError ?? languageError ?? themeError;
    if (activeError == null) {
      return const SizedBox.shrink();
    }

    final bool isRecoveryNotice =
        activeError.code == OpenfinErrorCodes.preferencesStorageCorrupted;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          OpenfinSpacing.medium,
          OpenfinSpacing.extraSmall,
          OpenfinSpacing.medium,
          0,
        ),
        child: GlassNoticeBannerWidget(
          key: const ValueKey<String>('shell_error_banner'),
          title: localizations.errorBannerTitle,
          message: OpenfinErrorMessageResolver.resolve(
            localizations: localizations,
            error: activeError,
          ),
          tone: isRecoveryNotice
              ? GlassStatusTone.warning
              : GlassStatusTone.danger,
          icon: isRecoveryNotice
              ? Icons.warning_amber_rounded
              : Icons.error_outline_rounded,
          dismissLabel: localizations.errorBannerDismissButton,
          onDismiss: () {
            if (isRecoveryNotice) {
              // Clear `preferencesStorageCorrupted` across all preference
              // notifiers currently holding that startup recovery code so
              // multi-group corruption notices dismiss in a single tap while
              // leaving any distinct runtime action error untouched.
              if (featureFlagError?.code ==
                  OpenfinErrorCodes.preferencesStorageCorrupted) {
                ref.read(featureFlagsProvider.notifier).dismissError();
              }
              if (networkRecoveryError?.code ==
                  OpenfinErrorCodes.preferencesStorageCorrupted) {
                ref.read(networkTransportProvider.notifier).dismissError();
              }
              if (languageError?.code ==
                  OpenfinErrorCodes.preferencesStorageCorrupted) {
                ref.read(languagePreferenceProvider.notifier).dismissError();
              }
              if (themeError?.code ==
                  OpenfinErrorCodes.preferencesStorageCorrupted) {
                ref.read(themePreferencesProvider.notifier).dismissError();
              }
              return;
            }

            if (featureFlagError != null) {
              ref.read(featureFlagsProvider.notifier).dismissError();
            } else if (languageError != null) {
              ref.read(languagePreferenceProvider.notifier).dismissError();
            } else {
              ref.read(themePreferencesProvider.notifier).dismissError();
            }
          },
        ),
      ),
    );
  }
}
