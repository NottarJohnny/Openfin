import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../providers/feature_flags/feature_flags_notifier.dart';
import '../../providers/onboarding/companion_onboarding_notifier.dart';
import '../../state/companion_onboarding_phase.dart';
import '../../state/companion_onboarding_view_state.dart';
import '../../state/feature_flags_view_state.dart';
import 'companion_onboarding_dialog_body_widget.dart';
import 'companion_onboarding_dialog_footer_widget.dart';

/// Elevated Glass modal dialog coordinating the full Phone Companion LAN QR
/// onboarding experience, automatic lifecycle/BACK/flag-off teardown, and
/// Quick Connect handoff.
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
    final NavigatorState navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    }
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

    ref.listen<CompanionOnboardingPhase>(
      companionOnboardingProvider.select(
        (CompanionOnboardingViewState viewState) => viewState.phase,
      ),
      (CompanionOnboardingPhase? previous, CompanionOnboardingPhase next) {
        // WHY: External teardown paths (app backgrounding or live disabling of
        // `capability.onboarding.phone_companion`) reset the notifier phase to
        // `idle`. Dismiss any open modal route immediately so TV D-Pad focus
        // returns cleanly to Settings instead of leaving a stranded spinner.
        if (previous != null &&
            previous != CompanionOnboardingPhase.idle &&
            next == CompanionOnboardingPhase.idle &&
            mounted &&
            !_hasTriggeredTeardown) {
          _hasTriggeredTeardown = true;
          final NavigatorState navigator = Navigator.of(context);
          if (navigator.canPop()) {
            navigator.pop();
          }
        }
      },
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
          builder: (BuildContext boundaryContext) =>
              CompanionOnboardingDialogBodyWidget(
                onboardingState: onboardingState,
              ),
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
