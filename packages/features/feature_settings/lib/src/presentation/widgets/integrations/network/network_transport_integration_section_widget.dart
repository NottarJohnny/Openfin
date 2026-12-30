import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../../l10n/generated/feature_settings_localizations.dart';
import '../../../../l10n/settings_error_message_resolver.dart';
import '../../../providers/feature_flags/feature_flags_notifier.dart';
import '../../../providers/feature_flags/openfin_app_platform_provider.dart';
import '../../../providers/integrations/network_transport_notifier.dart';
import '../../../providers/integrations/wireguard_profile_import_service_provider.dart';
import '../../../state/feature_flags_view_state.dart';
import '../../../state/network_transport_view_state.dart';
import '../../../state/wireguard_status_badge_descriptor.dart';
import '../../onboarding/companion_onboarding_dialog_widget.dart';
import 'wireguard_paste_config_dialog_widget.dart';
import 'wireguard_profile_form_widget.dart';
import 'wireguard_setup_methods_grid_widget.dart';
import 'wireguard_status_badge_resolver.dart';
import 'wireguard_tunnel_summary_widget.dart';

/// Level-2 modular Settings section (`section.settings.network_transport.enabled`,
/// `priority: 5`) mounted as **Tab #1: Network & VPN** inside
/// `UiSlotIds.settingsIntegrations`.
final class NetworkTransportIntegrationSectionWidget
    extends ConsumerStatefulWidget {
  /// Creates a [NetworkTransportIntegrationSectionWidget].
  const NetworkTransportIntegrationSectionWidget({
    this.onOpenCompanionOnboarding,
    super.key,
  });

  /// Optional callback opening the Phone Companion QR onboarding modal.
  final VoidCallback? onOpenCompanionOnboarding;

  @override
  ConsumerState<NetworkTransportIntegrationSectionWidget> createState() =>
      _NetworkTransportIntegrationSectionWidgetState();
}

final class _NetworkTransportIntegrationSectionWidgetState
    extends ConsumerState<NetworkTransportIntegrationSectionWidget> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(ref.read(networkTransportProvider.notifier).refreshTelemetry());
    });
  }

  Future<void> _openPasteDialog(BuildContext context) async {
    final NetworkTransportNotifier notifier = ref.read(
      networkTransportProvider.notifier,
    );
    await WireguardPasteConfigDialogWidget.show(
      context: context,
      onSubmit:
          ({
            required String rawConfigText,
            String? suggestedProfileName,
          }) async {
            final bool didSucceed = await notifier.importFromPastedConfig(
              rawConfigText: rawConfigText,
              suggestedProfileName: suggestedProfileName,
            );
            final OpenfinError? latestError = ref
                .read(networkTransportProvider)
                .lastError;
            return (didSucceed: didSucceed, error: latestError);
          },
    );
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    // WHY: Exclude live RX/TX byte counters and handshake timestamps from the
    // outer card selector so high-frequency telemetry updates only rebuild the
    // nested [WireguardTunnelSummaryWidget] consumer and never rebuild the form
    // or mode controls.
    final ({
      NetworkTransportMode effectiveMode,
      WireguardTunnelProfile? storedProfile,
      WireguardConnectionStatus status,
      String? profileName,
      bool isActionInFlight,
      bool isEditingProfile,
      bool isManualFormOpen,
      OpenfinError? lastError,
      bool isTunnelConnected,
    })
    transportState = ref.watch(
      networkTransportProvider.select(
        (NetworkTransportViewState state) => (
          effectiveMode: state.effectiveMode,
          storedProfile: state.storedProfile,
          status: state.telemetry.status,
          profileName:
              state.telemetry.profileName ?? state.storedProfile?.profileName,
          isActionInFlight: state.isActionInFlight,
          isEditingProfile: state.isEditingProfile,
          isManualFormOpen: state.isManualFormOpen,
          lastError: state.lastError,
          isTunnelConnected: state.isTunnelConnected,
        ),
      ),
    );
    final NetworkTransportNotifier transportNotifier = ref.read(
      networkTransportProvider.notifier,
    );
    final WireguardProfileImportService importService = ref.watch(
      wireguardProfileImportServiceProvider,
    );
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
    final WireguardStatusBadgeDescriptor badgeDescriptor =
        WireguardStatusBadgeResolver.resolveFromFields(
          effectiveMode: transportState.effectiveMode,
          status: transportState.status,
          profileName: transportState.profileName,
          localizations: localizations,
        );

    final bool isFormOpen =
        transportState.isManualFormOpen || transportState.isEditingProfile;

    return GlassCardWidget(
      key: const ValueKey<String>('network_transport_integration_section_card'),
      padding: const EdgeInsets.all(OpenfinSpacing.large),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GlassSectionHeaderWidget(
            title: localizations.networkTransportIntegrationTitle,
            subtitle: localizations.networkTransportIntegrationSubtitle,
            trailing: GlassStatusBadgeWidget(
              key: const ValueKey<String>('network_transport_status_badge'),
              label: badgeDescriptor.label,
              tone: badgeDescriptor.tone,
              icon: badgeDescriptor.icon,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.medium),
          Text(
            localizations.networkTransportModeLabel,
            style: textTheme.labelLarge?.copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: OpenfinSpacing.extraSmall),
          GlassSegmentedControlWidget<NetworkTransportMode>(
            key: const ValueKey<String>('network_transport_mode_selector'),
            selectedValue: transportState.effectiveMode,
            isPill: true,
            options: <GlassSegmentedOption<NetworkTransportMode>>[
              GlassSegmentedOption<NetworkTransportMode>(
                value: NetworkTransportMode.web,
                label: localizations.networkTransportModeWeb,
                icon: Icons.public_rounded,
                itemKey: const ValueKey<String>('network_transport_option_web'),
              ),
              GlassSegmentedOption<NetworkTransportMode>(
                value: NetworkTransportMode.vpn,
                label: localizations.networkTransportModeVpn,
                icon: Icons.vpn_lock_rounded,
                itemKey: const ValueKey<String>('network_transport_option_vpn'),
              ),
            ],
            onValueChanged: (NetworkTransportMode selectedMode) {
              if (transportState.isActionInFlight) {
                return;
              }
              unawaited(transportNotifier.selectTransportMode(selectedMode));
            },
          ),
          if (transportState.status == WireguardConnectionStatus.vaultError &&
              transportState.lastError != null) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            GlassNoticeBannerWidget(
              key: const ValueKey<String>('wireguard_vault_error_banner'),
              icon: Icons.key_off_rounded,
              tone: GlassStatusTone.danger,
              title: localizations.wireguardVaultErrorBannerTitle,
              message: SettingsErrorMessageResolver.resolve(
                localizations: localizations,
                error: transportState.lastError!,
              ),
              dismissLabel: localizations.wireguardVaultErrorRetryButton,
              onDismiss: transportState.isActionInFlight
                  ? null
                  : transportNotifier.hydrate,
            ),
          ] else if (transportState.lastError != null) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            GlassNoticeBannerWidget(
              key: const ValueKey<String>('wireguard_error_banner'),
              icon: Icons.error_outline_rounded,
              tone: GlassStatusTone.danger,
              title:
                  transportState.status ==
                      WireguardConnectionStatus.handshakeFailed
                  ? localizations.wireguardHandshakeTimeoutBannerTitle
                  : localizations.errorBannerTitle,
              message: SettingsErrorMessageResolver.resolve(
                localizations: localizations,
                error: transportState.lastError!,
              ),
              dismissLabel: localizations.errorBannerDismissButton,
              onDismiss: transportNotifier.dismissError,
            ),
          ],
          const SizedBox(height: OpenfinSpacing.medium),
          if (isFormOpen)
            WireguardProfileFormWidget(
              existingProfile: transportState.isEditingProfile
                  ? transportState.storedProfile
                  : null,
              isSubmitting: transportState.isActionInFlight,
              onSave: transportNotifier.saveManualOrEditedProfile,
              onCancel: transportNotifier.closeProfileForm,
            )
          else if (transportState.effectiveMode == NetworkTransportMode.web)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                GlassNoticeBannerWidget(
                  key: const ValueKey<String>('network_transport_web_banner'),
                  icon: Icons.public_rounded,
                  title: localizations.networkTransportWebModeCardTitle,
                  message: localizations.networkTransportWebModeCardDescription,
                ),
                if (transportState.storedProfile != null) ...<Widget>[
                  const SizedBox(height: OpenfinSpacing.medium),
                  Consumer(
                    builder:
                        (
                          BuildContext summaryContext,
                          WidgetRef summaryRef,
                          Widget? child,
                        ) {
                          final WireguardTunnelTelemetry liveTelemetry =
                              summaryRef.watch(
                                networkTransportProvider.select(
                                  (NetworkTransportViewState state) =>
                                      state.telemetry,
                                ),
                              );
                          return WireguardTunnelSummaryWidget(
                            profile: transportState.storedProfile!,
                            telemetry: liveTelemetry,
                            effectiveMode: transportState.effectiveMode,
                            isActionInFlight: transportState.isActionInFlight,
                            onConnectOrReconnectPressed: () => unawaited(
                              transportNotifier.connectOrReconnect(),
                            ),
                            onDisconnectPressed: () =>
                                unawaited(transportNotifier.disconnect()),
                            onEditProfilePressed:
                                transportNotifier.openEditProfileForm,
                            onSwitchToWebPressed: () => unawaited(
                              transportNotifier.selectTransportMode(
                                NetworkTransportMode.web,
                              ),
                            ),
                            onDeleteProfileConfirmed: () =>
                                unawaited(transportNotifier.deleteProfile()),
                          );
                        },
                  ),
                ],
              ],
            )
          else if (transportState.storedProfile != null)
            Consumer(
              builder:
                  (
                    BuildContext summaryContext,
                    WidgetRef summaryRef,
                    Widget? child,
                  ) {
                    final WireguardTunnelTelemetry liveTelemetry = summaryRef
                        .watch(
                          networkTransportProvider.select(
                            (NetworkTransportViewState state) =>
                                state.telemetry,
                          ),
                        );
                    return WireguardTunnelSummaryWidget(
                      profile: transportState.storedProfile!,
                      telemetry: liveTelemetry,
                      effectiveMode: transportState.effectiveMode,
                      isActionInFlight: transportState.isActionInFlight,
                      onConnectOrReconnectPressed: () => unawaited(
                        transportNotifier.connectOrReconnect(
                          isReconnect: transportState.isTunnelConnected,
                        ),
                      ),
                      onDisconnectPressed: () =>
                          unawaited(transportNotifier.disconnect()),
                      onEditProfilePressed:
                          transportNotifier.openEditProfileForm,
                      onSwitchToWebPressed: () => unawaited(
                        transportNotifier.selectTransportMode(
                          NetworkTransportMode.web,
                        ),
                      ),
                      onDeleteProfileConfirmed: () =>
                          unawaited(transportNotifier.deleteProfile()),
                    );
                  },
            )
          else
            WireguardSetupMethodsGridWidget(
              supportedImportMethods: importService.supportedImportMethods,
              canScanQrCode: importService.canScanQrCode,
              isTvPlatform: activePlatform == OpenfinAppPlatform.tv,
              isActionInFlight: transportState.isActionInFlight,
              onImportFilePressed: () =>
                  unawaited(transportNotifier.importFromConfigFile()),
              onPasteConfigPressed: () => _openPasteDialog(context),
              onScanQrPressed: () =>
                  unawaited(transportNotifier.importFromQrCode()),
              onManualEntryPressed: transportNotifier.openManualForm,
              additionalMethodTiles: isPhoneCompanionEnabled
                  ? <Widget>[
                      GlassActionTileWidget(
                        key: const ValueKey<String>(
                          'wireguard_setup_phone_companion_tile',
                        ),
                        icon: Icons.qr_code_2_rounded,
                        title:
                            localizations.companionOnboardingWireguardTileTitle,
                        subtitle: localizations
                            .companionOnboardingWireguardTileSubtitle,
                        onTap: transportState.isActionInFlight
                            ? null
                            : () {
                                if (widget.onOpenCompanionOnboarding != null) {
                                  widget.onOpenCompanionOnboarding!();
                                  return;
                                }
                                unawaited(
                                  CompanionOnboardingDialogWidget.show(
                                    context: context,
                                  ),
                                );
                              },
                      ),
                    ]
                  : const <Widget>[],
            ),
        ],
      ),
    );
  }
}
