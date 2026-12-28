// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'feature_library_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class FeatureLibraryLocalizationsEn extends FeatureLibraryLocalizations {
  FeatureLibraryLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get libraryTabMovies => 'Movies';

  @override
  String get libraryTabSeries => 'Series';

  @override
  String get librarySearchHint => 'Search your library';

  @override
  String get librarySearchClearTooltip => 'Clear search';

  @override
  String get libraryFilterButtonTooltip => 'Sort & filter library';

  @override
  String get libraryFilterDialogTitle => 'Sort & Filter';

  @override
  String get libraryFilterDialogCloseTooltip => 'Close filters';

  @override
  String get libraryFilterScopeSectionTitle => 'Library Scope';

  @override
  String get libraryFilterAllLibrariesOption => 'All Libraries';

  @override
  String get libraryFilterSortSectionTitle => 'Sort By';

  @override
  String get librarySortTitleAsc => 'Title (A–Z)';

  @override
  String get librarySortTitleDesc => 'Title (Z–A)';

  @override
  String get librarySortDateAddedDesc => 'Date Added (Newest)';

  @override
  String get librarySortDateAddedAsc => 'Date Added (Oldest)';

  @override
  String get librarySortReleaseDateDesc => 'Release Date (Newest)';

  @override
  String get librarySortReleaseDateAsc => 'Release Date (Oldest)';

  @override
  String get librarySortPremiereDateDesc => 'Premiere Date (Newest)';

  @override
  String get librarySortPremiereDateAsc => 'Premiere Date (Oldest)';

  @override
  String get librarySortRatingDesc => 'Rating (Highest)';

  @override
  String get librarySortRatingAsc => 'Rating (Lowest)';

  @override
  String get libraryFilterGenreSectionTitle => 'Genre';

  @override
  String get libraryFilterAllGenresOption => 'All Genres';

  @override
  String get libraryFilterGenreLoading => 'Loading genres…';

  @override
  String get libraryFilterGenreLoadFailed => 'Could not load genres.';

  @override
  String get libraryFilterGenreRetryAction => 'Retry';

  @override
  String get libraryFilterReleaseYearSectionTitle => 'Release Year';

  @override
  String get libraryFilterPremiereYearSectionTitle => 'Premiere Year';

  @override
  String get libraryFilterYearFromLabel => 'From';

  @override
  String get libraryFilterYearToLabel => 'To';

  @override
  String get libraryFilterYearHint => 'e.g. 2015';

  @override
  String get libraryFilterMinRatingLabel => 'Minimum Rating (0–10)';

  @override
  String get libraryFilterMinRatingHint => 'e.g. 7.5';

  @override
  String get libraryFilterWatchStatusSectionTitle => 'Watch Status';

  @override
  String get libraryFilterWatchStatusAll => 'All';

  @override
  String get libraryFilterWatchStatusUnplayed => 'Unplayed';

  @override
  String get libraryFilterWatchStatusPlayed => 'Played';

  @override
  String get libraryFilterFavoritesOnlyTitle => 'Favorites Only';

  @override
  String get libraryFilterFavoritesOnlySubtitle =>
      'Show only items marked as favorite on Jellyfin';

  @override
  String get libraryFilterResetAction => 'Reset';

  @override
  String get libraryFilterApplyAction => 'Apply';

  @override
  String get libraryValidationInvalidYear => 'Enter a valid whole year.';

  @override
  String libraryValidationYearOutOfBounds(int minYear, int maxYear) {
    return 'Year must be between $minYear and $maxYear.';
  }

  @override
  String get libraryValidationYearRangeInverted =>
      'Start year must be less than or equal to end year.';

  @override
  String get libraryValidationInvalidRating => 'Enter a valid numeric rating.';

  @override
  String get libraryValidationRatingOutOfBounds =>
      'Rating must be between 0.0 and 10.0.';

  @override
  String get libraryUnconfiguredTitle => 'Jellyfin is not configured';

  @override
  String get libraryUnconfiguredMessage =>
      'Connect your Jellyfin server in Settings to browse your personal Movies and Series library.';

  @override
  String get libraryOpenIntegrationsAction => 'Open Settings → Integrations';

  @override
  String get libraryErrorTitle => 'Unable to load library';

  @override
  String get libraryErrorOffline =>
      'Your Jellyfin server appears unreachable. Check your connection and try again.';

  @override
  String get libraryErrorTimeout =>
      'The request to your Jellyfin server timed out. Please try again.';

  @override
  String get libraryErrorTls =>
      'A secure HTTPS connection could not be verified with your Jellyfin server.';

  @override
  String get libraryErrorUnexpected =>
      'An unexpected error occurred while loading your Jellyfin library.';

  @override
  String get libraryAuthExpiredTitle => 'Jellyfin session expired';

  @override
  String get libraryAuthExpiredMessage =>
      'Your Jellyfin access token is no longer valid or lacks permissions. Re-authenticate in Settings to continue.';

  @override
  String get libraryReauthenticateAction => 'Go to Settings';

  @override
  String get libraryRetryAction => 'Retry';

  @override
  String get libraryRefreshAction => 'Refresh';

  @override
  String get libraryRefreshTooltip => 'Refresh library';

  @override
  String get libraryNoMovieLibrariesTitle => 'No movie libraries found';

  @override
  String get libraryNoMovieLibrariesMessage =>
      'No Jellyfin movie libraries are available for your account.';

  @override
  String get libraryNoSeriesLibrariesTitle => 'No series libraries found';

  @override
  String get libraryNoSeriesLibrariesMessage =>
      'No Jellyfin TV series libraries are available for your account.';

  @override
  String get libraryEmptyMoviesTitle => 'Your Movies library is empty';

  @override
  String get libraryEmptyMoviesMessage =>
      'Movies added to your Jellyfin server will appear here.';

  @override
  String get libraryEmptySeriesTitle => 'Your Series library is empty';

  @override
  String get libraryEmptySeriesMessage =>
      'TV series added to your Jellyfin server will appear here.';

  @override
  String get libraryEmptyMatchesTitle => 'No matching titles';

  @override
  String get libraryEmptyMatchesMessage =>
      'No items match your current search or filter criteria.';

  @override
  String get libraryClearSearchAction => 'Clear Search';

  @override
  String get libraryResetFiltersAction => 'Reset Filters';

  @override
  String get libraryPaginationLoading => 'Loading more items…';

  @override
  String get libraryPaginationError => 'Could not load more items.';

  @override
  String get libraryPaginationRetryAction => 'Retry';

  @override
  String get libraryPosterWatchedBadge => 'Watched';

  @override
  String libraryPosterResumeSemanticLabel(int percent) {
    return '$percent% watched';
  }

  @override
  String libraryPosterUnplayedEpisodesSemanticLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unwatched episodes',
      one: '1 unwatched episode',
    );
    return '$_temp0';
  }

  @override
  String get libraryDetailCloseLabel => 'Close';

  @override
  String get libraryDetailCloseTooltip => 'Close detail view';

  @override
  String get libraryDetailUnselectedTitle => 'Select a title';

  @override
  String get libraryDetailUnselectedMessage =>
      'Choose a movie or series from your library to inspect its details.';

  @override
  String get libraryDetailUnrated => 'Unrated';

  @override
  String get libraryDetailNoOverview =>
      'No overview is available for this title on Jellyfin.';

  @override
  String get libraryDetailStatusWatched => 'Watched';

  @override
  String libraryDetailStatusInProgress(int percent) {
    return 'In progress ($percent%)';
  }

  @override
  String libraryDetailRuntimeHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String libraryDetailRuntimeMinutesOnly(int minutes) {
    return '${minutes}m';
  }

  @override
  String libraryDetailYearRange(int startYear, int endYear) {
    return '$startYear–$endYear';
  }

  @override
  String libraryDetailYearRangeOngoing(int startYear) {
    return '$startYear–Present';
  }

  @override
  String get libraryDetailSeriesStatusContinuing => 'Continuing';

  @override
  String get libraryDetailSeriesStatusEnded => 'Ended';

  @override
  String libraryDetailSeriesUnplayedSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unwatched episodes',
      one: '1 unwatched episode',
    );
    return '$_temp0';
  }

  @override
  String get libraryDetailMoviePreviewTitle => 'Movie preview';

  @override
  String get libraryDetailMoviePreviewNotice =>
      'Temporary Library movie preview. Full Movie Detail view, cast, technical specs, and video playback are coming in upcoming updates.';

  @override
  String get libraryDetailSeriesPreviewTitle => 'Series preview';

  @override
  String get libraryDetailSeriesPreviewNotice =>
      'Temporary Library series preview. Full Series Detail view, seasons, episodes, cast, and playback are coming in upcoming updates.';

  @override
  String get libraryDetailActionWatch => 'Watch';

  @override
  String get libraryDetailActionResume => 'Resume';

  @override
  String libraryDetailActionResumeWithRemaining(String remaining) {
    return 'Resume • $remaining left';
  }

  @override
  String libraryDetailActionWatchEpisode(String episodeCode) {
    return 'Watch $episodeCode';
  }

  @override
  String libraryDetailActionResumeEpisode(String episodeCode) {
    return 'Resume $episodeCode';
  }

  @override
  String get libraryDetailTooltipFavoriteAdd => 'Add to favorites';

  @override
  String get libraryDetailTooltipFavoriteRemove => 'Remove from favorites';

  @override
  String get libraryDetailTooltipMarkWatched => 'Mark as watched';

  @override
  String get libraryDetailTooltipMarkUnwatched => 'Mark as unwatched';

  @override
  String get libraryDetailTooltipRestart => 'Restart from beginning';

  @override
  String get libraryDetailTooltipWatchEpisode => 'Watch episode';

  @override
  String get libraryDetailTooltipResumeEpisode => 'Resume episode';

  @override
  String get libraryDetailTooltipEpisodeMoreOptions => 'More options';

  @override
  String get libraryDetailActionMarkSeasonWatched => 'Mark season as watched';

  @override
  String get libraryDetailActionMarkSeasonUnwatched =>
      'Mark season as unwatched';

  @override
  String get libraryDetailPlaybackComingSoon => 'Video player coming soon';

  @override
  String get libraryDetailSeeMore => 'See more';

  @override
  String get libraryDetailSeeLess => 'See less';

  @override
  String libraryDetailSeasonLabel(int seasonNumber) {
    return 'Season $seasonNumber';
  }

  @override
  String get libraryDetailSpecialsLabel => 'Specials';

  @override
  String libraryDetailSeasonsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seasons',
      one: '1 season',
    );
    return '$_temp0';
  }

  @override
  String libraryDetailAvgEpisodeDuration(int minutes) {
    return '~${minutes}m / ep';
  }

  @override
  String get libraryDetailUpcomingBadge => 'Upcoming';

  @override
  String get libraryDetailAudioLanguagesLabel => 'Audio languages';

  @override
  String get libraryDetailSubtitleLanguagesLabel => 'Subtitle languages';

  @override
  String get libraryDetailNoSeasons => 'No seasons available';

  @override
  String get libraryDetailNoEpisodes => 'No episodes available';

  @override
  String get libraryDetailMutationFailed =>
      'Could not update item on Jellyfin. Please try again.';

  @override
  String get libraryDetailEpisodesErrorTitle => 'Unable to load episodes';

  @override
  String get libraryDetailSessionExpiredTitle => 'Jellyfin session expired';

  @override
  String get libraryDetailSessionExpiredAction =>
      'Open Settings → Integrations';

  @override
  String get libraryDetailResetVariantAction => 'Reset to Default Layout';

  @override
  String get libraryDetailVersionLabel => 'Version';

  @override
  String get libraryDetailVersionPickerTitle => 'Select Version';

  @override
  String libraryDetailVersionFallback(int index) {
    return 'Version $index';
  }

  @override
  String get libraryDetailVersionTooltip => 'Select media version';

  @override
  String get libraryDetailActionWatchTrailer => 'Watch Trailer';

  @override
  String get libraryDetailTooltipMuteTrailer => 'Mute trailer preview';

  @override
  String get libraryDetailTooltipUnmuteTrailer => 'Unmute trailer preview';

  @override
  String get libraryVpnSetupRequiredTitle => 'WireGuard VPN setup required';

  @override
  String get libraryVpnSetupRequiredMessage =>
      'VPN mode is active without a configured WireGuard profile. All Jellyfin traffic is blocked until you configure a tunnel or switch to Web mode.';

  @override
  String get libraryVpnDisconnectedTitle => 'WireGuard VPN disconnected';

  @override
  String get libraryVpnDisconnectedMessage =>
      'Your WireGuard tunnel is currently disconnected. Connect the tunnel in Network & VPN or switch to Web mode to browse your library.';

  @override
  String get libraryMissingModeUrlTitle =>
      'Server URL required for active mode';

  @override
  String get libraryMissingModeUrlMessage =>
      'No Jellyfin server URL is configured for the current transport mode. Edit your server URLs in Settings → Integrations.';

  @override
  String get libraryOpenNetworkVpnAction => 'Open Network & VPN Settings';

  @override
  String libraryDetailCreditsDirectorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Directors',
      one: 'Director',
    );
    return '$_temp0';
  }

  @override
  String libraryDetailCreditsCreatorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Creators',
      one: 'Creator',
    );
    return '$_temp0';
  }

  @override
  String libraryDetailCreditsWriterLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Writers',
      one: 'Writer',
    );
    return '$_temp0';
  }

  @override
  String libraryDetailCreditsStudioLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Studios',
      one: 'Studio',
    );
    return '$_temp0';
  }

  @override
  String libraryDetailCreditsNetworkLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Networks',
      one: 'Network',
    );
    return '$_temp0';
  }

  @override
  String libraryDetailCreditsOverflowMore(int count) {
    return '+$count more';
  }

  @override
  String get libraryDetailCreditsCastTitle => 'Cast';

  @override
  String libraryDetailCreditsCastRoleSemantics(String actor, String role) {
    return '$actor as $role';
  }
}
