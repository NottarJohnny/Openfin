import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../module/mobile_dock_icon_resolver.dart';

/// Placeholder Level-1 module page rendered for `Catalogue`, `Movies`, and
/// `Series` when their required server integration (`Seerr` or `Jellyfin`) is
/// not yet configured.
///
/// Displays a localized, zero-blur [GlassEmptyStateWidget] naming the required
/// integration and offering a direct **"Configure in Settings"** CTA that
/// deep-links straight to `/settings/integrations`.
final class UnconfiguredServerModulePage extends StatelessWidget {
  /// Creates an [UnconfiguredServerModulePage].
  const UnconfiguredServerModulePage({
    required this.moduleId,
    required this.requiredIntegration,
    super.key,
  });

  /// Identifier of the Level-1 module (`catalogue`, `movies`, or `series`).
  final String moduleId;

  /// External media server integration required to activate this module.
  final IntegrationType requiredIntegration;

  @override
  Widget build(BuildContext context) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final double bottomDockInset = context.openfinDockBottomInset;
    final String moduleDisplayName = MobileDockIconResolver.resolveModuleName(
      moduleId: moduleId,
      localizations: localizations,
    );
    final String integrationName = switch (requiredIntegration) {
      IntegrationType.jellyfin => localizations.integrationNameJellyfin,
      IntegrationType.seerr => localizations.integrationNameSeerr,
    };
    final IconData moduleIcon = switch (moduleId) {
      ModuleIds.catalogue => Icons.explore_outlined,
      ModuleIds.movies => Icons.movie_outlined,
      ModuleIds.series => Icons.tv_outlined,
      _ => Icons.dns_outlined,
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
              child: GlassEmptyStateWidget(
                key: ValueKey<String>('unconfigured_module_$moduleId'),
                icon: moduleIcon,
                title: localizations.unconfiguredServerTitle(integrationName),
                message: localizations.unconfiguredServerMessage(
                  moduleDisplayName,
                  integrationName,
                ),
                actionLabel: localizations.unconfiguredServerActionButton,
                onActionPressed: () {
                  context.go(OpenfinRoutePaths.settingsIntegrations);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
