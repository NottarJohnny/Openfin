// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'feature_movies_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class FeatureMoviesLocalizationsEn extends FeatureMoviesLocalizations {
  FeatureMoviesLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get moviesHeaderTitle => 'Movies';

  @override
  String get moviesLibraryAllLabel => 'All';

  @override
  String get moviesFilterButtonTooltip => 'Sort and filter movies';

  @override
  String get moviesSearchToggleTooltip => 'Search movies';

  @override
  String get moviesSearchHint => 'Search movies...';

  @override
  String get moviesSearchClearTooltip => 'Clear search';

  @override
  String get moviesFilterDialogTitle => 'Sort & Filter';

  @override
  String get moviesFilterCloseTooltip => 'Close filters';

  @override
  String get moviesFilterSortSectionTitle => 'Sort By';

  @override
  String get moviesFilterSortTitleAsc => 'Title (A–Z)';

  @override
  String get moviesFilterSortTitleDesc => 'Title (Z–A)';

  @override
  String get moviesFilterSortDateAddedDesc => 'Date Added (Newest)';

  @override
  String get moviesFilterSortDateAddedAsc => 'Date Added (Oldest)';

  @override
  String get moviesFilterSortReleaseDateDesc => 'Release Date (Newest)';

  @override
  String get moviesFilterSortReleaseDateAsc => 'Release Date (Oldest)';

  @override
  String get moviesFilterSortRatingDesc => 'Rating (Highest)';

  @override
  String get moviesFilterSortRatingAsc => 'Rating (Lowest)';

  @override
  String get moviesFilterGenreSectionTitle => 'Genre';

  @override
  String get moviesFilterGenreAllOption => 'All Genres';

  @override
  String get moviesFilterGenreLoading => 'Loading genres...';

  @override
  String get moviesFilterGenreUnavailable =>
      'Genres are currently unavailable.';

  @override
  String get moviesFilterGenreRetryAction => 'Retry';

  @override
  String get moviesFilterWatchedSectionTitle => 'Watched Status';

  @override
  String get moviesFilterWatchedAll => 'All';

  @override
  String get moviesFilterWatchedUnwatched => 'Unwatched';

  @override
  String get moviesFilterWatchedPlayed => 'Watched';

  @override
  String get moviesFilterFavoritesOnlyTitle => 'Favorites Only';

  @override
  String get moviesFilterFavoritesOnlySubtitle =>
      'Show only movies marked as favorites on Jellyfin.';

  @override
  String get moviesFilterResetAction => 'Reset';

  @override
  String get moviesFilterApplyAction => 'Apply';

  @override
  String get moviesPosterWatchedBadge => 'Watched';

  @override
  String moviesPosterResumeSemanticLabel(int percent) {
    return '$percent% watched';
  }

  @override
  String moviesPosterRatingSemanticLabel(String rating) {
    return 'Community rating $rating';
  }

  @override
  String get moviesPaginationLoading => 'Loading more movies...';

  @override
  String get moviesPaginationError => 'Couldn\'t load more movies.';

  @override
  String get moviesPaginationRetryAction => 'Retry';

  @override
  String get moviesDetailCloseLabel => 'Close';

  @override
  String get moviesDetailCloseTooltip => 'Close movie preview';

  @override
  String get moviesDetailUnrated => 'Unrated';

  @override
  String get moviesDetailNoOverview =>
      'No synopsis is available for this movie.';

  @override
  String get moviesDetailStatusWatched => 'Watched';

  @override
  String moviesDetailStatusInProgress(int percent) {
    return 'In Progress ($percent%)';
  }

  @override
  String moviesDetailRuntimeHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String moviesDetailRuntimeMinutesOnly(int minutes) {
    return '${minutes}m';
  }

  @override
  String get moviesDetailPreviewNotice =>
      'Preview container — full Movie Detail view with backdrop ambiance, cast, and playback actions arrives in an upcoming update.';

  @override
  String get moviesUnconfiguredTitle => 'Connect Jellyfin to Browse Movies';

  @override
  String get moviesUnconfiguredMessage =>
      'Configure your Jellyfin server in Settings to browse, search, and filter your movie libraries.';

  @override
  String get moviesOpenIntegrationsAction => 'Open Integrations';

  @override
  String get moviesAuthExpiredTitle => 'Jellyfin Session Expired';

  @override
  String get moviesAuthExpiredMessage =>
      'Your Jellyfin session is no longer valid or lacks permission. Sign in again in Settings to continue browsing.';

  @override
  String get moviesReauthenticateAction => 'Re-authenticate Jellyfin';

  @override
  String get moviesErrorTitle => 'Unable to Load Movies';

  @override
  String get moviesErrorOffline =>
      'Your Jellyfin server could not be reached. Check your network connection and server status.';

  @override
  String get moviesErrorTimeout =>
      'The Jellyfin server took too long to respond. Please try again.';

  @override
  String get moviesErrorTls =>
      'Secure HTTPS verification failed for your Jellyfin server certificate.';

  @override
  String get moviesErrorUnexpected =>
      'Jellyfin returned an unexpected response while loading movies.';

  @override
  String get moviesRetryAction => 'Retry';

  @override
  String get moviesEmptyLibraryTitle => 'No Movies Found';

  @override
  String get moviesEmptyLibraryMessage =>
      'No movies were found in this Jellyfin library yet.';

  @override
  String get moviesRefreshAction => 'Refresh';

  @override
  String get moviesEmptyMatchesTitle => 'No Matching Movies';

  @override
  String get moviesEmptyMatchesMessage =>
      'No movies match your active search or filter criteria.';

  @override
  String get moviesClearFiltersAction => 'Clear Filters';

  @override
  String get moviesClearSearchAction => 'Clear Search';
}
