import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';

/// Zero-blur summary widget displaying active or offline Jellyfin connection
/// metadata, dual Web/VPN endpoint status, and **Test Connection / Retry**,
/// **Edit Server URLs**, and **Disconnect** actions.
final class JellyfinConnectedSummaryWidget extends StatelessWidget {
  /// Creates a [JellyfinConnectedSummaryWidget].
  const JellyfinConnectedSummaryWidget({
    required this.credentials,
    required this.status,
    required this.isActionInFlight,
    required this.onTestConnectionPressed,
    required this.onDisconnectConfirmed,
    this.activeTransportMode = NetworkTransportMode.web,
    this.isVpnCapabilityEnabled = true,
    this.onEditEndpointsPressed,
    this.serverInfo,
    this.userProfile,
    super.key,
  });

  /// Active or persisted Jellyfin session credentials metadata.
  final JellyfinSessionCredentials credentials;

  /// Current Jellyfin connection status (`connected`, `offline`, or
  /// `connecting`).
  final JellyfinConnectionStatus status;

  /// Active runtime transport mode (`web` or `vpn`).
  final NetworkTransportMode activeTransportMode;

  /// Whether `capability.vpn.wireguard.enabled` is currently enabled.
  final bool isVpnCapabilityEnabled;

  /// Disables actions while a check or disconnect is in flight.
  final bool isActionInFlight;

  /// Optional reported Jellyfin public server info (server name and version).
  final JellyfinPublicSystemInfo? serverInfo;

  /// Optional verified Jellyfin user profile.
  final JellyfinUserProfile? userProfile;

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
      title: localizations.jellyfinDisconnectDialogTitle,
      message: localizations.jellyfinDisconnectDialogMessage,
      confirmLabel: localizations.jellyfinDisconnectDialogConfirm,
      cancelLabel: localizations.jellyfinDisconnectDialogCancel,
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
    final String primaryActionLabel = status == JellyfinConnectionStatus.offline
        ? localizations.jellyfinRetryConnectionButton
        : localizations.jellyfinTestConnectionButton;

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
        if (serverInfo != null)
          GlassKeyValueRowWidget(
            icon: Icons.dns_outlined,
            label: localizations.jellyfinSummaryServerNameLabel,
            value: serverInfo!.serverName,
          ),
        GlassKeyValueRowWidget(
          icon: Icons.language_rounded,
          label: localizations.jellyfinSummaryServerUrlLabel,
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
          label: localizations.jellyfinSummaryUserLabel,
          value: resolvedUsername,
        ),
        if (serverInfo != null)
          GlassKeyValueRowWidget(
            icon: Icons.tag_rounded,
            label: localizations.jellyfinSummaryVersionLabel,
            value: serverInfo!.version,
          ),
        const SizedBox(height: OpenfinSpacing.medium),
        Wrap(
          spacing: OpenfinSpacing.small,
          runSpacing: OpenfinSpacing.small,
          children: <Widget>[
            GlassActionButtonWidget(
              key: const ValueKey<String>('jellyfin_test_connection_button'),
              label: isActionInFlight
                  ? localizations.jellyfinConnectingButton
                  : primaryActionLabel,
              icon: Icons.refresh_rounded,
              onPressed: isActionInFlight ? null : onTestConnectionPressed,
            ),
            if (isVpnCapabilityEnabled && onEditEndpointsPressed != null)
              GlassActionButtonWidget(
                key: const ValueKey<String>('jellyfin_edit_endpoints_button'),
                label: localizations.serverActionEditEndpoints,
                icon: Icons.edit_outlined,
                variant: GlassButtonVariant.secondary,
                onPressed: isActionInFlight ? null : onEditEndpointsPressed,
              ),
            GlassActionButtonWidget(
              key: const ValueKey<String>('jellyfin_disconnect_button'),
              label: localizations.jellyfinDisconnectButton,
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
