import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../../domain/models/wireguard_byte_count_formatter.dart';
import '../../../../l10n/generated/feature_settings_localizations.dart';

/// Zero-blur WireGuard profile and live tunnel telemetry summary displaying
/// Profile Name, Peer Endpoint, Client Tunnel IP(s), Last Handshake status,
/// formatted RX/TX byte counters, and lifecycle actions (**Connect / Reconnect /
/// Test Tunnel**, **Edit Profile**, **Disconnect**, **Switch to Web Mode**, and
/// confirmation-gated **Delete Profile**).
final class WireguardTunnelSummaryWidget extends StatelessWidget {
  /// Creates a [WireguardTunnelSummaryWidget].
  const WireguardTunnelSummaryWidget({
    required this.profile,
    required this.telemetry,
    required this.effectiveMode,
    required this.isActionInFlight,
    required this.onConnectOrReconnectPressed,
    required this.onDisconnectPressed,
    required this.onEditProfilePressed,
    required this.onSwitchToWebPressed,
    required this.onDeleteProfileConfirmed,
    super.key,
  });

  /// Stored encrypted WireGuard profile metadata.
  final WireguardTunnelProfile profile;

  /// Current runtime tunnel telemetry snapshot.
  final WireguardTunnelTelemetry telemetry;

  /// Current effective transport mode (`web` or `vpn`).
  final NetworkTransportMode effectiveMode;

  /// Disables actions while a tunnel operation is running.
  final bool isActionInFlight;

  /// Callback initiating a handshake-verified connect or reconnect.
  final VoidCallback onConnectOrReconnectPressed;

  /// Callback stopping the active tunnel without erasing the profile.
  final VoidCallback onDisconnectPressed;

  /// Callback opening the profile in secret-preserving **Edit Profile** mode.
  final VoidCallback onEditProfilePressed;

  /// Callback switching transport mode to `Web`.
  final VoidCallback onSwitchToWebPressed;

  /// Callback invoked only after confirming the delete profile dialog.
  final VoidCallback onDeleteProfileConfirmed;

  Future<void> _confirmDeleteProfile(BuildContext context) async {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final bool confirmed = await GlassConfirmationDialogWidget.show(
      context: context,
      icon: Icons.delete_outline_rounded,
      title: localizations.wireguardDeleteDialogTitle,
      message: localizations.wireguardDeleteDialogMessage,
      confirmLabel: localizations.wireguardDeleteDialogConfirm,
      cancelLabel: localizations.wireguardDeleteDialogCancel,
    );
    if (confirmed) {
      onDeleteProfileConfirmed();
    }
  }

  static String _formatUtcTimestamp(DateTime timestampUtc) {
    final DateTime localTime = timestampUtc.toLocal();
    final String hours = localTime.hour.toString().padLeft(2, '0');
    final String minutes = localTime.minute.toString().padLeft(2, '0');
    final String seconds = localTime.second.toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);

    final bool isConnected = telemetry.hasVerifiedConnection;
    final bool isVpnMode = effectiveMode == NetworkTransportMode.vpn;
    final String handshakeText = telemetry.lastHandshakeAtUtc != null
        ? localizations.wireguardSummaryHandshakeVerifiedValue(
            _formatUtcTimestamp(telemetry.lastHandshakeAtUtc!),
          )
        : localizations.wireguardSummaryHandshakePendingValue;
    final String trafficText = localizations.wireguardSummaryTrafficValue(
      WireguardByteCountFormatter.formatBytes(telemetry.rxBytes),
      WireguardByteCountFormatter.formatBytes(telemetry.txBytes),
    );

    final String primaryConnectLabel = isActionInFlight
        ? localizations.wireguardConnectingVerifyingHandshakeLabel
        : isConnected
        ? localizations.wireguardActionTestTunnel
        : telemetry.status == WireguardConnectionStatus.handshakeFailed
        ? localizations.wireguardActionReconnect
        : localizations.wireguardActionConnect;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassKeyValueRowWidget(
          icon: Icons.badge_outlined,
          label: localizations.wireguardSummaryProfileNameLabel,
          value: profile.profileName,
        ),
        GlassKeyValueRowWidget(
          icon: Icons.router_outlined,
          label: localizations.wireguardSummaryPeerEndpointLabel,
          value: profile.peerConfig.endpoint,
        ),
        GlassKeyValueRowWidget(
          icon: Icons.lan_outlined,
          label: localizations.wireguardSummaryTunnelIpLabel,
          value: profile.interfaceConfig.addresses.join(', '),
        ),
        GlassKeyValueRowWidget(
          icon: Icons.verified_user_outlined,
          label: localizations.wireguardSummaryLastHandshakeLabel,
          value: handshakeText,
        ),
        GlassKeyValueRowWidget(
          icon: Icons.swap_vert_rounded,
          label: localizations.wireguardSummaryTrafficLabel,
          value: trafficText,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        Wrap(
          spacing: OpenfinSpacing.small,
          runSpacing: OpenfinSpacing.small,
          children: <Widget>[
            if (isVpnMode)
              GlassActionButtonWidget(
                key: const ValueKey<String>(
                  'wireguard_connect_or_test_tunnel_button',
                ),
                label: primaryConnectLabel,
                icon: isConnected
                    ? Icons.refresh_rounded
                    : Icons.shield_rounded,
                onPressed: isActionInFlight
                    ? null
                    : onConnectOrReconnectPressed,
              ),
            GlassActionButtonWidget(
              key: const ValueKey<String>('wireguard_edit_profile_button'),
              label: localizations.wireguardActionEditProfile,
              icon: Icons.edit_outlined,
              variant: GlassButtonVariant.secondary,
              onPressed: isActionInFlight ? null : onEditProfilePressed,
            ),
            if (isConnected)
              GlassActionButtonWidget(
                key: const ValueKey<String>('wireguard_disconnect_button'),
                label: localizations.wireguardActionDisconnect,
                icon: Icons.link_off_rounded,
                variant: GlassButtonVariant.secondary,
                onPressed: isActionInFlight ? null : onDisconnectPressed,
              ),
            if (isVpnMode && !isConnected)
              GlassActionButtonWidget(
                key: const ValueKey<String>('wireguard_switch_to_web_button'),
                label: localizations.wireguardActionSwitchToWeb,
                icon: Icons.public_rounded,
                variant: GlassButtonVariant.secondary,
                onPressed: isActionInFlight ? null : onSwitchToWebPressed,
              ),
            GlassActionButtonWidget(
              key: const ValueKey<String>('wireguard_delete_profile_button'),
              label: localizations.wireguardActionDeleteProfile,
              icon: Icons.delete_outline_rounded,
              variant: GlassButtonVariant.secondary,
              onPressed: isActionInFlight
                  ? null
                  : () => _confirmDeleteProfile(context),
            ),
          ],
        ),
      ],
    );
  }
}
