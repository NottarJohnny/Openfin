import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../l10n/settings_error_message_resolver.dart';
import '../../state/jellyfin_quick_connect_phase.dart';
import '../../state/jellyfin_quick_connect_view_state.dart';

/// Zero-blur phase body rendered inside `JellyfinQuickConnectDialogWidget`'s
/// `ModuleErrorBoundaryWidget`, switching cleanly between initiation loading,
/// the 10-foot 6-digit pairing code display, expiry, disabled-server fallback,
/// fail-closed VPN gate notice, and error states.
final class JellyfinQuickConnectDialogBodyWidget extends StatelessWidget {
  /// Creates a [JellyfinQuickConnectDialogBodyWidget].
  const JellyfinQuickConnectDialogBodyWidget({
    required this.quickConnectState,
    super.key,
  });

  /// Threshold (`60 s`) below which the countdown pill switches to warning tone.
  static const int _warningCountdownThresholdSeconds = 60;

  /// Current Jellyfin Quick Connect presentation state.
  final JellyfinQuickConnectViewState quickConnectState;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String formattedTime = _formatCountdown(
      quickConnectState.remainingSeconds,
    );
    final String liveStatusMessage =
        quickConnectState.phase == JellyfinQuickConnectPhase.authenticating
        ? localizations.jellyfinQuickConnectAuthenticatingStatus
        : (quickConnectState.isTransientPollRetrying
              ? localizations.jellyfinQuickConnectRetryingStatus
              : localizations.jellyfinQuickConnectWaitingStatus);

    return switch (quickConnectState.phase) {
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
            key: const ValueKey<String>('jellyfin_quick_connect_code_display'),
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
                    _warningCountdownThresholdSeconds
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
        key: const ValueKey<String>('jellyfin_quick_connect_expired_banner'),
        icon: Icons.timer_off_outlined,
        tone: GlassStatusTone.warning,
        title: localizations.jellyfinQuickConnectExpiredTitle,
        message: localizations.jellyfinQuickConnectExpiredMessage,
      ),
      JellyfinQuickConnectPhase.disabledOnServer => GlassNoticeBannerWidget(
        key: const ValueKey<String>('jellyfin_quick_connect_disabled_banner'),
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
                message: localizations.jellyfinQuickConnectVpnRequiredMessage,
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
                        code: OpenfinErrorCodes.jellyfinQuickConnectFailed,
                        localizationKey: OpenfinErrorLocalizationKeys
                            .jellyfinQuickConnectFailed,
                        technicalMessage: 'Quick Connect failed.',
                      ),
                ),
              ),
    };
  }

  static String _formatCountdown(int totalSeconds) {
    final int clampedSeconds = totalSeconds < 0 ? 0 : totalSeconds;
    final int minutes = clampedSeconds ~/ 60;
    final int seconds = clampedSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
}
