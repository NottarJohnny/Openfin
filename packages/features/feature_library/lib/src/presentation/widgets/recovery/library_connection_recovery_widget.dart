import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_library_localizations.dart';

/// Full-bleed Glass recovery panel displayed when Jellyfin is not yet
/// configured, offering a direct deep link to **Settings → Integrations**.
final class LibraryConnectionRecoveryWidget extends StatelessWidget {
  /// Creates a [LibraryConnectionRecoveryWidget].
  const LibraryConnectionRecoveryWidget({
    required this.onOpenIntegrations,
    super.key,
  });

  /// Callback deep-linking to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  @override
  Widget build(BuildContext context) {
    final FeatureLibraryLocalizations l10n = FeatureLibraryLocalizations.of(
      context,
    );

    return GlassSinglePaneScaffold(
      centerContent: true,
      child: GlassEmptyStateWidget(
        key: const ValueKey<String>('library_unconfigured_recovery'),
        icon: Icons.video_library_outlined,
        title: l10n.libraryUnconfiguredTitle,
        message: l10n.libraryUnconfiguredMessage,
        actionLabel: l10n.libraryOpenIntegrationsAction,
        onActionPressed: onOpenIntegrations,
      ),
    );
  }
}
