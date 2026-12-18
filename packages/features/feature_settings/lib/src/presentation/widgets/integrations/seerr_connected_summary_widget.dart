import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';

/// Zero-blur summary widget displaying active or offline Seerr connection
/// metadata, dual Web/VPN endpoint status, and **Test Connection / Retry**,
/// **Edit Server URLs**, and **Disconnect** actions.
final class SeerrConnectedSummaryWidget extends StatelessWidget {
  /// Creates a [SeerrConnectedSummaryWidget].
  const SeerrConnectedSummaryWidget({
    required this.credentials,
    required this.status,
    required this.isActionInFlight,
    required this.onTestConnectionPressed,
    required this.onDisconnectConfirmed,
    this.activeTransportMode = NetworkTransportMode.web,
    this.isVpnCapabilityEnabled = true,
    this.onEditEndpointsPressed,
    this.serverStatus,
    this.userProfile,
    super.key,
  });

  /// Active or persisted Seerr session credentials metadata.
  final SeerrSessionCredentials credentials;

  /// Current Seerr connection status (`connected`, `offline`, or `connecting`).
  final SeerrConnectionStatus status;

  /// Active runtime transport mode (`web` or `vpn`).
  final NetworkTransportMode activeTransportMode;

  /// Whether `capability.vpn.wireguard.enabled` is currently enabled.
  final bool isVpnCapabilityEnabled;

  /// Disables actions while a check or disconnect is in flight.
  final bool isActionInFlight;

  /// Optional reported server status metadata (version).
  final SeerrServerStatus? serverStatus;

  /// Optional verified Seerr user profile.
  final SeerrUserProfile? userProfile;

  /// Callback triggering an on-demand connection and session health check.
  final VoidCallback onTestConnectionPressed;

  /// Optional callback opening the passwordless **Edit Server URLs** dialog.
  final VoidCallback? onEditEndpointsPressed;

  /// Callback invoked only after the user confirms the disconnect dialog.
  final VoidCallback onDisconnectConfirmed;

  Future<void> _confirmDisconnect(BuildContext context) async {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final bool isConfirmed = await GlassConfirmationDialogWidget.show(
      context: context,
      icon: Icons.logout_rounded,
      title: localizations.seerrDisconnectDialogTitle,
      message: localizations.seerrDisconnectDialogMessage,
      confirmLabel: localizations.seerrDisconnectDialogConfirm,
      cancelLabel: localizations.seerrDisconnectDialogCancel,
    );
    if (isConfirmed) {
      onDisconnectConfirmed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);

    final String resolvedUsername =
        userProfile?.username ?? credentials.username;
    final String authModeLabel = credentials.authMode == SeerrAuthMode.jellyfin
        ? localizations.seerrAuthModeJellyfin
        : localizations.seerrAuthModeLocal;
    final String primaryActionLabel = status == SeerrConnectionStatus.offline
        ? localizations.seerrRetryConnectionButton
        : localizations.seerrTestConnectionButton;

    final String activeUrlDisplay =
        credentials.resolveLogicalServerUrl(activeTransportMode) ??
        localizations.serverSummaryNotConfiguredValue;
    final String secondaryLabel =
        activeTransportMode == NetworkTransportMode.web
        ? localizations.serverSummaryVpnEndpointLabel
        : localizations.serverSummaryWebEndpointLabel;
    final String secondaryValue = credentials.useSameUrlForVpn
        ? localizations.serverSummarySameAsWebValue
        : (activeTransportMode == NetworkTransportMode.web
              ? (credentials.vpnServerUrl ??
                    localizations.serverSummaryNotConfiguredValue)
              : (credentials.serverUrl.trim().isEmpty
                    ? localizations.serverSummaryNotConfiguredValue
                    : credentials.serverUrl));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassKeyValueRowWidget(
          icon: Icons.language_rounded,
          label: localizations.seerrSummaryServerLabel,
          value: activeUrlDisplay,
        ),
        if (isVpnCapabilityEnabled)
          GlassKeyValueRowWidget(
            icon: Icons.vpn_lock_outlined,
            label: secondaryLabel,
            value: secondaryValue,
          ),
        GlassKeyValueRowWidget(
          icon: Icons.person_outline_rounded,
          label: localizations.seerrSummaryUserLabel,
          value: resolvedUsername,
        ),
        GlassKeyValueRowWidget(
          icon: Icons.verified_user_outlined,
          label: localizations.seerrSummaryAuthModeLabel,
          value: authModeLabel,
        ),
        if (serverStatus != null)
          GlassKeyValueRowWidget(
            icon: Icons.tag_rounded,
            label: localizations.seerrSummaryVersionLabel,
            value: serverStatus!.version,
          ),
        const SizedBox(height: OpenfinSpacing.medium),
        Wrap(
          spacing: OpenfinSpacing.small,
          runSpacing: OpenfinSpacing.small,
          children: <Widget>[
            GlassActionButtonWidget(
              key: const ValueKey<String>('seerr_test_connection_button'),
              label: isActionInFlight
                  ? localizations.seerrConnectingButton
                  : primaryActionLabel,
              icon: Icons.refresh_rounded,
              onPressed: isActionInFlight ? null : onTestConnectionPressed,
            ),
            if (isVpnCapabilityEnabled && onEditEndpointsPressed != null)
              GlassActionButtonWidget(
                key: const ValueKey<String>('seerr_edit_endpoints_button'),
                label: localizations.serverActionEditEndpoints,
                icon: Icons.edit_outlined,
                variant: GlassButtonVariant.secondary,
                onPressed: isActionInFlight ? null : onEditEndpointsPressed,
              ),
            GlassActionButtonWidget(
              key: const ValueKey<String>('seerr_disconnect_button'),
              label: localizations.seerrDisconnectButton,
              icon: Icons.logout_rounded,
              variant: GlassButtonVariant.secondary,
              onPressed: isActionInFlight
                  ? null
                  : () => _confirmDisconnect(context),
            ),
          ],
        ),
      ],
    );
  }
}
