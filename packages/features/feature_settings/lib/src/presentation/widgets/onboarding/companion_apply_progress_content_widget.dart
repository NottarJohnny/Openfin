import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../l10n/settings_error_message_resolver.dart';

/// Zero-blur multi-step Apply & Connect progress checklist rendered inside
/// `CompanionOnboardingDialogWidget` during and after automated WireGuard →
/// Jellyfin → Seerr provisioning.
final class CompanionApplyProgressContentWidget extends StatelessWidget {
  /// Creates a [CompanionApplyProgressContentWidget].
  const CompanionApplyProgressContentWidget({
    required this.steps,
    required this.isCompleted,
    required this.hasPartialFailures,
    super.key,
  });

  /// Ordered live snapshots for each submitted onboarding service.
  final List<CompanionApplyStepSnapshot> steps;

  /// Whether the automated apply sequence has reached completion.
  final bool isCompleted;

  /// Whether at least one step failed or was skipped by fail-closed VPN gating.
  final bool hasPartialFailures;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final String heading = !isCompleted
        ? localizations.companionOnboardingApplyingTitle
        : (hasPartialFailures
              ? localizations.companionOnboardingPartialSuccessTitle
              : localizations.companionOnboardingCompletedTitle);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          heading,
          key: const ValueKey<String>('companion_apply_progress_heading'),
          style: textTheme.titleMedium?.copyWith(color: colorScheme.onSurface),
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        for (int index = 0; index < steps.length; index++) ...<Widget>[
          if (index > 0) const SizedBox(height: OpenfinSpacing.small),
          GlassStepProgressRowWidget(
            key: ValueKey<String>(
              'companion_apply_step_${steps[index].stepId.wireValue}',
            ),
            title: _resolveStepTitle(localizations, steps[index].stepId),
            statusLabel: _resolveStepStatusLabel(
              localizations,
              steps[index].status,
            ),
            state: _mapStepState(steps[index].status),
            detail: _resolveStepDetail(localizations, steps[index]),
          ),
        ],
      ],
    );
  }

  static String _resolveStepTitle(
    FeatureSettingsLocalizations localizations,
    CompanionApplyStepId stepId,
  ) {
    return switch (stepId) {
      CompanionApplyStepId.wireguard =>
        localizations.companionOnboardingStepWireguardTitle,
      CompanionApplyStepId.jellyfin =>
        localizations.companionOnboardingStepJellyfinTitle,
      CompanionApplyStepId.seerr =>
        localizations.companionOnboardingStepSeerrTitle,
    };
  }

  static String _resolveStepStatusLabel(
    FeatureSettingsLocalizations localizations,
    CompanionApplyStepStatus status,
  ) {
    return switch (status) {
      CompanionApplyStepStatus.pending =>
        localizations.companionOnboardingStepPending,
      CompanionApplyStepStatus.inProgress =>
        localizations.companionOnboardingStepInProgress,
      CompanionApplyStepStatus.succeeded =>
        localizations.companionOnboardingStepConnected,
      CompanionApplyStepStatus.stagedAwaitingSignIn =>
        localizations.companionOnboardingStepStagedQuickConnect,
      CompanionApplyStepStatus.skipped =>
        localizations.companionOnboardingStepSkippedVpn,
      CompanionApplyStepStatus.failed =>
        localizations.companionOnboardingStepFailed,
    };
  }

  static String? _resolveStepDetail(
    FeatureSettingsLocalizations localizations,
    CompanionApplyStepSnapshot snapshot,
  ) {
    final String? errorKey = snapshot.errorLocalizationKey;
    if (errorKey != null && errorKey.isNotEmpty) {
      return SettingsErrorMessageResolver.resolve(
        localizations: localizations,
        error: OpenfinError(
          code: errorKey,
          localizationKey: errorKey,
          technicalMessage: errorKey,
        ),
      );
    }
    return switch (snapshot.messageKey) {
      'companionOnboardingStepStagedQuickConnect' =>
        localizations.companionOnboardingStepStagedQuickConnect,
      'companionOnboardingStepStagedSignIn' =>
        localizations.companionOnboardingStepStagedSignIn,
      'companionOnboardingStepSkippedVpn' =>
        localizations.companionOnboardingStepSkippedVpn,
      _ => null,
    };
  }

  static GlassStepProgressState _mapStepState(CompanionApplyStepStatus status) {
    return switch (status) {
      CompanionApplyStepStatus.pending => GlassStepProgressState.pending,
      CompanionApplyStepStatus.inProgress => GlassStepProgressState.inProgress,
      CompanionApplyStepStatus.succeeded => GlassStepProgressState.success,
      CompanionApplyStepStatus.stagedAwaitingSignIn =>
        GlassStepProgressState.warning,
      CompanionApplyStepStatus.skipped => GlassStepProgressState.skipped,
      CompanionApplyStepStatus.failed => GlassStepProgressState.error,
    };
  }
}
