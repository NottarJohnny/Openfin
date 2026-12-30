import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/models/staged_server_endpoints.dart';
import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../module/settings_module_manifest.dart';
import '../../providers/feature_flags/feature_flags_notifier.dart';
import '../../providers/feature_flags/openfin_app_platform_provider.dart';
import '../../providers/feature_flags/settings_slot_entries_provider.dart';
import '../../providers/integrations/jellyfin_connection_notifier.dart';
import '../../state/feature_flags_view_state.dart';
import '../../state/jellyfin_connection_view_state.dart';
import '../onboarding/companion_onboarding_banner_card_widget.dart';
import '../onboarding/companion_onboarding_dialog_widget.dart';
import '../onboarding/jellyfin_quick_connect_dialog_widget.dart';
import 'jellyfin_integration_section_widget.dart';
import 'network/network_transport_integration_section_widget.dart';
import 'seerr_integration_section_widget.dart';

/// Settings Detail view for **Integrations** organizing enabled transport and
/// server connectors (**Network & VPN** at `priority: 5`, **Jellyfin** at
/// `priority: 10`, **Seerr** at `priority: 20`, and any external
/// `settings.integrations` slot entries) into dynamic Glass pill tabs.
///
/// - Honors optional [initialIntegrationTab] deep links (for example
///   `?tab=network`).
/// - Wraps every rendered tab entry inside [ModuleErrorBoundaryWidget] so any
///   failure inside `Network & VPN` never affects `Jellyfin` or `Seerr`.
/// - Falls back gracefully to the first remaining enabled tab when the active
///   section's feature flag is toggled `OFF` live.
final class SettingsIntegrationsDetailView extends ConsumerStatefulWidget {
  /// Creates a [SettingsIntegrationsDetailView].
  const SettingsIntegrationsDetailView({this.initialIntegrationTab, super.key});

  /// Optional deep-linked sub-tab identifier (`'network'`, `'jellyfin'`,
  /// `'seerr'`, or an explicit section ID).
  final String? initialIntegrationTab;

  @override
  ConsumerState<SettingsIntegrationsDetailView> createState() =>
      _SettingsIntegrationsDetailViewState();
}

final class _SettingsIntegrationsDetailViewState
    extends ConsumerState<SettingsIntegrationsDetailView> {
  String? _selectedEntryId;

  @override
  void initState() {
    super.initState();
    _selectedEntryId = _resolveInitialEntryId(widget.initialIntegrationTab);
  }

  @override
  void didUpdateWidget(covariant SettingsIntegrationsDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialIntegrationTab != oldWidget.initialIntegrationTab) {
      final String? deepLinkedEntryId = _resolveInitialEntryId(
        widget.initialIntegrationTab,
      );
      if (deepLinkedEntryId != null && deepLinkedEntryId != _selectedEntryId) {
        setState(() {
          _selectedEntryId = deepLinkedEntryId;
        });
      }
    }
  }

  static String? _resolveInitialEntryId(String? rawTabParam) {
    if (rawTabParam == null) {
      return null;
    }
    final String normalized = rawTabParam.trim().toLowerCase();
    if (normalized.isEmpty) {
      return null;
    }
    return switch (normalized) {
      OpenfinRoutePaths.settingsIntegrationsNetworkTabValue ||
      SettingsModuleManifest.networkTransportIntegrationSectionId =>
        SettingsModuleManifest.networkTransportIntegrationSectionId,
      'jellyfin' || SettingsModuleManifest.jellyfinIntegrationSectionId =>
        SettingsModuleManifest.jellyfinIntegrationSectionId,
      'seerr' || SettingsModuleManifest.seerrIntegrationSectionId =>
        SettingsModuleManifest.seerrIntegrationSectionId,
      _ => rawTabParam.trim(),
    };
  }

  void _selectEntry(String targetEntryId) {
    if (_selectedEntryId == targetEntryId) {
      return;
    }
    setState(() {
      _selectedEntryId = targetEntryId;
    });
  }

  void _openCompanionOnboarding(BuildContext context) {
    unawaited(
      CompanionOnboardingDialogWidget.show(
        context: context,
        onContinueWithQuickConnect: () => _handleQuickConnectHandoff(context),
      ),
    );
  }

  void _handleQuickConnectHandoff(BuildContext context) {
    if (!mounted) {
      return;
    }
    _selectEntry(SettingsModuleManifest.jellyfinIntegrationSectionId);
    final JellyfinConnectionViewState jellyfinState = ref.read(
      jellyfinConnectionProvider,
    );
    final StagedServerEndpoints? stagedEndpoints =
        jellyfinState.stagedEndpoints;
    final String rawWebUrl =
        stagedEndpoints?.webServerUrl ??
        jellyfinState.credentials?.serverUrl ??
        '';
    final String? rawVpnUrl =
        stagedEndpoints?.vpnServerUrl ??
        jellyfinState.credentials?.vpnServerUrl;
    final bool useSameUrlForVpn =
        stagedEndpoints?.useSameUrlForVpn ??
        jellyfinState.credentials?.useSameUrlForVpn ??
        true;

    unawaited(
      JellyfinQuickConnectDialogWidget.show(
        context: context,
        rawWebServerUrl: rawWebUrl,
        rawVpnServerUrl: rawVpnUrl,
        useSameUrlForVpn: useSameUrlForVpn,
        onOpenNetworkSettings: () => _selectEntry(
          SettingsModuleManifest.networkTransportIntegrationSectionId,
        ),
      ),
    );
  }

  IconData _resolveTabIcon(String entryId) {
    return switch (entryId) {
      SettingsModuleManifest.networkTransportIntegrationSectionId =>
        Icons.vpn_lock_outlined,
      SettingsModuleManifest.jellyfinIntegrationSectionId =>
        Icons.play_circle_outline_rounded,
      SettingsModuleManifest.seerrIntegrationSectionId =>
        Icons.travel_explore_outlined,
      _ => Icons.dns_outlined,
    };
  }

  IconData _resolveSelectedTabIcon(String entryId) {
    return switch (entryId) {
      SettingsModuleManifest.networkTransportIntegrationSectionId =>
        Icons.vpn_lock_rounded,
      SettingsModuleManifest.jellyfinIntegrationSectionId =>
        Icons.play_circle_rounded,
      SettingsModuleManifest.seerrIntegrationSectionId =>
        Icons.travel_explore_rounded,
      _ => Icons.dns_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ({
      bool isNetworkEnabled,
      bool isJellyfinEnabled,
      bool isSeerrEnabled,
      bool isPhoneCompanionEnabled,
    })
    integrationFlags = ref.watch(
      featureFlagsProvider.select(
        (FeatureFlagsViewState flagsState) => (
          isNetworkEnabled: flagsState.isEffectiveEnabled(
            FeatureFlagIds.sectionSettingsNetworkTransportEnabled,
          ),
          isJellyfinEnabled: flagsState.isEffectiveEnabled(
            FeatureFlagIds.settingsIntegrationJellyfin,
          ),
          isSeerrEnabled: flagsState.isEffectiveEnabled(
            FeatureFlagIds.settingsIntegrationSeerr,
          ),
          isPhoneCompanionEnabled: flagsState.isEffectiveEnabled(
            FeatureFlagIds.capabilityOnboardingPhoneCompanion,
          ),
        ),
      ),
    );
    final OpenfinAppPlatform activePlatform = ref.watch(
      openfinAppPlatformProvider,
    );
    final List<GlassSlotEntry> externalEntries = ref.watch(
      settingsSlotEntriesProvider(UiSlotIds.settingsIntegrations),
    );
    final double bottomDockInset = context.openfinDockBottomInset;

    final List<GlassSlotEntry> activeEntries =
        <GlassSlotEntry>[
          if (integrationFlags.isNetworkEnabled)
            GlassSlotEntry(
              id: SettingsModuleManifest.networkTransportIntegrationSectionId,
              title: localizations.networkTransportIntegrationTitle,
              priority: 5,
              builder: (BuildContext sectionContext) =>
                  NetworkTransportIntegrationSectionWidget(
                    onOpenCompanionOnboarding:
                        integrationFlags.isPhoneCompanionEnabled
                        ? () => _openCompanionOnboarding(context)
                        : null,
                  ),
            ),
          if (integrationFlags.isJellyfinEnabled)
            GlassSlotEntry(
              id: SettingsModuleManifest.jellyfinIntegrationSectionId,
              title: localizations.jellyfinIntegrationTitle,
              priority: 10,
              builder: (BuildContext sectionContext) =>
                  JellyfinIntegrationSectionWidget(
                    onNavigateToNetworkTab: () => _selectEntry(
                      SettingsModuleManifest
                          .networkTransportIntegrationSectionId,
                    ),
                    onOpenCompanionOnboarding:
                        integrationFlags.isPhoneCompanionEnabled
                        ? () => _openCompanionOnboarding(context)
                        : null,
                    showUnconfiguredCompanionBanner: false,
                  ),
            ),
          if (integrationFlags.isSeerrEnabled)
            GlassSlotEntry(
              id: SettingsModuleManifest.seerrIntegrationSectionId,
              title: localizations.seerrIntegrationTitle,
              priority: 20,
              builder: (BuildContext sectionContext) =>
                  SeerrIntegrationSectionWidget(
                    onNavigateToNetworkTab: () => _selectEntry(
                      SettingsModuleManifest
                          .networkTransportIntegrationSectionId,
                    ),
                    onOpenCompanionOnboarding:
                        integrationFlags.isPhoneCompanionEnabled
                        ? () => _openCompanionOnboarding(context)
                        : null,
                    showUnconfiguredCompanionBanner: false,
                  ),
            ),
          ...externalEntries,
        ]..sort(
          (GlassSlotEntry firstEntry, GlassSlotEntry secondEntry) =>
              firstEntry.priority.compareTo(secondEntry.priority),
        );

    if (activeEntries.isEmpty) {
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          OpenfinSpacing.medium,
          OpenfinSpacing.medium,
          OpenfinSpacing.medium,
          OpenfinSpacing.medium + bottomDockInset,
        ),
        child: GlassEmptyStateWidget(
          key: const ValueKey<String>(
            'slot_empty_state_${UiSlotIds.settingsIntegrations}',
          ),
          icon: Icons.dns_outlined,
          title: localizations.integrationsEmptyTitle,
          message: localizations.integrationsEmptyMessage,
        ),
      );
    }

    // WHY: Integration flags can be toggled OFF live while this view is
    // mounted. Resolve the active entry against the currently enabled list and
    // fall back safely to the first remaining entry.
    final GlassSlotEntry activeEntry = activeEntries.firstWhere(
      (GlassSlotEntry entry) => entry.id == _selectedEntryId,
      orElse: () => activeEntries.first,
    );

    final List<GlassSegmentedOption<String>> tabOptions = activeEntries
        .map(
          (GlassSlotEntry entry) => GlassSegmentedOption<String>(
            value: entry.id,
            label: entry.title,
            icon: _resolveTabIcon(entry.id),
            selectedIcon: _resolveSelectedTabIcon(entry.id),
            itemKey: ValueKey<String>('settings_integrations_tab_${entry.id}'),
          ),
        )
        .toList(growable: false);

    final bool hasMultipleTabs = activeEntries.length > 1;

    return GlassTabbedDetailScaffoldWidget<String>(
      tabBarKey: const ValueKey<String>('settings_integrations_tab_bar'),
      selectedTab: activeEntry.id,
      tabs: tabOptions,
      onTabSelected: _selectEntry,
      body: ListView(
        key: ValueKey<String>('settings_integrations_body_${activeEntry.id}'),
        padding: EdgeInsets.fromLTRB(
          OpenfinSpacing.medium,
          hasMultipleTabs ? OpenfinSpacing.small : OpenfinSpacing.medium,
          OpenfinSpacing.medium,
          OpenfinSpacing.medium + bottomDockInset,
        ),
        children: <Widget>[
          if (integrationFlags.isPhoneCompanionEnabled) ...<Widget>[
            CompanionOnboardingBannerCardWidget(
              autofocusAction: activePlatform == OpenfinAppPlatform.tv,
              onOpenPairingPressed: () => _openCompanionOnboarding(context),
            ),
            const SizedBox(height: OpenfinSpacing.medium),
          ],
          ModuleErrorBoundaryWidget(
            key: ValueKey<String>('integration_boundary_${activeEntry.id}'),
            moduleId: activeEntry.id,
            moduleName: activeEntry.title,
            fallbackTitle: localizations.moduleErrorFallbackTitle,
            fallbackMessage: localizations.moduleErrorFallbackMessage,
            retryLabel: localizations.moduleErrorRetryButton,
            builder: activeEntry.builder,
          ),
        ],
      ),
    );
  }
}
