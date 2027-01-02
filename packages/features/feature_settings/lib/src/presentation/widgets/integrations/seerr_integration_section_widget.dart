import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../l10n/settings_error_message_resolver.dart';
import '../../providers/feature_flags/feature_flags_notifier.dart';
import '../../providers/feature_flags/openfin_app_platform_provider.dart';
import '../../providers/integrations/network_transport_notifier.dart';
import '../../providers/integrations/seerr_connection_notifier.dart';
import '../../state/feature_flags_view_state.dart';
import '../../state/network_transport_view_state.dart';
import '../../state/seerr_connection_view_state.dart';
import '../../state/seerr_status_badge_descriptor.dart';
import '../onboarding/companion_onboarding_banner_card_widget.dart';
import '../onboarding/companion_onboarding_dialog_widget.dart';
import 'network/integration_active_transport_banner_widget.dart';
import 'network/server_endpoint_edit_dialog_widget.dart';
import 'seerr_connected_summary_widget.dart';
import 'seerr_connection_form_widget.dart';
import 'seerr_status_badge_resolver.dart';

/// Level-2 modular Settings section (`settings.integration.seerr`,
/// `priority: 20`) mounted inside `UiSlotIds.settingsIntegrations` allowing
/// users to connect, edit dual Web/VPN endpoints, test, reconnect, and
/// disconnect their Seerr server.
final class SeerrIntegrationSectionWidget extends ConsumerWidget {
  /// Creates a [SeerrIntegrationSectionWidget].
  const SeerrIntegrationSectionWidget({
    this.onNavigateToNetworkTab,
    this.onOpenCompanionOnboarding,
    this.showUnconfiguredCompanionBanner = true,
    super.key,
  });

  /// Optional callback jumping directly to Tab #1 (`Network & VPN`).
  final VoidCallback? onNavigateToNetworkTab;

  /// Optional callback opening the Phone Companion QR onboarding modal.
  final VoidCallback? onOpenCompanionOnboarding;

  /// Whether to show an inline TV unconfigured Phone Companion banner inside
  /// this card (disabled when `SettingsIntegrationsDetailView` already mounts
  /// the top Integrations banner).
  final bool showUnconfiguredCompanionBanner;

  Future<void> _confirmDisconnect(BuildContext context, WidgetRef ref) async {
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
      await ref.read(seerrConnectionProvider.notifier).disconnect();
    }
  }

  Future<void> _openEditEndpointsDialog(
    BuildContext context,
    WidgetRef ref,
    SeerrSessionCredentials credentials,
    List<IpCidrBlock> allowedIpBlocks,
  ) async {
    await ServerEndpointEditDialogWidget.show(
      context: context,
      initialWebServerUrl: credentials.serverUrl,
      initialVpnServerUrl: credentials.vpnServerUrl,
      initialUseSameUrlForVpn: credentials.useSameUrlForVpn,
      allowedIpBlocks: allowedIpBlocks,
      onSave: ref.read(seerrConnectionProvider.notifier).updateServerEndpoints,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final SeerrConnectionViewState connectionState = ref.watch(
      seerrConnectionProvider,
    );
    final SeerrConnectionNotifier connectionNotifier = ref.read(
      seerrConnectionProvider.notifier,
    );
    // WHY: Selecting strictly transport mode, VPN capability flag, and stored
    // profile prevents RX/TX byte-counter telemetry ticks from rebuilding the
    // Seerr form or summary card.
    final ({
      NetworkTransportMode effectiveMode,
      bool isWireguardCapabilityEnabled,
      WireguardTunnelProfile? storedProfile,
    })
    transportSummary = ref.watch(
      networkTransportProvider.select(
        (NetworkTransportViewState state) => (
          effectiveMode: state.effectiveMode,
          isWireguardCapabilityEnabled: state.isWireguardCapabilityEnabled,
          storedProfile: state.storedProfile,
        ),
      ),
    );
    final List<IpCidrBlock> allowedIpBlocks =
        transportSummary.storedProfile?.parsedAllowedIpBlocks ??
        const <IpCidrBlock>[];
    final OpenfinAppPlatform activePlatform = ref.watch(
      openfinAppPlatformProvider,
    );
    final bool isPhoneCompanionEnabled = ref.watch(
      featureFlagsProvider.select(
        (FeatureFlagsViewState flagsState) => flagsState.isEffectiveEnabled(
          FeatureFlagIds.capabilityOnboardingPhoneCompanion,
        ),
      ),
    );
    final bool isTvPlatform = activePlatform == OpenfinAppPlatform.tv;
    final SeerrStatusBadgeDescriptor badgeDescriptor =
        SeerrStatusBadgeResolver.resolve(
          status: connectionState.status,
          localizations: localizations,
        );

    final bool shouldShowSummary =
        connectionState.credentials != null &&
        (connectionState.status == SeerrConnectionStatus.connected ||
            connectionState.status == SeerrConnectionStatus.offline ||
            connectionState.status == SeerrConnectionStatus.connecting);
    final bool isMissingActiveModeUrl = connectionState
        .isMissingServerUrlForMode(transportSummary.effectiveMode);

    return GlassCardWidget(
      key: const ValueKey<String>('seerr_integration_section_card'),
      padding: const EdgeInsets.all(OpenfinSpacing.large),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GlassSectionHeaderWidget(
            title: localizations.seerrIntegrationTitle,
            subtitle: localizations.seerrIntegrationSubtitle,
            trailing: GlassStatusBadgeWidget(
              key: const ValueKey<String>('seerr_status_badge'),
              label: badgeDescriptor.label,
              tone: badgeDescriptor.tone,
              icon: badgeDescriptor.icon,
            ),
          ),
          if (transportSummary.isWireguardCapabilityEnabled) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            IntegrationActiveTransportBannerWidget(
              key: const ValueKey<String>('seerr_active_transport_banner'),
              onNavigateToNetworkTab: onNavigateToNetworkTab,
            ),
          ],
          if (isMissingActiveModeUrl &&
              connectionState.credentials != null) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            GlassNoticeBannerWidget(
              key: const ValueKey<String>('seerr_missing_mode_url_banner'),
              icon: Icons.edit_location_alt_outlined,
              tone: GlassStatusTone.warning,
              title: transportSummary.effectiveMode == NetworkTransportMode.web
                  ? localizations.serverMissingWebUrlBannerTitle
                  : localizations.serverMissingVpnUrlBannerTitle,
              message:
                  transportSummary.effectiveMode == NetworkTransportMode.web
                  ? localizations.serverMissingWebUrlBannerMessage
                  : localizations.serverMissingVpnUrlBannerMessage,
              dismissLabel: localizations.serverActionEditEndpoints,
              onDismiss: connectionState.isActionInFlight
                  ? null
                  : () => _openEditEndpointsDialog(
                      context,
                      ref,
                      connectionState.credentials!,
                      allowedIpBlocks,
                    ),
            ),
          ] else if (connectionState.status ==
              SeerrConnectionStatus.sessionExpired) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            GlassNoticeBannerWidget(
              key: const ValueKey<String>('seerr_session_expired_banner'),
              icon: Icons.lock_clock_outlined,
              tone: GlassStatusTone.warning,
              title: localizations.seerrSessionExpiredBannerTitle,
              message: localizations.seerrSessionExpiredBannerMessage,
            ),
          ] else if (connectionState.status ==
                  SeerrConnectionStatus.vaultError &&
              connectionState.lastError != null) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            GlassNoticeBannerWidget(
              key: const ValueKey<String>('seerr_vault_error_banner'),
              icon: Icons.key_off_rounded,
              tone: GlassStatusTone.danger,
              title: localizations.seerrVaultErrorBannerTitle,
              message: SettingsErrorMessageResolver.resolve(
                localizations: localizations,
                error: connectionState.lastError!,
              ),
              dismissLabel: localizations.seerrVaultErrorRetryButton,
              onDismiss: connectionState.isActionInFlight
                  ? null
                  : connectionNotifier.restoreSession,
            ),
          ] else if (connectionState.lastError != null) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            GlassNoticeBannerWidget(
              key: const ValueKey<String>('seerr_error_banner'),
              icon: Icons.error_outline_rounded,
              tone: connectionState.status == SeerrConnectionStatus.offline
                  ? GlassStatusTone.warning
                  : GlassStatusTone.danger,
              title: localizations.errorBannerTitle,
              message: SettingsErrorMessageResolver.resolve(
                localizations: localizations,
                error: connectionState.lastError!,
              ),
              dismissLabel: localizations.errorBannerDismissButton,
              onDismiss: connectionNotifier.dismissError,
            ),
          ],
          const SizedBox(height: OpenfinSpacing.medium),
          if (shouldShowSummary)
            SeerrConnectedSummaryWidget(
              credentials: connectionState.credentials!,
              status: connectionState.status,
              activeTransportMode: transportSummary.effectiveMode,
              isVpnCapabilityEnabled:
                  transportSummary.isWireguardCapabilityEnabled,
              isActionInFlight: connectionState.isActionInFlight,
              serverStatus: connectionState.serverStatus,
              userProfile: connectionState.userProfile,
              onTestConnectionPressed: connectionNotifier.testConnection,
              onEditEndpointsPressed: () => _openEditEndpointsDialog(
                context,
                ref,
                connectionState.credentials!,
                allowedIpBlocks,
              ),
              onDisconnectConfirmed: connectionNotifier.disconnect,
            )
          else ...<Widget>[
            if (isTvPlatform &&
                showUnconfiguredCompanionBanner &&
                isPhoneCompanionEnabled) ...<Widget>[
              CompanionOnboardingBannerCardWidget(
                cardKey: const ValueKey<String>(
                  'seerr_unconfigured_companion_banner_card',
                ),
                onOpenPairingPressed: () {
                  if (onOpenCompanionOnboarding != null) {
                    onOpenCompanionOnboarding!();
                    return;
                  }
                  unawaited(
                    CompanionOnboardingDialogWidget.show(context: context),
                  );
                },
              ),
              const SizedBox(height: OpenfinSpacing.medium),
            ],
            SeerrConnectionFormWidget(
              isReconnectMode:
                  connectionState.status ==
                  SeerrConnectionStatus.sessionExpired,
              isSubmitting: connectionState.isActionInFlight,
              activeTransportMode: transportSummary.effectiveMode,
              isVpnCapabilityEnabled:
                  transportSummary.isWireguardCapabilityEnabled,
              allowedIpBlocks: allowedIpBlocks,
              initialCredentials: connectionState.credentials,
              stagedEndpoints: connectionState.stagedEndpoints,
              onSubmit: connectionNotifier.connect,
              onDisconnectPressed:
                  connectionState.status == SeerrConnectionStatus.sessionExpired
                  ? () => _confirmDisconnect(context, ref)
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}
