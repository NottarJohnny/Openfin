import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../l10n/settings_error_message_resolver.dart';
import '../../providers/feature_flags/feature_flags_notifier.dart';
import '../../providers/onboarding/companion_onboarding_notifier.dart';
import '../../state/companion_onboarding_phase.dart';
import '../../state/companion_onboarding_view_state.dart';
import '../../state/feature_flags_view_state.dart';
import 'companion_apply_progress_content_widget.dart';
import 'companion_onboarding_dialog_footer_widget.dart';
import 'companion_qr_pairing_content_widget.dart';

/// Elevated Glass modal dialog coordinating the full Phone Companion LAN QR
/// onboarding experience, automatic lifecycle/BACK teardown, and Quick Connect
/// handoff.
///
/// Wraps its interior inside [ModuleErrorBoundaryWidget] and introduces zero
/// extra `BackdropFilter` layers beyond `GlassModalDialogWidget`'s single
/// elevated modal surface.
final class CompanionOnboardingDialogWidget extends ConsumerStatefulWidget {
  /// Creates a [CompanionOnboardingDialogWidget].
  const CompanionOnboardingDialogWidget({
    this.onContinueWithQuickConnect,
    this.autoStartOnMount = true,
    super.key,
  });

  /// Generous dialog width (`720dp`) allowing side-by-side QR code and pairing
  /// details on 10-foot TV and tablet displays without scrolling.
  static const double _wideDialogMaxWidth = 720.0;

  /// Optional callback invoked after closing the dialog when the user selects
  /// the primary **Sign in with Quick Connect** handoff button.
  final VoidCallback? onContinueWithQuickConnect;

  /// Automatically calls `startSession()` after Frame 1 when `true`.
  final bool autoStartOnMount;

  /// Opens [CompanionOnboardingDialogWidget] as an elevated Glass modal.
  static Future<void> show({
    required BuildContext context,
    VoidCallback? onContinueWithQuickConnect,
  }) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => CompanionOnboardingDialogWidget(
        onContinueWithQuickConnect: onContinueWithQuickConnect,
      ),
    );
  }

  @override
  ConsumerState<CompanionOnboardingDialogWidget> createState() =>
      _CompanionOnboardingDialogWidgetState();
}

final class _CompanionOnboardingDialogWidgetState
    extends ConsumerState<CompanionOnboardingDialogWidget>
    with WidgetsBindingObserver {
  bool _hasTriggeredTeardown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.autoStartOnMount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        unawaited(
          ref.read(companionOnboardingProvider.notifier).startSession(),
        );
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if ((lifecycleState == AppLifecycleState.paused ||
            lifecycleState == AppLifecycleState.detached) &&
        mounted) {
      unawaited(
        ref.read(companionOnboardingProvider.notifier).handleAppBackgrounded(),
      );
    }
  }

  void _ensureSessionStopped(String reason) {
    if (_hasTriggeredTeardown) {
      return;
    }
    _hasTriggeredTeardown = true;
    unawaited(
      ref
          .read(companionOnboardingProvider.notifier)
          .cancelSession(reason: reason),
    );
  }

  void _handleClose({
    required String reason,
    bool triggerQuickConnect = false,
  }) {
    _ensureSessionStopped(reason);
    Navigator.of(context).pop();
    if (triggerQuickConnect) {
      widget.onContinueWithQuickConnect?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final CompanionOnboardingViewState onboardingState = ref.watch(
      companionOnboardingProvider,
    );
    final bool isQuickConnectEnabled = ref.watch(
      featureFlagsProvider.select(
        (FeatureFlagsViewState flagsState) =>
            flagsState.effectiveFlagsMap[FeatureFlagIds
                .capabilityJellyfinQuickConnect] ??
            true,
      ),
    );
    final bool showQuickConnectHandoff =
        onboardingState.phase == CompanionOnboardingPhase.completed &&
        onboardingState.hasStagedJellyfinForQuickConnect &&
        isQuickConnectEnabled &&
        widget.onContinueWithQuickConnect != null;

    return PopScope(
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          _ensureSessionStopped('dialog_popped');
        }
      },
      child: GlassModalDialogWidget(
        key: const ValueKey<String>('companion_onboarding_dialog'),
        title: localizations.companionOnboardingDialogTitle,
        closeTooltip: localizations.companionOnboardingCancelButton,
        maxWidth: CompanionOnboardingDialogWidget._wideDialogMaxWidth,
        onClose: () => _handleClose(reason: 'user_cancelled'),
        body: ModuleErrorBoundaryWidget(
          moduleId: 'settings.onboarding.phone_companion',
          moduleName: localizations.companionOnboardingDialogTitle,
          fallbackTitle: localizations.moduleErrorFallbackTitle,
          fallbackMessage: localizations.moduleErrorFallbackMessage,
          retryLabel: localizations.moduleErrorRetryButton,
          builder: (BuildContext boundaryContext) => switch (onboardingState
              .phase) {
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
            CompanionOnboardingPhase.applying =>
              CompanionApplyProgressContentWidget(
                steps: onboardingState.steps,
                isCompleted: false,
                hasPartialFailures: onboardingState.hasPartialFailures,
              ),
            CompanionOnboardingPhase.completed =>
              CompanionApplyProgressContentWidget(
                steps: onboardingState.steps,
                isCompleted: true,
                hasPartialFailures: onboardingState.hasPartialFailures,
              ),
            CompanionOnboardingPhase.expired => GlassNoticeBannerWidget(
              key: const ValueKey<String>(
                'companion_onboarding_expired_banner',
              ),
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
                      code: OpenfinErrorCodes
                          .companionOnboardingServerStartFailed,
                      localizationKey: OpenfinErrorLocalizationKeys
                          .companionOnboardingServerStartFailed,
                      technicalMessage: 'Companion onboarding error.',
                    ),
              ),
            ),
          },
        ),
        footer: CompanionOnboardingDialogFooterWidget(
          onboardingState: onboardingState,
          showQuickConnectHandoff: showQuickConnectHandoff,
          onContinueWithQuickConnect: () => _handleClose(
            reason: 'handoff_quick_connect',
            triggerQuickConnect: true,
          ),
          onRegenerateOrRetry: () {
            _hasTriggeredTeardown = false;
            unawaited(
              ref.read(companionOnboardingProvider.notifier).startSession(),
            );
          },
          onClose: () => _handleClose(
            reason: onboardingState.phase == CompanionOnboardingPhase.completed
                ? 'completed_done'
                : 'user_cancelled',
          ),
        ),
      ),
    );
  }
}
