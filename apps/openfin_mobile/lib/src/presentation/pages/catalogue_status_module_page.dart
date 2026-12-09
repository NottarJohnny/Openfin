import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../l10n/openfin_error_message_resolver.dart';

/// Reactive Level-1 `Catalogue` module page observing [seerrConnectionProvider]
/// and rendering the live Seerr integration status (`unconfigured`,
/// `connecting`, `sessionExpired`, `offline`, `vaultError`, or `connected`).
///
/// Uses [GlassIntegrationStatusPanelWidget] inside a floating Glass pane with
/// full Floating Glass Dock bottom inset clearance and direct deep-links to
/// `/settings/integrations`.
final class CatalogueStatusModulePage extends ConsumerWidget {
  /// Creates a [CatalogueStatusModulePage].
  const CatalogueStatusModulePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final SeerrConnectionViewState connectionState = ref.watch(
      seerrConnectionProvider,
    );
    final SeerrConnectionNotifier connectionNotifier = ref.read(
      seerrConnectionProvider.notifier,
    );
    final double bottomDockInset = context.openfinDockBottomInset;
    final String integrationName = localizations.integrationNameSeerr;
    final String moduleName = localizations.dockDestinationCatalogue;
    final SeerrSessionCredentials? credentials = connectionState.credentials;
    final String? resolvedErrorMessage = connectionState.lastError != null
        ? OpenfinErrorMessageResolver.resolve(
            localizations: localizations,
            error: connectionState.lastError!,
          )
        : null;

    final List<Widget> metadataRows = <Widget>[
      if (credentials != null &&
          connectionState.status ==
              SeerrConnectionStatus.connected) ...<Widget>[
        GlassKeyValueRowWidget(
          icon: Icons.language_rounded,
          label: localizations.catalogueMetadataServerLabel,
          value: credentials.serverUrl,
        ),
        GlassKeyValueRowWidget(
          icon: Icons.person_outline_rounded,
          label: localizations.catalogueMetadataUserLabel,
          value: connectionState.userProfile?.username ?? credentials.username,
        ),
        if (connectionState.serverStatus != null)
          GlassKeyValueRowWidget(
            icon: Icons.tag_rounded,
            label: localizations.catalogueMetadataVersionLabel,
            value: connectionState.serverStatus!.version,
          ),
      ],
    ];

    void openIntegrationsSettings() {
      context.go(OpenfinRoutePaths.settingsIntegrations);
    }

    final ({
      Key panelKey,
      IconData icon,
      GlassStatusTone tone,
      String? badgeLabel,
      IconData? badgeIcon,
      String title,
      String message,
      bool isLoading,
      String? primaryActionLabel,
      IconData? primaryActionIcon,
      VoidCallback? onPrimaryAction,
      String? secondaryActionLabel,
      IconData? secondaryActionIcon,
      VoidCallback? onSecondaryAction,
    })
    panelConfig = switch (connectionState.status) {
      SeerrConnectionStatus.unconfigured => (
        panelKey: const ValueKey<String>('unconfigured_module_catalogue'),
        icon: Icons.explore_outlined,
        tone: GlassStatusTone.primary,
        badgeLabel: null,
        badgeIcon: null,
        title: localizations.unconfiguredServerTitle(integrationName),
        message: localizations.unconfiguredServerMessage(
          moduleName,
          integrationName,
        ),
        isLoading: false,
        primaryActionLabel: localizations.unconfiguredServerActionButton,
        primaryActionIcon: null,
        onPrimaryAction: openIntegrationsSettings,
        secondaryActionLabel: null,
        secondaryActionIcon: null,
        onSecondaryAction: null,
      ),
      SeerrConnectionStatus.connecting => (
        panelKey: const ValueKey<String>('catalogue_status_connecting'),
        icon: Icons.sync_rounded,
        tone: GlassStatusTone.info,
        badgeLabel: localizations.catalogueConnectingBadge,
        badgeIcon: Icons.sync_rounded,
        title: localizations.catalogueConnectingTitle,
        message: localizations.catalogueConnectingMessage,
        isLoading: true,
        primaryActionLabel: null,
        primaryActionIcon: null,
        onPrimaryAction: null,
        secondaryActionLabel: null,
        secondaryActionIcon: null,
        onSecondaryAction: null,
      ),
      SeerrConnectionStatus.connected => (
        panelKey: const ValueKey<String>('catalogue_status_connected'),
        icon: Icons.explore_rounded,
        tone: GlassStatusTone.positive,
        badgeLabel: localizations.catalogueConnectedBadge,
        badgeIcon: Icons.check_circle_outline_rounded,
        title: localizations.catalogueConnectedTitle,
        message: localizations.catalogueConnectedMessage,
        isLoading: false,
        primaryActionLabel: null,
        primaryActionIcon: null,
        onPrimaryAction: null,
        secondaryActionLabel: localizations.catalogueConnectedManageAction,
        secondaryActionIcon: Icons.settings_outlined,
        onSecondaryAction: openIntegrationsSettings,
      ),
      SeerrConnectionStatus.sessionExpired => (
        panelKey: const ValueKey<String>('catalogue_status_session_expired'),
        icon: Icons.lock_clock_outlined,
        tone: GlassStatusTone.warning,
        badgeLabel: localizations.catalogueSessionExpiredBadge,
        badgeIcon: Icons.lock_clock_outlined,
        title: localizations.catalogueSessionExpiredTitle,
        message: localizations.catalogueSessionExpiredMessage,
        isLoading: false,
        primaryActionLabel: localizations.catalogueSessionExpiredAction,
        primaryActionIcon: Icons.login_rounded,
        onPrimaryAction: openIntegrationsSettings,
        secondaryActionLabel: null,
        secondaryActionIcon: null,
        onSecondaryAction: null,
      ),
      SeerrConnectionStatus.offline => (
        panelKey: const ValueKey<String>('catalogue_status_offline'),
        icon: Icons.cloud_off_rounded,
        tone: GlassStatusTone.warning,
        badgeLabel: localizations.catalogueOfflineBadge,
        badgeIcon: Icons.cloud_off_rounded,
        title: localizations.catalogueOfflineTitle,
        message: credentials != null
            ? localizations.catalogueOfflineMessage(credentials.serverUrl)
            : (resolvedErrorMessage ??
                  localizations.errorSeerrServerUnreachable),
        isLoading: connectionState.isActionInFlight,
        primaryActionLabel: localizations.catalogueOfflineRetryAction,
        primaryActionIcon: Icons.refresh_rounded,
        onPrimaryAction: connectionState.isActionInFlight
            ? null
            : connectionNotifier.testConnection,
        secondaryActionLabel: localizations.catalogueOpenSettingsAction,
        secondaryActionIcon: Icons.settings_outlined,
        onSecondaryAction: openIntegrationsSettings,
      ),
      SeerrConnectionStatus.vaultError => (
        panelKey: const ValueKey<String>('catalogue_status_vault_error'),
        icon: Icons.key_off_rounded,
        tone: GlassStatusTone.danger,
        badgeLabel: localizations.catalogueVaultErrorBadge,
        badgeIcon: Icons.key_off_rounded,
        title: localizations.catalogueVaultErrorTitle,
        message:
            resolvedErrorMessage ?? localizations.errorSecureStorageReadFailed,
        isLoading: connectionState.isActionInFlight,
        primaryActionLabel: localizations.catalogueOfflineRetryAction,
        primaryActionIcon: Icons.refresh_rounded,
        onPrimaryAction: connectionState.isActionInFlight
            ? null
            : connectionNotifier.restoreSession,
        secondaryActionLabel: localizations.catalogueOpenSettingsAction,
        secondaryActionIcon: Icons.settings_outlined,
        onSecondaryAction: openIntegrationsSettings,
      ),
    };

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          OpenfinSpacing.medium,
          OpenfinSpacing.medium,
          OpenfinSpacing.medium,
          OpenfinSpacing.medium + bottomDockInset,
        ),
        child: GlassSurfaceWidget(
          borderRadius: OpenfinRadius.pane,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(OpenfinSpacing.medium),
              child: GlassIntegrationStatusPanelWidget(
                key: panelConfig.panelKey,
                icon: panelConfig.icon,
                statusTone: panelConfig.tone,
                badgeLabel: panelConfig.badgeLabel,
                badgeIcon: panelConfig.badgeIcon,
                title: panelConfig.title,
                message: panelConfig.message,
                metadataRows: metadataRows,
                isLoading: panelConfig.isLoading,
                primaryActionLabel: panelConfig.primaryActionLabel,
                primaryActionIcon: panelConfig.primaryActionIcon,
                onPrimaryActionPressed: panelConfig.onPrimaryAction,
                secondaryActionLabel: panelConfig.secondaryActionLabel,
                secondaryActionIcon: panelConfig.secondaryActionIcon,
                onSecondaryActionPressed: panelConfig.onSecondaryAction,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
