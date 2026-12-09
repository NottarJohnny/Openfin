// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'feature_series_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class FeatureSeriesLocalizationsEn extends FeatureSeriesLocalizations {
  FeatureSeriesLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get seriesHeaderTitle => 'Series';

  @override
  String get seriesLibraryAllLabel => 'All';

  @override
  String get seriesFilterButtonTooltip => 'Sort and filter series';

  @override
  String get seriesSearchToggleTooltip => 'Search series';

  @override
  String get seriesSearchHint => 'Search series...';

  @override
  String get seriesSearchClearTooltip => 'Clear search';

  @override
  String get seriesFilterDialogTitle => 'Sort & Filter';

  @override
  String get seriesFilterCloseTooltip => 'Close filters';

  @override
  String get seriesFilterSortSectionTitle => 'Sort By';

  @override
  String get seriesFilterSortTitleAsc => 'Title (A–Z)';

  @override
  String get seriesFilterSortTitleDesc => 'Title (Z–A)';

  @override
  String get seriesFilterSortDateAddedDesc => 'Date Added (Newest)';

  @override
  String get seriesFilterSortDateAddedAsc => 'Date Added (Oldest)';

  @override
  String get seriesFilterSortPremiereDateDesc => 'Premiere Date (Newest)';

  @override
  String get seriesFilterSortPremiereDateAsc => 'Premiere Date (Oldest)';

  @override
  String get seriesFilterSortRatingDesc => 'Rating (Highest)';

  @override
  String get seriesFilterSortRatingAsc => 'Rating (Lowest)';

  @override
  String get seriesFilterGenreSectionTitle => 'Genre';

  @override
  String get seriesFilterGenreAllOption => 'All Genres';

  @override
  String get seriesFilterGenreLoading => 'Loading genres...';

  @override
  String get seriesFilterGenreUnavailable =>
      'Genres are currently unavailable.';

  @override
  String get seriesFilterGenreRetryAction => 'Retry';

  @override
  String get seriesFilterWatchedSectionTitle => 'Watched Status';

  @override
  String get seriesFilterWatchedAll => 'All';

  @override
  String get seriesFilterWatchedUnwatched => 'Unwatched';

  @override
  String get seriesFilterWatchedPlayed => 'Watched';

  @override
  String get seriesFilterFavoritesOnlyTitle => 'Favorites Only';

  @override
  String get seriesFilterFavoritesOnlySubtitle =>
      'Show only series marked as favorites on Jellyfin.';

  @override
  String get seriesFilterResetAction => 'Reset';

  @override
  String get seriesFilterApplyAction => 'Apply';

  @override
  String get seriesPosterWatchedBadge => 'Watched';

  @override
  String seriesPosterRatingSemanticLabel(String rating) {
    return 'Community rating $rating';
  }

  @override
  String seriesPosterUnplayedEpisodesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unplayed episodes',
      one: '1 unplayed episode',
    );
    return '$_temp0';
  }

  @override
  String get seriesPaginationLoading => 'Loading more series...';

  @override
  String get seriesPaginationError => 'Couldn\'t load more series.';

  @override
  String get seriesPaginationRetryAction => 'Retry';

  @override
  String get seriesDetailCloseLabel => 'Close';

  @override
  String get seriesDetailCloseTooltip => 'Close series preview';

  @override
  String get seriesDetailUnrated => 'Unrated';

  @override
  String get seriesDetailNoOverview =>
      'No synopsis is available for this series.';

  @override
  String get seriesDetailStatusContinuing => 'Continuing';

  @override
  String get seriesDetailStatusEnded => 'Ended';

  @override
  String seriesDetailYearRange(int startYear, int endYear) {
    return '$startYear–$endYear';
  }

  @override
  String seriesDetailYearRangeOngoing(int startYear) {
    return '$startYear–';
  }

  @override
  String get seriesDetailStatusWatched => 'Watched';

  @override
  String seriesDetailUnplayedEpisodesSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unplayed episodes',
      one: '1 unplayed episode',
    );
    return '$_temp0';
  }

  @override
  String get seriesDetailPreviewNotice =>
      'Preview container — full Series Detail view with seasons, episodes, cast, and playback actions arrives in an upcoming update.';

  @override
  String get seriesUnconfiguredTitle => 'Connect Jellyfin to Browse Series';

  @override
  String get seriesUnconfiguredMessage =>
      'Configure your Jellyfin server in Settings to browse, search, and filter your TV series libraries.';

  @override
  String get seriesOpenIntegrationsAction => 'Open Integrations';

  @override
  String get seriesAuthExpiredTitle => 'Jellyfin Session Expired';

  @override
  String get seriesAuthExpiredMessage =>
      'Your Jellyfin session is no longer valid or lacks permission. Sign in again in Settings to continue browsing.';

  @override
  String get seriesReauthenticateAction => 'Re-authenticate Jellyfin';

  @override
  String get seriesErrorTitle => 'Unable to Load Series';

  @override
  String get seriesErrorOffline =>
      'Your Jellyfin server could not be reached. Check your network connection and server status.';

  @override
  String get seriesErrorTimeout =>
      'The Jellyfin server took too long to respond. Please try again.';

  @override
  String get seriesErrorTls =>
      'Secure HTTPS verification failed for your Jellyfin server certificate.';

  @override
  String get seriesErrorUnexpected =>
      'Jellyfin returned an unexpected response while loading series.';

  @override
  String get seriesRetryAction => 'Retry';

  @override
  String get seriesEmptyLibraryTitle => 'No Series Found';

  @override
  String get seriesEmptyLibraryMessage =>
      'No TV series were found in this Jellyfin library yet.';

  @override
  String get seriesRefreshAction => 'Refresh';

  @override
  String get seriesEmptyMatchesTitle => 'No Matching Series';

  @override
  String get seriesEmptyMatchesMessage =>
      'No series match your active search or filter criteria.';

  @override
  String get seriesClearFiltersAction => 'Clear Filters';

  @override
  String get seriesClearSearchAction => 'Clear Search';
}
