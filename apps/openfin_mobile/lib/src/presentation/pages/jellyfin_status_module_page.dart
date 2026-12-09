import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../l10n/openfin_error_message_resolver.dart';
import '../../module/mobile_dock_icon_resolver.dart';

/// Reactive Level-1 Jellyfin module page shared by both `Movies`
/// ([ModuleIds.movies]) and `Series` ([ModuleIds.series]), observing
/// [jellyfinConnectionProvider] and rendering the live Jellyfin integration
/// status (`unconfigured`, `connecting`, `sessionExpired`, `offline`,
/// `vaultError`, or `connected`).
///
/// Uses [GlassIntegrationStatusPanelWidget] inside a full-bleed
/// [GlassSinglePaneScaffold] that extends behind `FloatingGlassDockWidget`
/// while reserving dock clearance internally, with direct deep-links to
/// `/settings/integrations`.
final class JellyfinStatusModulePage extends ConsumerWidget {
  /// Creates a [JellyfinStatusModulePage] bound to [moduleId]
  /// ([ModuleIds.movies] or [ModuleIds.series]).
  const JellyfinStatusModulePage({required this.moduleId, super.key});

  /// Active Jellyfin module identifier (`ModuleIds.movies` or
  /// `ModuleIds.series`).
  final String moduleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final JellyfinConnectionViewState connectionState = ref.watch(
      jellyfinConnectionProvider,
    );
    final JellyfinConnectionNotifier connectionNotifier = ref.read(
      jellyfinConnectionProvider.notifier,
    );
    final String integrationName = localizations.integrationNameJellyfin;
    final String moduleName = MobileDockIconResolver.resolveModuleName(
      moduleId: moduleId,
      localizations: localizations,
    );
    final IconData moduleIcon = moduleId == ModuleIds.series
        ? Icons.live_tv_outlined
        : Icons.movie_outlined;
    final IconData connectedModuleIcon = moduleId == ModuleIds.series
        ? Icons.live_tv_rounded
        : Icons.movie_rounded;
    final JellyfinSessionCredentials? credentials = connectionState.credentials;
    final String? resolvedErrorMessage = connectionState.lastError != null
        ? OpenfinErrorMessageResolver.resolve(
            localizations: localizations,
            error: connectionState.lastError!,
          )
        : null;

    final List<Widget> metadataRows = <Widget>[
      if (credentials != null &&
          connectionState.status ==
              JellyfinConnectionStatus.connected) ...<Widget>[
        if (connectionState.serverInfo != null)
          GlassKeyValueRowWidget(
            icon: Icons.dns_outlined,
            label: localizations.jellyfinMetadataServerNameLabel,
            value: connectionState.serverInfo!.serverName,
          ),
        GlassKeyValueRowWidget(
          icon: Icons.language_rounded,
          label: localizations.jellyfinMetadataServerUrlLabel,
          value: credentials.serverUrl,
        ),
        GlassKeyValueRowWidget(
          icon: Icons.person_outline_rounded,
          label: localizations.jellyfinMetadataUserLabel,
          value: connectionState.userProfile?.username ?? credentials.username,
        ),
        if (connectionState.serverInfo != null)
          GlassKeyValueRowWidget(
            icon: Icons.tag_rounded,
            label: localizations.jellyfinMetadataVersionLabel,
            value: connectionState.serverInfo!.version,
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
      JellyfinConnectionStatus.unconfigured => (
        panelKey: ValueKey<String>('unconfigured_module_$moduleId'),
        icon: moduleIcon,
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
      JellyfinConnectionStatus.connecting => (
        panelKey: ValueKey<String>('jellyfin_status_${moduleId}_connecting'),
        icon: Icons.sync_rounded,
        tone: GlassStatusTone.info,
        badgeLabel: localizations.jellyfinConnectingBadge,
        badgeIcon: Icons.sync_rounded,
        title: localizations.jellyfinConnectingTitle,
        message: localizations.jellyfinConnectingMessage,
        isLoading: true,
        primaryActionLabel: null,
        primaryActionIcon: null,
        onPrimaryAction: null,
        secondaryActionLabel: null,
        secondaryActionIcon: null,
        onSecondaryAction: null,
      ),
      JellyfinConnectionStatus.connected => (
        panelKey: ValueKey<String>('jellyfin_status_${moduleId}_connected'),
        icon: connectedModuleIcon,
        tone: GlassStatusTone.positive,
        badgeLabel: localizations.jellyfinConnectedBadge,
        badgeIcon: Icons.check_circle_outline_rounded,
        title: localizations.jellyfinConnectedTitle,
        message: localizations.jellyfinConnectedMessage(moduleName),
        isLoading: false,
        primaryActionLabel: null,
        primaryActionIcon: null,
        onPrimaryAction: null,
        secondaryActionLabel: localizations.jellyfinConnectedManageAction,
        secondaryActionIcon: Icons.settings_outlined,
        onSecondaryAction: openIntegrationsSettings,
      ),
      JellyfinConnectionStatus.sessionExpired => (
        panelKey: ValueKey<String>(
          'jellyfin_status_${moduleId}_session_expired',
        ),
        icon: Icons.lock_clock_outlined,
        tone: GlassStatusTone.warning,
        badgeLabel: localizations.jellyfinSessionExpiredBadge,
        badgeIcon: Icons.lock_clock_outlined,
        title: localizations.jellyfinSessionExpiredTitle,
        message: localizations.jellyfinSessionExpiredMessage(moduleName),
        isLoading: false,
        primaryActionLabel: localizations.jellyfinSessionExpiredAction,
        primaryActionIcon: Icons.login_rounded,
        onPrimaryAction: openIntegrationsSettings,
        secondaryActionLabel: null,
        secondaryActionIcon: null,
        onSecondaryAction: null,
      ),
      JellyfinConnectionStatus.offline => (
        panelKey: ValueKey<String>('jellyfin_status_${moduleId}_offline'),
        icon: Icons.cloud_off_rounded,
        tone: GlassStatusTone.warning,
        badgeLabel: localizations.jellyfinOfflineBadge,
        badgeIcon: Icons.cloud_off_rounded,
        title: localizations.jellyfinOfflineTitle,
        message: credentials != null
            ? localizations.jellyfinOfflineMessage(credentials.serverUrl)
            : (resolvedErrorMessage ??
                  localizations.errorJellyfinServerUnreachable),
        isLoading: connectionState.isActionInFlight,
        primaryActionLabel: localizations.jellyfinOfflineRetryAction,
        primaryActionIcon: Icons.refresh_rounded,
        onPrimaryAction: connectionState.isActionInFlight
            ? null
            : connectionNotifier.testConnection,
        secondaryActionLabel: localizations.jellyfinOpenSettingsAction,
        secondaryActionIcon: Icons.settings_outlined,
        onSecondaryAction: openIntegrationsSettings,
      ),
      JellyfinConnectionStatus.vaultError => (
        panelKey: ValueKey<String>('jellyfin_status_${moduleId}_vault_error'),
        icon: Icons.key_off_rounded,
        tone: GlassStatusTone.danger,
        badgeLabel: localizations.jellyfinVaultErrorBadge,
        badgeIcon: Icons.key_off_rounded,
        title: localizations.jellyfinVaultErrorTitle,
        message:
            resolvedErrorMessage ?? localizations.errorSecureStorageReadFailed,
        isLoading: connectionState.isActionInFlight,
        primaryActionLabel: localizations.jellyfinOfflineRetryAction,
        primaryActionIcon: Icons.refresh_rounded,
        onPrimaryAction: connectionState.isActionInFlight
            ? null
            : connectionNotifier.restoreSession,
        secondaryActionLabel: localizations.jellyfinOpenSettingsAction,
        secondaryActionIcon: Icons.settings_outlined,
        onSecondaryAction: openIntegrationsSettings,
      ),
    };

    return GlassSinglePaneScaffold(
      centerContent: true,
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
    );
  }
}
