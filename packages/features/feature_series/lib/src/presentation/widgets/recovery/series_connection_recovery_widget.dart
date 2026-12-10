import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_series_localizations.dart';

/// Full-bleed Glass recovery panel displayed when Jellyfin is not yet
/// configured, offering a direct deep link to **Settings → Integrations**.
final class SeriesConnectionRecoveryWidget extends StatelessWidget {
  /// Creates a [SeriesConnectionRecoveryWidget].
  const SeriesConnectionRecoveryWidget({
    required this.onOpenIntegrations,
    super.key,
  });

  /// Callback deep-linking to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  @override
  Widget build(BuildContext context) {
    final FeatureSeriesLocalizations l10n = FeatureSeriesLocalizations.of(
      context,
    );

    return GlassSinglePaneScaffold(
      centerContent: true,
      child: GlassEmptyStateWidget(
        key: const ValueKey<String>('series_unconfigured_recovery'),
        icon: Icons.live_tv_outlined,
        title: l10n.seriesUnconfiguredTitle,
        message: l10n.seriesUnconfiguredMessage,
        actionLabel: l10n.seriesOpenIntegrationsAction,
        onActionPressed: onOpenIntegrations,
      ),
    );
  }
}
