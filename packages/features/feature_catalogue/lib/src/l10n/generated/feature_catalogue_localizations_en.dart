// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'feature_catalogue_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class FeatureCatalogueLocalizationsEn extends FeatureCatalogueLocalizations {
  FeatureCatalogueLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get catalogueTabMovies => 'Movies';

  @override
  String get catalogueTabSeries => 'Series';

  @override
  String get catalogueTabForYou => 'For You';

  @override
  String get catalogueSearchHint => 'Search titles…';

  @override
  String get catalogueSearchClearTooltip => 'Clear search';

  @override
  String get catalogueFilterButtonLabel => 'Filters';

  @override
  String get catalogueFilterButtonTooltip => 'Open discovery filters';

  @override
  String get catalogueFilterDisabledDuringSearchTooltip =>
      'Filters are unavailable while searching';

  @override
  String get catalogueFilterDisabledOnForYouTooltip =>
      'Filters apply to Movies and Series discovery';

  @override
  String get catalogueFilterDialogTitle => 'Sort & Filter';

  @override
  String get catalogueFilterDialogCloseTooltip => 'Close filters';

  @override
  String get catalogueFilterApplyAction => 'Apply';

  @override
  String get catalogueFilterResetAction => 'Reset';

  @override
  String get catalogueFilterSortSectionTitle => 'Sort by';

  @override
  String get catalogueSortPopularityDesc => 'Popularity (High to Low)';

  @override
  String get catalogueSortPopularityAsc => 'Popularity (Low to High)';

  @override
  String get catalogueSortReleaseDateDesc => 'Release Date (Newest)';

  @override
  String get catalogueSortReleaseDateAsc => 'Release Date (Oldest)';

  @override
  String get catalogueSortRatingDesc => 'TMDB Rating (Highest)';

  @override
  String get catalogueSortRatingAsc => 'TMDB Rating (Lowest)';

  @override
  String get catalogueSortTitleAsc => 'Title (A–Z)';

  @override
  String get catalogueSortTitleDesc => 'Title (Z–A)';

  @override
  String get catalogueFilterGenreSectionTitle => 'Genre';

  @override
  String get catalogueFilterGenreAllOption => 'All Genres';

  @override
  String get catalogueFilterGenreLoading => 'Loading genres…';

  @override
  String get catalogueFilterGenreLoadFailed =>
      'Unable to load genres right now.';

  @override
  String get catalogueFilterReleaseYearSectionTitle => 'Release Year';

  @override
  String get catalogueFilterYearFromLabel => 'From';

  @override
  String get catalogueFilterYearToLabel => 'To';

  @override
  String get catalogueFilterYearHint => 'e.g. 2010';

  @override
  String get catalogueFilterRatingSectionTitle => 'TMDB Rating (0–10)';

  @override
  String get catalogueFilterRatingMinLabel => 'Minimum';

  @override
  String get catalogueFilterRatingMaxLabel => 'Maximum';

  @override
  String get catalogueFilterRatingHint => 'e.g. 7.5';

  @override
  String get catalogueFilterMinVoteCountLabel => 'Minimum Vote Count';

  @override
  String get catalogueFilterMinVoteCountHint => 'e.g. 100';

  @override
  String get catalogueFilterRuntimeSectionTitle => 'Runtime (minutes)';

  @override
  String get catalogueFilterRuntimeMinLabel => 'Min minutes';

  @override
  String get catalogueFilterRuntimeMaxLabel => 'Max minutes';

  @override
  String get catalogueFilterRuntimeHint => 'e.g. 90';

  @override
  String get catalogueFilterOriginalLanguageSectionTitle => 'Original Language';

  @override
  String get catalogueFilterLanguageAnyOption => 'Any Language';

  @override
  String get catalogueLanguageEnglish => 'English';

  @override
  String get catalogueLanguageFrench => 'French';

  @override
  String get catalogueLanguageJapanese => 'Japanese';

  @override
  String get catalogueLanguageKorean => 'Korean';

  @override
  String get catalogueLanguageSpanish => 'Spanish';

  @override
  String get catalogueLanguageGerman => 'German';

  @override
  String get catalogueLanguageItalian => 'Italian';

  @override
  String get catalogueLanguagePortuguese => 'Portuguese';

  @override
  String get catalogueLanguageChinese => 'Chinese';

  @override
  String get catalogueLanguageHindi => 'Hindi';

  @override
  String get catalogueValidationInvalidNumber => 'Enter a valid number.';

  @override
  String get catalogueValidationYearRangeInvalid =>
      'Start year cannot exceed end year.';

  @override
  String get catalogueValidationRatingOutOfBounds =>
      'Rating must be between 0 and 10.';

  @override
  String get catalogueValidationRatingRangeInvalid =>
      'Minimum rating cannot exceed maximum rating.';

  @override
  String get catalogueValidationVoteCountNegative =>
      'Vote count must be 0 or greater.';

  @override
  String get catalogueValidationRuntimeNegative =>
      'Runtime must be 0 or greater.';

  @override
  String get catalogueValidationRuntimeRangeInvalid =>
      'Minimum runtime cannot exceed maximum runtime.';

  @override
  String get catalogueStatusAvailable => 'Available';

  @override
  String get catalogueStatusPartiallyAvailable => 'Partially Available';

  @override
  String get catalogueStatusRequested => 'Requested';

  @override
  String get catalogueStatusProcessing => 'Processing';

  @override
  String get catalogueStatusPending => 'Pending';

  @override
  String get catalogueDetailCloseTooltip => 'Close detail';

  @override
  String get catalogueDetailCloseLabel => 'Close';

  @override
  String get catalogueDetailMediaTypeMovie => 'Movie';

  @override
  String get catalogueDetailMediaTypeSeries => 'TV Series';

  @override
  String get catalogueDetailUnrated => 'Unrated';

  @override
  String get catalogueDetailNoOverview =>
      'No synopsis is available for this title yet.';

  @override
  String get catalogueDetailPreviewNotice =>
      'Preview card — full details and Seerr request actions will plug into this slot in an upcoming update.';

  @override
  String get catalogueForYouTrendingTitle => 'Trending Now';

  @override
  String catalogueForYouRecommendedWatchedTitle(String title) {
    return 'Because you watched $title';
  }

  @override
  String catalogueForYouRecommendedRequestedTitle(String title) {
    return 'Because you requested $title';
  }

  @override
  String get catalogueForYouWatchlistTitle => 'My Wishlist';

  @override
  String get catalogueForYouRecentRequestsTitle => 'My Recent Requests';

  @override
  String get catalogueForYouPopularMoviesTitle => 'Popular Movies';

  @override
  String get catalogueForYouPopularSeriesTitle => 'Popular Series';

  @override
  String get catalogueForYouUpcomingMoviesTitle => 'Upcoming Movies';

  @override
  String get catalogueForYouUpcomingSeriesTitle => 'Upcoming Series';

  @override
  String get catalogueForYouSeeAllAction => 'See All';

  @override
  String get catalogueForYouRailErrorMessage =>
      'Could not load this section right now.';

  @override
  String get catalogueForYouRailAuthExpiredMessage =>
      'Your Seerr session expired. Reconnect in Settings → Integrations.';

  @override
  String get catalogueForYouOpenSettingsAction => 'Open Settings';

  @override
  String get catalogueForYouResetCarouselVariantAction =>
      'Reset Carousel Style';

  @override
  String get catalogueForYouEmptyTitle => 'No For You sections enabled';

  @override
  String get catalogueForYouEmptyMessage =>
      'Enable one or more For You sections in Settings → Modules & Feature Flags, or browse Movies and Series.';

  @override
  String get catalogueOpenModulesSettingsAction => 'Open Modules Settings';

  @override
  String get cataloguePaginationLoading => 'Loading more titles…';

  @override
  String get cataloguePaginationError => 'Couldn\'t load the next page.';

  @override
  String get cataloguePaginationRetryAction => 'Retry';

  @override
  String get catalogueUnconfiguredTitle => 'Seerr is not configured';

  @override
  String get catalogueUnconfiguredMessage =>
      'Connect your Seerr server in Settings → Integrations to browse, search, and filter the global catalogue.';

  @override
  String get catalogueOpenIntegrationsAction => 'Open Integrations';

  @override
  String get catalogueAuthExpiredTitle => 'Seerr session expired';

  @override
  String get catalogueAuthExpiredMessage =>
      'Your Seerr session or permissions are no longer valid. Sign in again in Settings → Integrations.';

  @override
  String get catalogueReauthenticateAction => 'Reconnect Seerr';

  @override
  String get catalogueErrorTitle => 'Unable to load catalogue';

  @override
  String get catalogueRetryAction => 'Retry';

  @override
  String get catalogueEmptySearchTitle => 'No matching titles';

  @override
  String get catalogueEmptySearchMessage =>
      'No results matched your search query in this tab.';

  @override
  String get catalogueClearSearchAction => 'Clear Search';

  @override
  String get catalogueEmptyFilteredTitle => 'No titles match these filters';

  @override
  String get catalogueEmptyFilteredMessage =>
      'Try broadening your criteria or resetting all discovery filters.';

  @override
  String get catalogueResetFiltersAction => 'Reset Filters';

  @override
  String get catalogueEmptyDiscoveryTitle => 'Nothing to display yet';

  @override
  String get catalogueEmptyDiscoveryMessage =>
      'Seerr returned no items for this catalogue feed.';

  @override
  String get catalogueRefreshAction => 'Refresh';

  @override
  String get catalogueRefreshTooltip => 'Refresh catalogue';

  @override
  String get catalogueErrorOffline =>
      'Could not reach your Seerr server. Check your network connection and server address.';

  @override
  String get catalogueErrorTimeout =>
      'Your Seerr server took too long to respond. Try again in a moment.';

  @override
  String get catalogueErrorTls =>
      'TLS certificate verification failed while connecting to Seerr.';

  @override
  String get catalogueErrorUnauthorized =>
      'Your Seerr session has expired. Please reconnect in Settings → Integrations.';

  @override
  String get catalogueErrorForbidden =>
      'Your Seerr account does not have permission to view this catalogue.';

  @override
  String get catalogueErrorUnexpected =>
      'Seerr returned an unexpected response.';

  @override
  String get catalogueErrorConnectorUnconfigured =>
      'No Seerr catalogue connector is active in this app build.';

  @override
  String get catalogueDetailActionRequest => 'Request';

  @override
  String get catalogueDetailActionRequested => 'Requested';

  @override
  String get catalogueDetailActionPending => 'Pending';

  @override
  String get catalogueDetailActionRequestMissingSeasons =>
      'Request Missing Seasons';

  @override
  String catalogueDetailActionRequestSeason(int seasonNumber) {
    return 'Request Season $seasonNumber';
  }

  @override
  String get catalogueDetailActionAvailable => 'Available';

  @override
  String get catalogueDetailActionOpenOnJellyfin => 'Open on Jellyfin';

  @override
  String get catalogueDetailBadgeOnJellyfin => 'On Jellyfin';

  @override
  String get catalogueDetailTooltipCancelRequest => 'Cancel pending request';

  @override
  String get catalogueDetailTooltipRemoveMedia => 'Remove from Seerr';

  @override
  String get catalogueDetailTooltipRequestRemoval => 'Request removal';

  @override
  String get catalogueDetailSeeMore => 'See more';

  @override
  String get catalogueDetailSeeLess => 'See less';

  @override
  String catalogueDetailSeasonLabel(int seasonNumber) {
    return 'Season $seasonNumber';
  }

  @override
  String get catalogueDetailSpecialsLabel => 'Specials';

  @override
  String catalogueDetailSeasonsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seasons',
      one: '1 season',
    );
    return '$_temp0';
  }

  @override
  String catalogueDetailAvgEpisodeDuration(int minutes) {
    return '~${minutes}m / ep';
  }

  @override
  String catalogueDetailRuntimeHoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String catalogueDetailRuntimeMinutesOnly(int minutes) {
    return '${minutes}m';
  }

  @override
  String catalogueDetailYearRange(int startYear, int endYear) {
    return '$startYear–$endYear';
  }

  @override
  String get catalogueDetailUpcomingBadge => 'Upcoming';

  @override
  String get catalogueDetailAudioLanguagesLabel => 'Spoken languages';

  @override
  String get catalogueDetailNoSeasons => 'No seasons available';

  @override
  String get catalogueDetailNoEpisodes => 'No episodes available';

  @override
  String catalogueDetailRequestDialogTitle(String title) {
    return 'Request $title';
  }

  @override
  String get catalogueDetailRequestProfileLabel => 'Quality Profile';

  @override
  String get catalogueDetailRequestServerLabel => 'Server';

  @override
  String get catalogueDetailRequestRootFolderLabel => 'Root Folder';

  @override
  String get catalogueDetailRequest4kToggle => 'Request in 4K';

  @override
  String get catalogueDetailRequestSeasonsLabel => 'Select Seasons';

  @override
  String get catalogueDetailRequestDefaultProfileHint =>
      'This request will use your Seerr server\'s default quality profile.';

  @override
  String get catalogueDetailRequestSubmit => 'Submit Request';

  @override
  String get catalogueDetailRequestCancel => 'Cancel';

  @override
  String get catalogueDetailRequestSuccess => 'Request submitted to Seerr.';

  @override
  String get catalogueDetailCancelRequestTitle => 'Cancel pending request?';

  @override
  String catalogueDetailCancelRequestMessage(String title) {
    return 'This cancels your pending Seerr request for $title.';
  }

  @override
  String get catalogueDetailCancelRequestConfirm => 'Cancel Request';

  @override
  String get catalogueDetailCancelRequestSuccess =>
      'Pending request cancelled.';

  @override
  String catalogueDetailAdminRemoveTitle(String title) {
    return 'Remove $title?';
  }

  @override
  String get catalogueDetailAdminRemoveMessage =>
      'This removes the media record from Seerr so it can be requested again later.';

  @override
  String get catalogueDetailAdminRemoveDeleteFilesToggle =>
      'Also delete files from Radarr / Sonarr';

  @override
  String get catalogueDetailAdminRemoveConfirm => 'Remove';

  @override
  String get catalogueDetailAdminRemoveSuccess => 'Media removed from Seerr.';

  @override
  String catalogueDetailUserRemovalTitle(String title) {
    return 'Request removal of $title?';
  }

  @override
  String get catalogueDetailUserRemovalMessage =>
      'Submit a removal request issue to your Seerr administrators.';

  @override
  String get catalogueDetailUserRemovalNoteHint =>
      'Optional note (e.g., watched, no longer needed)';

  @override
  String get catalogueDetailUserRemovalIssuePrefix => 'Removal request';

  @override
  String get catalogueDetailUserRemovalSubmit => 'Send Removal Request';

  @override
  String get catalogueDetailUserRemovalSuccess =>
      'Removal request submitted to Seerr.';

  @override
  String get catalogueDetailPermissionDenied =>
      'Your Seerr account does not have permission for this action.';

  @override
  String get catalogueDetailSessionExpiredTitle => 'Seerr session expired';

  @override
  String get catalogueDetailSessionExpiredAction =>
      'Open Settings → Integrations';

  @override
  String get catalogueDetailEpisodesErrorTitle => 'Unable to load episodes';

  @override
  String get catalogueDetailResetVariantAction => 'Reset to Default Layout';

  @override
  String get catalogueDetailActionError =>
      'Unable to complete Seerr action. Please try again.';

  @override
  String get catalogueDetailTooltipAddToWishlist => 'Add to Wishlist';

  @override
  String get catalogueDetailTooltipRemoveFromWishlist => 'Remove from Wishlist';

  @override
  String get catalogueDetailWishlistAddedSuccess =>
      'Added to your Seerr wishlist.';

  @override
  String get catalogueDetailWishlistRemovedSuccess =>
      'Removed from your Seerr wishlist.';

  @override
  String get catalogueDetailWishlistError =>
      'Could not update your Seerr wishlist. Please try again.';

  @override
  String get catalogueDetailActionWatchTrailer => 'Watch Trailer';

  @override
  String get catalogueDetailTooltipMuteTrailer => 'Mute trailer preview';

  @override
  String get catalogueDetailTooltipUnmuteTrailer => 'Unmute trailer preview';

  @override
  String get catalogueVpnSetupRequiredTitle => 'WireGuard VPN setup required';

  @override
  String get catalogueVpnSetupRequiredMessage =>
      'VPN mode is active without a configured WireGuard profile. All Seerr traffic is blocked until you configure a tunnel or switch to Web mode.';

  @override
  String get catalogueVpnDisconnectedTitle => 'WireGuard VPN disconnected';

  @override
  String get catalogueVpnDisconnectedMessage =>
      'Your WireGuard tunnel is currently disconnected. Connect the tunnel in Network & VPN or switch to Web mode to browse the catalogue.';

  @override
  String get catalogueMissingModeUrlTitle =>
      'Server URL required for active mode';

  @override
  String get catalogueMissingModeUrlMessage =>
      'No Seerr server URL is configured for the current transport mode. Edit your server URLs in Settings → Integrations.';

  @override
  String get catalogueOpenNetworkVpnAction => 'Open Network & VPN Settings';

  @override
  String catalogueDetailCreditsDirectorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Directors',
      one: 'Director',
    );
    return '$_temp0';
  }

  @override
  String catalogueDetailCreditsCreatorLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Creators',
      one: 'Creator',
    );
    return '$_temp0';
  }

  @override
  String catalogueDetailCreditsWriterLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Writers',
      one: 'Writer',
    );
    return '$_temp0';
  }

  @override
  String catalogueDetailCreditsStudioLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Studios',
      one: 'Studio',
    );
    return '$_temp0';
  }

  @override
  String catalogueDetailCreditsNetworkLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Networks',
      one: 'Network',
    );
    return '$_temp0';
  }

  @override
  String catalogueDetailCreditsOverflowMore(int count) {
    return '+$count more';
  }

  @override
  String get catalogueDetailCreditsCastTitle => 'Cast';

  @override
  String catalogueDetailCreditsCastRoleSemantics(String actor, String role) {
    return '$actor as $role';
  }
}
