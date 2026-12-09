import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_movies_localizations.dart';

/// Full-bleed Glass recovery panel displayed when Jellyfin is not yet
/// configured, offering a direct deep link to **Settings → Integrations**.
final class MoviesConnectionRecoveryWidget extends StatelessWidget {
  /// Creates a [MoviesConnectionRecoveryWidget].
  const MoviesConnectionRecoveryWidget({
    required this.onOpenIntegrations,
    super.key,
  });

  /// Callback deep-linking to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  @override
  Widget build(BuildContext context) {
    final FeatureMoviesLocalizations l10n = FeatureMoviesLocalizations.of(
      context,
    );

    return GlassSinglePaneScaffold(
      centerContent: true,
      child: GlassEmptyStateWidget(
        key: const ValueKey<String>('movies_unconfigured_recovery'),
        icon: Icons.movie_filter_outlined,
        title: l10n.moviesUnconfiguredTitle,
        message: l10n.moviesUnconfiguredMessage,
        actionLabel: l10n.moviesOpenIntegrationsAction,
        onActionPressed: onOpenIntegrations,
      ),
    );
  }
}
