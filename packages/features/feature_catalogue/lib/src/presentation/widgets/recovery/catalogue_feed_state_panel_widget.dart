import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/catalogue_error_message_resolver.dart';
import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Contextual Glass feedback panel handling Catalogue initial load errors
/// (offline/timeout, auth expired `401`/`403`) and empty results (empty search,
/// empty filtered results, empty discovery).
final class CatalogueFeedStatePanelWidget extends StatelessWidget {
  /// Creates a [CatalogueFeedStatePanelWidget].
  const CatalogueFeedStatePanelWidget({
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
  /// panel tailored to search/filter/discovery context.
  final OpenfinError? error;

  /// Whether [error] represents a `401`/`403` authentication or permission
  /// failure requiring re-authentication.
  final bool isAuthExpired;

  /// Whether a search query is currently active.
  final bool isSearchActive;

  /// Whether discovery filters are currently active.
  final bool hasActiveFilters;

  /// Callback retrying the failed or empty discovery request.
  final VoidCallback onRetry;

  /// Callback navigating directly to **Settings → Integrations**.
  final VoidCallback onOpenIntegrations;

  /// Callback clearing the active search query.
  final VoidCallback onClearSearch;

  /// Callback resetting active discovery filters to defaults.
  final VoidCallback onResetFilters;

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations l10n = FeatureCatalogueLocalizations.of(
      context,
    );
    final double dockInset = context.openfinDockBottomInset;

    final IconData panelIcon;
    final String panelTitle;
    final String panelMessage;
    final String primaryActionLabel;
    final VoidCallback primaryAction;
    final bool showSecondaryIntegrationsLink;

    if (error != null && isAuthExpired) {
      panelIcon = Icons.lock_clock_outlined;
      panelTitle = l10n.catalogueAuthExpiredTitle;
      panelMessage = l10n.catalogueAuthExpiredMessage;
      primaryActionLabel = l10n.catalogueReauthenticateAction;
      primaryAction = onOpenIntegrations;
      showSecondaryIntegrationsLink = false;
    } else if (error != null) {
      panelIcon = Icons.cloud_off_rounded;
      panelTitle = l10n.catalogueErrorTitle;
      panelMessage = CatalogueErrorMessageResolver.resolveMessage(
        error: error,
        localizations: l10n,
      );
      primaryActionLabel = l10n.catalogueRetryAction;
      primaryAction = onRetry;
      showSecondaryIntegrationsLink = true;
    } else if (isSearchActive) {
      panelIcon = Icons.search_off_rounded;
      panelTitle = l10n.catalogueEmptySearchTitle;
      panelMessage = l10n.catalogueEmptySearchMessage;
      primaryActionLabel = l10n.catalogueClearSearchAction;
      primaryAction = onClearSearch;
      showSecondaryIntegrationsLink = false;
    } else if (hasActiveFilters) {
      panelIcon = Icons.filter_alt_off_outlined;
      panelTitle = l10n.catalogueEmptyFilteredTitle;
      panelMessage = l10n.catalogueEmptyFilteredMessage;
      primaryActionLabel = l10n.catalogueResetFiltersAction;
      primaryAction = onResetFilters;
      showSecondaryIntegrationsLink = false;
    } else {
      panelIcon = Icons.movie_filter_outlined;
      panelTitle = l10n.catalogueEmptyDiscoveryTitle;
      panelMessage = l10n.catalogueEmptyDiscoveryMessage;
      primaryActionLabel = l10n.catalogueRefreshAction;
      primaryAction = onRetry;
      showSecondaryIntegrationsLink = false;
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
          if (showSecondaryIntegrationsLink)
            Padding(
              padding: const EdgeInsets.only(bottom: OpenfinSpacing.medium),
              child: GlassActionButtonWidget(
                label: l10n.catalogueOpenIntegrationsAction,
                variant: GlassButtonVariant.secondary,
                onPressed: onOpenIntegrations,
              ),
            ),
        ],
      ),
    );
  }
}
