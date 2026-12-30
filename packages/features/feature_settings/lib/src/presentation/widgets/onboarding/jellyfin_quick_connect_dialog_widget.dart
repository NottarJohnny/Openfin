import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../l10n/settings_error_message_resolver.dart';
import '../../providers/onboarding/jellyfin_quick_connect_notifier.dart';
import '../../state/jellyfin_quick_connect_phase.dart';
import '../../state/jellyfin_quick_connect_view_state.dart';
import 'jellyfin_quick_connect_dialog_footer_widget.dart';

/// Elevated Glass modal dialog presenting the 10-foot legible 6-digit Jellyfin
/// Quick Connect pairing code, live 3-second polling status, 5-minute countdown,
/// disabled-server fallback notice, fail-closed VPN link, and automatic
/// `BACK`/background secret wiping.
final class JellyfinQuickConnectDialogWidget extends ConsumerStatefulWidget {
  /// Creates a [JellyfinQuickConnectDialogWidget].
  const JellyfinQuickConnectDialogWidget({
    required this.rawWebServerUrl,
    this.rawVpnServerUrl,
    this.useSameUrlForVpn = true,
    this.onOpenNetworkSettings,
    this.autoStartOnMount = true,
    super.key,
  });

  /// Threshold (`60 s`) below which the countdown pill switches to warning tone.
  static const int _warningCountdownThresholdSeconds = 60;

  /// Raw Web Mode HTTPS Jellyfin server URL entered or staged.
  final String rawWebServerUrl;

  /// Optional raw VPN Mode Jellyfin server URL.
  final String? rawVpnServerUrl;

  /// Whether Web and VPN modes share [rawWebServerUrl].
  final bool useSameUrlForVpn;

  /// Optional callback jumping directly to **Settings → Integrations →
  /// Network & VPN** when the fail-closed VPN gate blocks Quick Connect.
  final VoidCallback? onOpenNetworkSettings;

  /// Automatically calls `startQuickConnect(...)` after Frame 1 when `true`.
  final bool autoStartOnMount;

  /// Opens [JellyfinQuickConnectDialogWidget] as an elevated Glass modal.
  static Future<void> show({
    required BuildContext context,
    required String rawWebServerUrl,
    String? rawVpnServerUrl,
    bool useSameUrlForVpn = true,
    VoidCallback? onOpenNetworkSettings,
  }) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => JellyfinQuickConnectDialogWidget(
        rawWebServerUrl: rawWebServerUrl,
        rawVpnServerUrl: rawVpnServerUrl,
        useSameUrlForVpn: useSameUrlForVpn,
        onOpenNetworkSettings: onOpenNetworkSettings,
      ),
    );
  }

  @override
  ConsumerState<JellyfinQuickConnectDialogWidget> createState() =>
      _JellyfinQuickConnectDialogWidgetState();
}

final class _JellyfinQuickConnectDialogWidgetState
    extends ConsumerState<JellyfinQuickConnectDialogWidget>
    with WidgetsBindingObserver {
  bool _hasDismissed = false;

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
          ref
              .read(jellyfinQuickConnectProvider.notifier)
              .startQuickConnect(
                rawWebServerUrl: widget.rawWebServerUrl,
                rawVpnServerUrl: widget.rawVpnServerUrl,
                useSameUrlForVpn: widget.useSameUrlForVpn,
              ),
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
      ref.read(jellyfinQuickConnectProvider.notifier).handleAppBackgrounded();
    }
  }

  void _cancelIfNeeded(String reason) {
    if (_hasDismissed) {
      return;
    }
    _hasDismissed = true;
    ref
        .read(jellyfinQuickConnectProvider.notifier)
        .cancelSession(reason: reason);
  }

  void _closeDialog({
    required String reason,
    bool openNetworkSettings = false,
  }) {
    _cancelIfNeeded(reason);
    Navigator.of(context).pop();
    if (openNetworkSettings) {
      widget.onOpenNetworkSettings?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final JellyfinQuickConnectViewState quickConnectState = ref.watch(
      jellyfinQuickConnectProvider,
    );

    ref.listen<JellyfinQuickConnectPhase>(
      jellyfinQuickConnectProvider.select(
        (JellyfinQuickConnectViewState state) => state.phase,
      ),
      (JellyfinQuickConnectPhase? previous, JellyfinQuickConnectPhase next) {
        if (next == JellyfinQuickConnectPhase.succeeded &&
            mounted &&
            !_hasDismissed) {
          _hasDismissed = true;
          ref
              .read(jellyfinQuickConnectProvider.notifier)
              .cancelSession(reason: 'completed');
          Navigator.of(context).pop();
        }
      },
    );

    final String formattedTime = _formatCountdown(
      quickConnectState.remainingSeconds,
    );
    final String liveStatusMessage =
        quickConnectState.phase == JellyfinQuickConnectPhase.authenticating
        ? localizations.jellyfinQuickConnectAuthenticatingStatus
        : (quickConnectState.isTransientPollRetrying
              ? localizations.jellyfinQuickConnectRetryingStatus
              : localizations.jellyfinQuickConnectWaitingStatus);

    return PopScope(
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          _cancelIfNeeded('dialog_popped');
        }
      },
      child: GlassModalDialogWidget(
        key: const ValueKey<String>('jellyfin_quick_connect_dialog'),
        title: localizations.jellyfinQuickConnectDialogTitle,
        closeTooltip: localizations.jellyfinQuickConnectCancelButton,
        onClose: () => _closeDialog(reason: 'user_cancelled'),
        body: ModuleErrorBoundaryWidget(
          moduleId: 'settings.onboarding.jellyfin_quick_connect',
          moduleName: localizations.jellyfinQuickConnectDialogTitle,
          fallbackTitle: localizations.moduleErrorFallbackTitle,
          fallbackMessage: localizations.moduleErrorFallbackMessage,
          retryLabel: localizations.moduleErrorRetryButton,
          builder: (BuildContext boundaryContext) => switch (quickConnectState
              .phase) {
            JellyfinQuickConnectPhase.idle ||
            JellyfinQuickConnectPhase.initiating ||
            JellyfinQuickConnectPhase.succeeded => Padding(
              padding: const EdgeInsets.symmetric(
                vertical: OpenfinSpacing.extraLarge,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const CircularProgressIndicator(),
                  const SizedBox(height: OpenfinSpacing.medium),
                  Text(localizations.jellyfinQuickConnectInitiatingStatus),
                ],
              ),
            ),
            JellyfinQuickConnectPhase.waitingForApproval ||
            JellyfinQuickConnectPhase.authenticating => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                GlassPairingCodeDisplayWidget(
                  key: const ValueKey<String>(
                    'jellyfin_quick_connect_code_display',
                  ),
                  formattedCode: quickConnectState.formattedCode ?? '',
                  headerLabel: quickConnectState.serverName != null
                      ? localizations.jellyfinQuickConnectServerLabel(
                          quickConnectState.serverName!,
                        )
                      : null,
                  countdownLabel:
                      quickConnectState.phase ==
                          JellyfinQuickConnectPhase.waitingForApproval
                      ? localizations.jellyfinQuickConnectCountdownLabel(
                          formattedTime,
                        )
                      : null,
                  countdownTone:
                      quickConnectState.remainingSeconds <=
                          JellyfinQuickConnectDialogWidget
                              ._warningCountdownThresholdSeconds
                      ? GlassStatusTone.warning
                      : GlassStatusTone.info,
                  statusMessage: liveStatusMessage,
                ),
                const SizedBox(height: OpenfinSpacing.medium),
                Text(
                  localizations.jellyfinQuickConnectInstructions,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            JellyfinQuickConnectPhase.expired => GlassNoticeBannerWidget(
              key: const ValueKey<String>(
                'jellyfin_quick_connect_expired_banner',
              ),
              icon: Icons.timer_off_outlined,
              tone: GlassStatusTone.warning,
              title: localizations.jellyfinQuickConnectExpiredTitle,
              message: localizations.jellyfinQuickConnectExpiredMessage,
            ),
            JellyfinQuickConnectPhase.disabledOnServer =>
              GlassNoticeBannerWidget(
                key: const ValueKey<String>(
                  'jellyfin_quick_connect_disabled_banner',
                ),
                icon: Icons.phonelink_off_rounded,
                tone: GlassStatusTone.warning,
                title: localizations.jellyfinQuickConnectDisabledTitle,
                message: localizations.jellyfinQuickConnectDisabledMessage,
              ),
            JellyfinQuickConnectPhase.error =>
              quickConnectState.isVpnNotConnected
                  ? GlassNoticeBannerWidget(
                      key: const ValueKey<String>(
                        'jellyfin_quick_connect_vpn_required_banner',
                      ),
                      icon: Icons.vpn_lock_rounded,
                      tone: GlassStatusTone.warning,
                      title: localizations.jellyfinQuickConnectVpnRequiredTitle,
                      message:
                          localizations.jellyfinQuickConnectVpnRequiredMessage,
                    )
                  : GlassNoticeBannerWidget(
                      key: const ValueKey<String>(
                        'jellyfin_quick_connect_error_banner',
                      ),
                      icon: Icons.error_outline_rounded,
                      tone: GlassStatusTone.danger,
                      title: localizations.errorBannerTitle,
                      message: SettingsErrorMessageResolver.resolve(
                        localizations: localizations,
                        error:
                            quickConnectState.lastError ??
                            const OpenfinError(
                              code:
                                  OpenfinErrorCodes.jellyfinQuickConnectFailed,
                              localizationKey: OpenfinErrorLocalizationKeys
                                  .jellyfinQuickConnectFailed,
                              technicalMessage: 'Quick Connect failed.',
                            ),
                      ),
                    ),
          },
        ),
        footer: JellyfinQuickConnectDialogFooterWidget(
          quickConnectState: quickConnectState,
          canOpenNetworkSettings: widget.onOpenNetworkSettings != null,
          onRetryOrRegenerate: () => unawaited(
            ref.read(jellyfinQuickConnectProvider.notifier).retryOrRegenerate(),
          ),
          onUsePasswordFallback: () =>
              _closeDialog(reason: 'fallback_to_password'),
          onOpenNetworkSettings: () => _closeDialog(
            reason: 'open_network_settings',
            openNetworkSettings: true,
          ),
          onCancel: () => _closeDialog(reason: 'user_cancelled'),
        ),
      ),
    );
  }

  static String _formatCountdown(int totalSeconds) {
    final int clampedSeconds = totalSeconds < 0 ? 0 : totalSeconds;
    final int minutes = clampedSeconds ~/ 60;
    final int seconds = clampedSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
}
