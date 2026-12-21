import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_tv_localizations.dart';
import '../../l10n/tv_error_message_resolver.dart';

/// Non-blocking, dismissible Glass notice banner surfaced at the top of the
/// 10-foot TV shell whenever theme, language, network, or feature-flag
/// preferences report a structured [OpenfinError].
final class TvShellErrorBannerWidget extends ConsumerWidget {
  /// Creates a [TvShellErrorBannerWidget].
  const TvShellErrorBannerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OpenfinTvLocalizations localizations = OpenfinTvLocalizations.of(
      context,
    );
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.extraSmall,
        OpenfinSpacing.medium,
        0,
      ),
      child: GlassNoticeBannerWidget(
        key: const ValueKey<String>('tv_shell_error_banner'),
        title: localizations.errorBannerTitle,
        message: TvErrorMessageResolver.resolve(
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
    );
  }
}
