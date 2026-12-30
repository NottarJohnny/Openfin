import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../l10n/settings_error_message_resolver.dart';
import '../../state/companion_onboarding_phase.dart';
import '../../state/companion_onboarding_view_state.dart';
import 'companion_apply_progress_content_widget.dart';
import 'companion_qr_pairing_content_widget.dart';

/// Zero-blur phase body rendered inside `CompanionOnboardingDialogWidget`'s
/// `ModuleErrorBoundaryWidget`, switching cleanly between startup loading,
/// QR code pairing, automated Apply & Connect progress, and recovery banners.
final class CompanionOnboardingDialogBodyWidget extends StatelessWidget {
  /// Creates a [CompanionOnboardingDialogBodyWidget].
  const CompanionOnboardingDialogBodyWidget({
    required this.onboardingState,
    super.key,
  });

  /// Current Phone Companion onboarding presentation state.
  final CompanionOnboardingViewState onboardingState;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);

    return switch (onboardingState.phase) {
      CompanionOnboardingPhase.idle ||
      CompanionOnboardingPhase.starting => Padding(
        padding: const EdgeInsets.symmetric(
          vertical: OpenfinSpacing.extraLarge,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const CircularProgressIndicator(),
            const SizedBox(height: OpenfinSpacing.medium),
            Text(localizations.companionOnboardingStartingMessage),
          ],
        ),
      ),
      CompanionOnboardingPhase.waitingForPhone =>
        onboardingState.session != null
            ? CompanionQrPairingContentWidget(
                session: onboardingState.session!,
                remainingSeconds: onboardingState.remainingSeconds,
              )
            : const SizedBox.shrink(),
      CompanionOnboardingPhase.applying => CompanionApplyProgressContentWidget(
        steps: onboardingState.steps,
        isCompleted: false,
        hasPartialFailures: onboardingState.hasPartialFailures,
      ),
      CompanionOnboardingPhase.completed => CompanionApplyProgressContentWidget(
        steps: onboardingState.steps,
        isCompleted: true,
        hasPartialFailures: onboardingState.hasPartialFailures,
      ),
      CompanionOnboardingPhase.expired => GlassNoticeBannerWidget(
        key: const ValueKey<String>('companion_onboarding_expired_banner'),
        icon: Icons.timer_off_outlined,
        tone: GlassStatusTone.warning,
        title: localizations.companionOnboardingExpiredTitle,
        message: localizations.companionOnboardingExpiredMessage,
      ),
      CompanionOnboardingPhase.networkChanged => GlassNoticeBannerWidget(
        key: const ValueKey<String>(
          'companion_onboarding_network_changed_banner',
        ),
        icon: Icons.wifi_off_rounded,
        tone: GlassStatusTone.warning,
        title: localizations.companionOnboardingNetworkChangedTitle,
        message: localizations.companionOnboardingNetworkChangedMessage,
      ),
      CompanionOnboardingPhase.error => GlassNoticeBannerWidget(
        key: const ValueKey<String>('companion_onboarding_error_banner'),
        icon: Icons.error_outline_rounded,
        tone: GlassStatusTone.danger,
        title: localizations.errorBannerTitle,
        message: SettingsErrorMessageResolver.resolve(
          localizations: localizations,
          error:
              onboardingState.lastError ??
              const OpenfinError(
                code: OpenfinErrorCodes.companionOnboardingServerStartFailed,
                localizationKey: OpenfinErrorLocalizationKeys
                    .companionOnboardingServerStartFailed,
                technicalMessage: 'Companion onboarding error.',
              ),
        ),
      ),
    };
  }
}
