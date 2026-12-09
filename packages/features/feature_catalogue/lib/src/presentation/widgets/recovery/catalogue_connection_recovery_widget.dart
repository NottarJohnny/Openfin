import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Full-bleed Glass recovery panel displayed when Seerr is not yet configured,
/// offering a direct deep link to **Settings → Integrations**.
final class CatalogueConnectionRecoveryWidget extends StatelessWidget {
  /// Creates a [CatalogueConnectionRecoveryWidget].
  const CatalogueConnectionRecoveryWidget({
    required this.onOpenIntegrations,
    super.key,
  });

  /// Callback deep-linking to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations l10n = FeatureCatalogueLocalizations.of(
      context,
    );

    return GlassSinglePaneScaffold(
      centerContent: true,
      child: GlassEmptyStateWidget(
        key: const ValueKey<String>('catalogue_unconfigured_recovery'),
        icon: Icons.explore_off_outlined,
        title: l10n.catalogueUnconfiguredTitle,
        message: l10n.catalogueUnconfiguredMessage,
        actionLabel: l10n.catalogueOpenIntegrationsAction,
        onActionPressed: onOpenIntegrations,
      ),
    );
  }
}
