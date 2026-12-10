import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_series_localizations.dart';
import '../../../l10n/series_error_message_resolver.dart';

/// Contextual Glass feedback panel handling Series initial-load failures
/// (auth expired `401`/`403`, offline/timeout/TLS) and distinct empty states
/// (empty server TV library vs. zero matches for active search and/or filters).
final class SeriesFeedStatePanelWidget extends StatelessWidget {
  /// Creates a [SeriesFeedStatePanelWidget].
  const SeriesFeedStatePanelWidget({
    required this.error,
    required this.isAuthExpired,
    required this.isSearchActive,
    required this.hasActiveFilters,
    required this.onRetry,
    required this.onOpenIntegrations,
    required this.onClearSearch,
    required this.onResetFilters,
    super.key,
  });

  /// Optional initial-load failure error; when `null`, renders an empty-state
  /// panel tailored to server-empty vs. active search/filter zero-match.
  final OpenfinError? error;

  /// Whether [error] represents a `401`/`403` authentication or permission
  /// failure requiring re-authentication in Settings.
  final bool isAuthExpired;

  /// Whether a search query is currently active.
  final bool isSearchActive;

  /// Whether non-default sort/filter criteria are currently active.
  final bool hasActiveFilters;

  /// Callback retrying the failed or empty initial load.
  final VoidCallback onRetry;

  /// Callback deep-linking directly to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  /// Callback clearing the active search query.
  final VoidCallback onClearSearch;

  /// Callback resetting active filter criteria back to defaults.
  final VoidCallback onResetFilters;

  @override
  Widget build(BuildContext context) {
    final FeatureSeriesLocalizations l10n = FeatureSeriesLocalizations.of(
      context,
    );
    final double dockInset = context.openfinDockBottomInset;

    final IconData panelIcon;
    final String panelTitle;
    final String panelMessage;
    final String primaryActionLabel;
    final VoidCallback primaryAction;
    String? secondaryActionLabel;
    VoidCallback? secondaryAction;

    if (error != null && isAuthExpired) {
      panelIcon = Icons.lock_clock_outlined;
      panelTitle = l10n.seriesAuthExpiredTitle;
      panelMessage = l10n.seriesAuthExpiredMessage;
      primaryActionLabel = l10n.seriesReauthenticateAction;
      primaryAction = onOpenIntegrations;
    } else if (error != null) {
      panelIcon = Icons.cloud_off_rounded;
      panelTitle = l10n.seriesErrorTitle;
      panelMessage = SeriesErrorMessageResolver.resolveMessage(
        error: error,
        localizations: l10n,
      );
      primaryActionLabel = l10n.seriesRetryAction;
      primaryAction = onRetry;
      secondaryActionLabel = l10n.seriesOpenIntegrationsAction;
      secondaryAction = onOpenIntegrations;
    } else if (isSearchActive || hasActiveFilters) {
      panelIcon = isSearchActive
          ? Icons.search_off_rounded
          : Icons.filter_alt_off_outlined;
      panelTitle = l10n.seriesEmptyMatchesTitle;
      panelMessage = l10n.seriesEmptyMatchesMessage;
      if (hasActiveFilters) {
        primaryActionLabel = l10n.seriesClearFiltersAction;
        primaryAction = onResetFilters;
        if (isSearchActive) {
          secondaryActionLabel = l10n.seriesClearSearchAction;
          secondaryAction = onClearSearch;
        }
      } else {
        primaryActionLabel = l10n.seriesClearSearchAction;
        primaryAction = onClearSearch;
      }
    } else {
      panelIcon = Icons.tv_outlined;
      panelTitle = l10n.seriesEmptyLibraryTitle;
      panelMessage = l10n.seriesEmptyLibraryMessage;
      primaryActionLabel = l10n.seriesRefreshAction;
      primaryAction = onRetry;
    }

    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: dockInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GlassEmptyStateWidget(
            icon: panelIcon,
            title: panelTitle,
            message: panelMessage,
            actionLabel: primaryActionLabel,
            onActionPressed: primaryAction,
          ),
          if (secondaryActionLabel != null && secondaryAction != null)
            Padding(
              padding: const EdgeInsets.only(bottom: OpenfinSpacing.medium),
              child: GlassActionButtonWidget(
                label: secondaryActionLabel,
                variant: GlassButtonVariant.secondary,
                onPressed: secondaryAction,
              ),
            ),
        ],
      ),
    );
  }
}
