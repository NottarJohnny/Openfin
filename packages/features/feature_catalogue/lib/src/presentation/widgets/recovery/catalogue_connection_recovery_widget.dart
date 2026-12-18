import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Full-bleed Glass recovery panel displayed when Seerr is unconfigured or
/// gated fail-closed by VPN transport / missing mode URL, offering a direct
/// deep link to **Settings → Integrations** (or **Network & VPN**).
final class CatalogueConnectionRecoveryWidget extends StatelessWidget {
  /// Creates a [CatalogueConnectionRecoveryWidget].
  const CatalogueConnectionRecoveryWidget({
    required this.onOpenIntegrations,
    this.isVpnSetupRequired = false,
    this.isVpnDisconnected = false,
    this.isMissingActiveModeUrl = false,
    super.key,
  });

  /// Callback deep-linking to **Settings → Integrations** (or
  /// `/settings/integrations?tab=network` when VPN-gated).
  final VoidCallback onOpenIntegrations;

  /// `true` when VPN mode is active without a stored WireGuard profile.
  final bool isVpnSetupRequired;

  /// `true` when VPN mode is active and the WireGuard tunnel is disconnected.
  final bool isVpnDisconnected;

  /// `true` when Seerr has no URL configured for the active transport mode.
  final bool isMissingActiveModeUrl;

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations localizations =
        FeatureCatalogueLocalizations.of(context);

    final IconData resolvedIcon;
    final String resolvedTitle;
    final String resolvedMessage;
    final String resolvedActionLabel;

    if (isVpnSetupRequired) {
      resolvedIcon = Icons.vpn_lock_rounded;
      resolvedTitle = localizations.catalogueVpnSetupRequiredTitle;
      resolvedMessage = localizations.catalogueVpnSetupRequiredMessage;
      resolvedActionLabel = localizations.catalogueOpenNetworkVpnAction;
    } else if (isVpnDisconnected) {
      resolvedIcon = Icons.shield_outlined;
      resolvedTitle = localizations.catalogueVpnDisconnectedTitle;
      resolvedMessage = localizations.catalogueVpnDisconnectedMessage;
      resolvedActionLabel = localizations.catalogueOpenNetworkVpnAction;
    } else if (isMissingActiveModeUrl) {
      resolvedIcon = Icons.edit_location_alt_outlined;
      resolvedTitle = localizations.catalogueMissingModeUrlTitle;
      resolvedMessage = localizations.catalogueMissingModeUrlMessage;
      resolvedActionLabel = localizations.catalogueOpenIntegrationsAction;
    } else {
      resolvedIcon = Icons.explore_off_outlined;
      resolvedTitle = localizations.catalogueUnconfiguredTitle;
      resolvedMessage = localizations.catalogueUnconfiguredMessage;
      resolvedActionLabel = localizations.catalogueOpenIntegrationsAction;
    }

    return GlassSinglePaneScaffold(
      centerContent: true,
      child: GlassEmptyStateWidget(
        key: const ValueKey<String>('catalogue_unconfigured_recovery'),
        icon: resolvedIcon,
        title: resolvedTitle,
        message: resolvedMessage,
        actionLabel: resolvedActionLabel,
        onActionPressed: onOpenIntegrations,
      ),
    );
  }
}
