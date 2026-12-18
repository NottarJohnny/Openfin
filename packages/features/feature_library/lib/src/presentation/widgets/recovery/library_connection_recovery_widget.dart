import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_library_localizations.dart';

/// Full-bleed Glass recovery panel displayed when Jellyfin is unconfigured or
/// gated fail-closed by VPN transport / missing mode URL, offering a direct
/// deep link to **Settings → Integrations** (or **Network & VPN**).
final class LibraryConnectionRecoveryWidget extends StatelessWidget {
  /// Creates a [LibraryConnectionRecoveryWidget].
  const LibraryConnectionRecoveryWidget({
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

  /// `true` when Jellyfin has no URL configured for the active transport mode.
  final bool isMissingActiveModeUrl;

  @override
  Widget build(BuildContext context) {
    final FeatureLibraryLocalizations localizations =
        FeatureLibraryLocalizations.of(context);

    final IconData resolvedIcon;
    final String resolvedTitle;
    final String resolvedMessage;
    final String resolvedActionLabel;

    if (isVpnSetupRequired) {
      resolvedIcon = Icons.vpn_lock_rounded;
      resolvedTitle = localizations.libraryVpnSetupRequiredTitle;
      resolvedMessage = localizations.libraryVpnSetupRequiredMessage;
      resolvedActionLabel = localizations.libraryOpenNetworkVpnAction;
    } else if (isVpnDisconnected) {
      resolvedIcon = Icons.shield_outlined;
      resolvedTitle = localizations.libraryVpnDisconnectedTitle;
      resolvedMessage = localizations.libraryVpnDisconnectedMessage;
      resolvedActionLabel = localizations.libraryOpenNetworkVpnAction;
    } else if (isMissingActiveModeUrl) {
      resolvedIcon = Icons.edit_location_alt_outlined;
      resolvedTitle = localizations.libraryMissingModeUrlTitle;
      resolvedMessage = localizations.libraryMissingModeUrlMessage;
      resolvedActionLabel = localizations.libraryOpenIntegrationsAction;
    } else {
      resolvedIcon = Icons.video_library_outlined;
      resolvedTitle = localizations.libraryUnconfiguredTitle;
      resolvedMessage = localizations.libraryUnconfiguredMessage;
      resolvedActionLabel = localizations.libraryOpenIntegrationsAction;
    }

    return GlassSinglePaneScaffold(
      centerContent: true,
      child: GlassEmptyStateWidget(
        key: const ValueKey<String>('library_unconfigured_recovery'),
        icon: resolvedIcon,
        title: resolvedTitle,
        message: resolvedMessage,
        actionLabel: resolvedActionLabel,
        onActionPressed: onOpenIntegrations,
      ),
    );
  }
}
