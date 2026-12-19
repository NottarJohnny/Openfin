import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../../l10n/generated/feature_settings_localizations.dart';
import '../../../providers/feature_flags/feature_flags_notifier.dart';
import '../../../providers/integrations/network_transport_notifier.dart';
import '../../../state/feature_flags_view_state.dart';
import '../../../state/network_transport_view_state.dart';
import '../../../state/wireguard_status_badge_descriptor.dart';
import 'wireguard_status_badge_resolver.dart';

/// Zero-blur contextual transport status strip mounted at the top of the
/// **Jellyfin** and **Seerr** integration tabs.
///
/// Displays the active transport mode (`Web • Direct HTTPS` or live WireGuard
/// tunnel status) alongside an optional one-tap **Manage Network & VPN** button
/// whenever `section.settings.network_transport.enabled` is active.
final class IntegrationActiveTransportBannerWidget extends ConsumerWidget {
  /// Creates an [IntegrationActiveTransportBannerWidget].
  const IntegrationActiveTransportBannerWidget({
    this.onNavigateToNetworkTab,
    super.key,
  });

  /// Optional callback switching `SettingsIntegrationsDetailView` to Tab #1
  /// (`Network & VPN`).
  final VoidCallback? onNavigateToNetworkTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ({
      bool isWireguardCapabilityEnabled,
      NetworkTransportMode effectiveMode,
      WireguardConnectionStatus status,
      String? profileName,
    })
    transportBannerState = ref.watch(
      networkTransportProvider.select(
        (NetworkTransportViewState state) => (
          isWireguardCapabilityEnabled: state.isWireguardCapabilityEnabled,
          effectiveMode: state.effectiveMode,
          status: state.telemetry.status,
          profileName:
              state.telemetry.profileName ?? state.storedProfile?.profileName,
        ),
      ),
    );
    final bool isNetworkSectionVisible = ref.watch(
      featureFlagsProvider.select(
        (FeatureFlagsViewState flagsState) => flagsState.isEffectiveEnabled(
          FeatureFlagIds.sectionSettingsNetworkTransportEnabled,
        ),
      ),
    );

    if (!transportBannerState.isWireguardCapabilityEnabled) {
      return const SizedBox.shrink();
    }

    final WireguardStatusBadgeDescriptor descriptor =
        WireguardStatusBadgeResolver.resolveFromFields(
          effectiveMode: transportBannerState.effectiveMode,
          status: transportBannerState.status,
          profileName: transportBannerState.profileName,
          localizations: localizations,
        );

    return GlassStatusActionBannerWidget(
      statusLabel: descriptor.label,
      summaryText: descriptor.summaryText,
      tone: descriptor.tone,
      icon: descriptor.icon,
      actionLabel: isNetworkSectionVisible && onNavigateToNetworkTab != null
          ? localizations.integrationTransportBannerManageAction
          : null,
      onActionPressed: isNetworkSectionVisible ? onNavigateToNetworkTab : null,
    );
  }
}
