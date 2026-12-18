import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../../l10n/generated/feature_settings_localizations.dart';
import '../../../state/network_transport_view_state.dart';
import '../../../state/wireguard_status_badge_descriptor.dart';

/// Pure presentation mapper resolving a [NetworkTransportViewState] into a
/// localized [WireguardStatusBadgeDescriptor] for status pills and contextual
/// transport banners.
abstract final class WireguardStatusBadgeResolver {
  /// Resolves the localized [WireguardStatusBadgeDescriptor] for
  /// [transportState].
  static WireguardStatusBadgeDescriptor resolve({
    required NetworkTransportViewState transportState,
    required FeatureSettingsLocalizations localizations,
  }) {
    if (transportState.effectiveMode == NetworkTransportMode.web) {
      return WireguardStatusBadgeDescriptor(
        label: localizations.wireguardStatusWebDirect,
        summaryText: localizations.integrationTransportBannerWebActive,
        tone: GlassStatusTone.info,
        icon: Icons.public_rounded,
      );
    }

    final String resolvedProfileName =
        transportState.telemetry.profileName ??
        transportState.storedProfile?.profileName ??
        WireguardTunnelProfile.defaultProfileName;

    return switch (transportState.telemetry.status) {
      WireguardConnectionStatus.connected => WireguardStatusBadgeDescriptor(
        label: localizations.wireguardStatusConnected,
        summaryText: localizations.integrationTransportBannerVpnConnected(
          resolvedProfileName,
        ),
        tone: GlassStatusTone.positive,
        icon: Icons.verified_user_rounded,
      ),
      WireguardConnectionStatus.connecting => WireguardStatusBadgeDescriptor(
        label: localizations.wireguardStatusConnecting,
        summaryText: localizations.integrationTransportBannerVpnConnecting,
        tone: GlassStatusTone.info,
        icon: Icons.sync_lock_rounded,
      ),
      WireguardConnectionStatus.reconnecting => WireguardStatusBadgeDescriptor(
        label: localizations.wireguardStatusReconnecting,
        summaryText: localizations.integrationTransportBannerVpnReconnecting,
        tone: GlassStatusTone.info,
        icon: Icons.sync_rounded,
      ),
      WireguardConnectionStatus.handshakeFailed =>
        WireguardStatusBadgeDescriptor(
          label: localizations.wireguardStatusHandshakeFailed,
          summaryText:
              localizations.integrationTransportBannerVpnHandshakeFailed,
          tone: GlassStatusTone.danger,
          icon: Icons.gpp_bad_rounded,
        ),
      WireguardConnectionStatus.vaultError => WireguardStatusBadgeDescriptor(
        label: localizations.wireguardStatusVaultError,
        summaryText: localizations.wireguardVaultErrorBannerTitle,
        tone: GlassStatusTone.danger,
        icon: Icons.key_off_rounded,
      ),
      WireguardConnectionStatus.disconnected => WireguardStatusBadgeDescriptor(
        label: localizations.wireguardStatusDisconnected,
        summaryText: localizations.integrationTransportBannerVpnDisconnected,
        tone: GlassStatusTone.warning,
        icon: Icons.shield_outlined,
      ),
      WireguardConnectionStatus.unconfigured => WireguardStatusBadgeDescriptor(
        label: localizations.wireguardStatusSetupRequired,
        summaryText: localizations.integrationTransportBannerVpnSetupRequired,
        tone: GlassStatusTone.warning,
        icon: Icons.vpn_lock_rounded,
      ),
    };
  }
}
