import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../state/companion_onboarding_phase.dart';
import '../../state/companion_onboarding_view_state.dart';

/// Zero-blur footer action bar for `CompanionOnboardingDialogWidget` adapting
/// D-Pad primary focus across pairing, expiry, error, and completion states
/// (including the post-apply **Sign in with Quick Connect** handoff).
final class CompanionOnboardingDialogFooterWidget extends StatelessWidget {
  /// Creates a [CompanionOnboardingDialogFooterWidget].
  const CompanionOnboardingDialogFooterWidget({
    required this.onboardingState,
    required this.showQuickConnectHandoff,
    required this.onContinueWithQuickConnect,
    required this.onRegenerateOrRetry,
    required this.onClose,
    super.key,
  });

  /// Current Phone Companion onboarding presentation state.
  final CompanionOnboardingViewState onboardingState;

  /// Whether the primary Quick Connect handoff CTA should be displayed.
  final bool showQuickConnectHandoff;

  /// Invoked when the user triggers **Sign in with Quick Connect**.
  final VoidCallback onContinueWithQuickConnect;

  /// Invoked when regenerating a QR code or retrying pairing.
  final VoidCallback onRegenerateOrRetry;

  /// Invoked when dismissing the dialog via **Done** or **Cancel**.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final CompanionOnboardingPhase phase = onboardingState.phase;
    final bool isRecoveryPhase =
        phase == CompanionOnboardingPhase.expired ||
        phase == CompanionOnboardingPhase.networkChanged ||
        phase == CompanionOnboardingPhase.error;
    final bool isCompleted = phase == CompanionOnboardingPhase.completed;

    return Wrap(
      alignment: WrapAlignment.end,
      spacing: OpenfinSpacing.small,
      runSpacing: OpenfinSpacing.small,
      children: <Widget>[
        if (showQuickConnectHandoff)
          GlassActionButtonWidget(
            key: const ValueKey<String>(
              'companion_continue_quick_connect_button',
            ),
            label: localizations.companionOnboardingContinueQuickConnectButton,
            icon: Icons.pin_rounded,
            autofocus: true,
            onPressed: onContinueWithQuickConnect,
          ),
        if (isRecoveryPhase)
          GlassActionButtonWidget(
            key: const ValueKey<String>('companion_regenerate_qr_button'),
            label: phase == CompanionOnboardingPhase.error
                ? localizations.companionOnboardingRetryButton
                : localizations.companionOnboardingRegenerateButton,
            icon: Icons.refresh_rounded,
            autofocus: true,
            onPressed: onRegenerateOrRetry,
          ),
        if (isCompleted && onboardingState.hasPartialFailures)
          GlassActionButtonWidget(
            key: const ValueKey<String>('companion_retry_pairing_button'),
            label: localizations.companionOnboardingRetryButton,
            icon: Icons.refresh_rounded,
            variant: GlassButtonVariant.secondary,
            onPressed: onRegenerateOrRetry,
          ),
        GlassActionButtonWidget(
          key: const ValueKey<String>('companion_close_dialog_button'),
          label: isCompleted
              ? localizations.companionOnboardingDoneButton
              : localizations.companionOnboardingCancelButton,
          variant: showQuickConnectHandoff || isRecoveryPhase
              ? GlassButtonVariant.secondary
              : GlassButtonVariant.primary,
          autofocus:
              (isCompleted && !showQuickConnectHandoff) ||
              phase == CompanionOnboardingPhase.waitingForPhone,
          onPressed: onClose,
        ),
      ],
    );
  }
}
