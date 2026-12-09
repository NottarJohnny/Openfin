import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../l10n/settings_error_message_resolver.dart';
import '../../providers/integrations/jellyfin_connection_notifier.dart';
import '../../state/jellyfin_connection_view_state.dart';
import '../../state/jellyfin_status_badge_descriptor.dart';
import 'jellyfin_connected_summary_widget.dart';
import 'jellyfin_connection_form_widget.dart';
import 'jellyfin_status_badge_resolver.dart';

/// Level-2 modular Settings section (`settings.integration.jellyfin`) mounted
/// inside `UiSlotIds.settingsIntegrations` allowing users to connect, test,
/// reconnect, and disconnect their Jellyfin server.
final class JellyfinIntegrationSectionWidget extends ConsumerWidget {
  /// Creates a [JellyfinIntegrationSectionWidget].
  const JellyfinIntegrationSectionWidget({super.key});

  Future<void> _confirmDisconnect(BuildContext context, WidgetRef ref) async {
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
      await ref.read(jellyfinConnectionProvider.notifier).disconnect();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final JellyfinConnectionViewState connectionState = ref.watch(
      jellyfinConnectionProvider,
    );
    final JellyfinConnectionNotifier connectionNotifier = ref.read(
      jellyfinConnectionProvider.notifier,
    );
    final JellyfinStatusBadgeDescriptor badgeDescriptor =
        JellyfinStatusBadgeResolver.resolve(
          status: connectionState.status,
          localizations: localizations,
        );

    final bool shouldShowSummary =
        connectionState.credentials != null &&
        (connectionState.status == JellyfinConnectionStatus.connected ||
            connectionState.status == JellyfinConnectionStatus.offline ||
            connectionState.status == JellyfinConnectionStatus.connecting);

    return GlassCardWidget(
      key: const ValueKey<String>('jellyfin_integration_section_card'),
      padding: const EdgeInsets.all(OpenfinSpacing.large),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GlassSectionHeaderWidget(
            title: localizations.jellyfinIntegrationTitle,
            subtitle: localizations.jellyfinIntegrationSubtitle,
            trailing: GlassStatusBadgeWidget(
              key: const ValueKey<String>('jellyfin_status_badge'),
              label: badgeDescriptor.label,
              tone: badgeDescriptor.tone,
              icon: badgeDescriptor.icon,
            ),
          ),
          if (connectionState.status ==
              JellyfinConnectionStatus.sessionExpired) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            GlassNoticeBannerWidget(
              key: const ValueKey<String>('jellyfin_session_expired_banner'),
              icon: Icons.lock_clock_outlined,
              tone: GlassStatusTone.warning,
              title: localizations.jellyfinSessionExpiredBannerTitle,
              message: localizations.jellyfinSessionExpiredBannerMessage,
            ),
          ] else if (connectionState.status ==
                  JellyfinConnectionStatus.vaultError &&
              connectionState.lastError != null) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            GlassNoticeBannerWidget(
              key: const ValueKey<String>('jellyfin_vault_error_banner'),
              icon: Icons.key_off_rounded,
              tone: GlassStatusTone.danger,
              title: localizations.jellyfinVaultErrorBannerTitle,
              message: SettingsErrorMessageResolver.resolve(
                localizations: localizations,
                error: connectionState.lastError!,
              ),
              dismissLabel: localizations.jellyfinVaultErrorRetryButton,
              onDismiss: connectionState.isActionInFlight
                  ? null
                  : connectionNotifier.restoreSession,
            ),
          ] else if (connectionState.lastError != null) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            GlassNoticeBannerWidget(
              key: const ValueKey<String>('jellyfin_error_banner'),
              icon: Icons.error_outline_rounded,
              tone: connectionState.status == JellyfinConnectionStatus.offline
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
            JellyfinConnectedSummaryWidget(
              credentials: connectionState.credentials!,
              status: connectionState.status,
              isActionInFlight: connectionState.isActionInFlight,
              serverInfo: connectionState.serverInfo,
              userProfile: connectionState.userProfile,
              onTestConnectionPressed: connectionNotifier.testConnection,
              onDisconnectConfirmed: connectionNotifier.disconnect,
            )
          else
            JellyfinConnectionFormWidget(
              isReconnectMode:
                  connectionState.status ==
                  JellyfinConnectionStatus.sessionExpired,
              isSubmitting: connectionState.isActionInFlight,
              initialCredentials: connectionState.credentials,
              onSubmit: connectionNotifier.connect,
              onDisconnectPressed:
                  connectionState.status ==
                          JellyfinConnectionStatus.sessionExpired ||
                      connectionState.status ==
                          JellyfinConnectionStatus.vaultError
                  ? () => _confirmDisconnect(context, ref)
                  : null,
            ),
        ],
      ),
    );
  }
}
