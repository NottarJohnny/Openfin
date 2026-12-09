import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'feature_series_localizations_en.dart';
import 'feature_series_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of FeatureSeriesLocalizations
/// returned by `FeatureSeriesLocalizations.of(context)`.
///
/// Applications need to include `FeatureSeriesLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/feature_series_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: FeatureSeriesLocalizations.localizationsDelegates,
///   supportedLocales: FeatureSeriesLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the FeatureSeriesLocalizations.supportedLocales
/// property.
abstract class FeatureSeriesLocalizations {
  FeatureSeriesLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static FeatureSeriesLocalizations of(BuildContext context) {
    return Localizations.of<FeatureSeriesLocalizations>(
      context,
      FeatureSeriesLocalizations,
    )!;
  }

  static const LocalizationsDelegate<FeatureSeriesLocalizations> delegate =
      _FeatureSeriesLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @seriesHeaderTitle.
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get seriesHeaderTitle;

  /// No description provided for @seriesLibraryAllLabel.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get seriesLibraryAllLabel;

  /// No description provided for @seriesFilterButtonTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sort and filter series'**
  String get seriesFilterButtonTooltip;

  /// No description provided for @seriesSearchToggleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search series'**
  String get seriesSearchToggleTooltip;

  /// No description provided for @seriesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search series...'**
  String get seriesSearchHint;

  /// No description provided for @seriesSearchClearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get seriesSearchClearTooltip;

  /// No description provided for @seriesFilterDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort & Filter'**
  String get seriesFilterDialogTitle;

  /// No description provided for @seriesFilterCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close filters'**
  String get seriesFilterCloseTooltip;

  /// No description provided for @seriesFilterSortSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort By'**
  String get seriesFilterSortSectionTitle;

  /// No description provided for @seriesFilterSortTitleAsc.
  ///
  /// In en, this message translates to:
  /// **'Title (A–Z)'**
  String get seriesFilterSortTitleAsc;

  /// No description provided for @seriesFilterSortTitleDesc.
  ///
  /// In en, this message translates to:
  /// **'Title (Z–A)'**
  String get seriesFilterSortTitleDesc;

  /// No description provided for @seriesFilterSortDateAddedDesc.
  ///
  /// In en, this message translates to:
  /// **'Date Added (Newest)'**
  String get seriesFilterSortDateAddedDesc;

  /// No description provided for @seriesFilterSortDateAddedAsc.
  ///
  /// In en, this message translates to:
  /// **'Date Added (Oldest)'**
  String get seriesFilterSortDateAddedAsc;

  /// No description provided for @seriesFilterSortPremiereDateDesc.
  ///
  /// In en, this message translates to:
  /// **'Premiere Date (Newest)'**
  String get seriesFilterSortPremiereDateDesc;

  /// No description provided for @seriesFilterSortPremiereDateAsc.
  ///
  /// In en, this message translates to:
  /// **'Premiere Date (Oldest)'**
  String get seriesFilterSortPremiereDateAsc;

  /// No description provided for @seriesFilterSortRatingDesc.
  ///
  /// In en, this message translates to:
  /// **'Rating (Highest)'**
  String get seriesFilterSortRatingDesc;

  /// No description provided for @seriesFilterSortRatingAsc.
  ///
  /// In en, this message translates to:
  /// **'Rating (Lowest)'**
  String get seriesFilterSortRatingAsc;

  /// No description provided for @seriesFilterGenreSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get seriesFilterGenreSectionTitle;

  /// No description provided for @seriesFilterGenreAllOption.
  ///
  /// In en, this message translates to:
  /// **'All Genres'**
  String get seriesFilterGenreAllOption;

  /// No description provided for @seriesFilterGenreLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading genres...'**
  String get seriesFilterGenreLoading;

  /// No description provided for @seriesFilterGenreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Genres are currently unavailable.'**
  String get seriesFilterGenreUnavailable;

  /// No description provided for @seriesFilterGenreRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get seriesFilterGenreRetryAction;

  /// No description provided for @seriesFilterWatchedSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Watched Status'**
  String get seriesFilterWatchedSectionTitle;

  /// No description provided for @seriesFilterWatchedAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get seriesFilterWatchedAll;

  /// No description provided for @seriesFilterWatchedUnwatched.
  ///
  /// In en, this message translates to:
  /// **'Unwatched'**
  String get seriesFilterWatchedUnwatched;

  /// No description provided for @seriesFilterWatchedPlayed.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get seriesFilterWatchedPlayed;

  /// No description provided for @seriesFilterFavoritesOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites Only'**
  String get seriesFilterFavoritesOnlyTitle;

  /// No description provided for @seriesFilterFavoritesOnlySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show only series marked as favorites on Jellyfin.'**
  String get seriesFilterFavoritesOnlySubtitle;

  /// No description provided for @seriesFilterResetAction.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get seriesFilterResetAction;

  /// No description provided for @seriesFilterApplyAction.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get seriesFilterApplyAction;

  /// No description provided for @seriesPosterWatchedBadge.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get seriesPosterWatchedBadge;

  /// No description provided for @seriesPosterRatingSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'Community rating {rating}'**
  String seriesPosterRatingSemanticLabel(String rating);

  /// No description provided for @seriesPosterUnplayedEpisodesSemanticLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unplayed episode} other{{count} unplayed episodes}}'**
  String seriesPosterUnplayedEpisodesSemanticLabel(int count);

  /// No description provided for @seriesPaginationLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading more series...'**
  String get seriesPaginationLoading;

  /// No description provided for @seriesPaginationError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load more series.'**
  String get seriesPaginationError;

  /// No description provided for @seriesPaginationRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get seriesPaginationRetryAction;

  /// No description provided for @seriesDetailCloseLabel.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get seriesDetailCloseLabel;

  /// No description provided for @seriesDetailCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close series preview'**
  String get seriesDetailCloseTooltip;

  /// No description provided for @seriesDetailUnrated.
  ///
  /// In en, this message translates to:
  /// **'Unrated'**
  String get seriesDetailUnrated;

  /// No description provided for @seriesDetailNoOverview.
  ///
  /// In en, this message translates to:
  /// **'No synopsis is available for this series.'**
  String get seriesDetailNoOverview;

  /// No description provided for @seriesDetailStatusContinuing.
  ///
  /// In en, this message translates to:
  /// **'Continuing'**
  String get seriesDetailStatusContinuing;

  /// No description provided for @seriesDetailStatusEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get seriesDetailStatusEnded;

  /// No description provided for @seriesDetailYearRange.
  ///
  /// In en, this message translates to:
  /// **'{startYear}–{endYear}'**
  String seriesDetailYearRange(int startYear, int endYear);

  /// No description provided for @seriesDetailYearRangeOngoing.
  ///
  /// In en, this message translates to:
  /// **'{startYear}–'**
  String seriesDetailYearRangeOngoing(int startYear);

  /// No description provided for @seriesDetailStatusWatched.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get seriesDetailStatusWatched;

  /// No description provided for @seriesDetailUnplayedEpisodesSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unplayed episode} other{{count} unplayed episodes}}'**
  String seriesDetailUnplayedEpisodesSummary(int count);

  /// No description provided for @seriesDetailPreviewNotice.
  ///
  /// In en, this message translates to:
  /// **'Preview container — full Series Detail view with seasons, episodes, cast, and playback actions arrives in an upcoming update.'**
  String get seriesDetailPreviewNotice;

  /// No description provided for @seriesUnconfiguredTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect Jellyfin to Browse Series'**
  String get seriesUnconfiguredTitle;

  /// No description provided for @seriesUnconfiguredMessage.
  ///
  /// In en, this message translates to:
  /// **'Configure your Jellyfin server in Settings to browse, search, and filter your TV series libraries.'**
  String get seriesUnconfiguredMessage;

  /// No description provided for @seriesOpenIntegrationsAction.
  ///
  /// In en, this message translates to:
  /// **'Open Integrations'**
  String get seriesOpenIntegrationsAction;

  /// No description provided for @seriesAuthExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin Session Expired'**
  String get seriesAuthExpiredTitle;

  /// No description provided for @seriesAuthExpiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Your Jellyfin session is no longer valid or lacks permission. Sign in again in Settings to continue browsing.'**
  String get seriesAuthExpiredMessage;

  /// No description provided for @seriesReauthenticateAction.
  ///
  /// In en, this message translates to:
  /// **'Re-authenticate Jellyfin'**
  String get seriesReauthenticateAction;

  /// No description provided for @seriesErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Unable to Load Series'**
  String get seriesErrorTitle;

  /// No description provided for @seriesErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'Your Jellyfin server could not be reached. Check your network connection and server status.'**
  String get seriesErrorOffline;

  /// No description provided for @seriesErrorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The Jellyfin server took too long to respond. Please try again.'**
  String get seriesErrorTimeout;

  /// No description provided for @seriesErrorTls.
  ///
  /// In en, this message translates to:
  /// **'Secure HTTPS verification failed for your Jellyfin server certificate.'**
  String get seriesErrorTls;

  /// No description provided for @seriesErrorUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin returned an unexpected response while loading series.'**
  String get seriesErrorUnexpected;

  /// No description provided for @seriesRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get seriesRetryAction;

  /// No description provided for @seriesEmptyLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'No Series Found'**
  String get seriesEmptyLibraryTitle;

  /// No description provided for @seriesEmptyLibraryMessage.
  ///
  /// In en, this message translates to:
  /// **'No TV series were found in this Jellyfin library yet.'**
  String get seriesEmptyLibraryMessage;

  /// No description provided for @seriesRefreshAction.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get seriesRefreshAction;

  /// No description provided for @seriesEmptyMatchesTitle.
  ///
  /// In en, this message translates to:
  /// **'No Matching Series'**
  String get seriesEmptyMatchesTitle;

  /// No description provided for @seriesEmptyMatchesMessage.
  ///
  /// In en, this message translates to:
  /// **'No series match your active search or filter criteria.'**
  String get seriesEmptyMatchesMessage;

  /// No description provided for @seriesClearFiltersAction.
  ///
  /// In en, this message translates to:
  /// **'Clear Filters'**
  String get seriesClearFiltersAction;

  /// No description provided for @seriesClearSearchAction.
  ///
  /// In en, this message translates to:
  /// **'Clear Search'**
  String get seriesClearSearchAction;
}

class _FeatureSeriesLocalizationsDelegate
    extends LocalizationsDelegate<FeatureSeriesLocalizations> {
  const _FeatureSeriesLocalizationsDelegate();

  @override
  Future<FeatureSeriesLocalizations> load(Locale locale) {
    return SynchronousFuture<FeatureSeriesLocalizations>(
      lookupFeatureSeriesLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_FeatureSeriesLocalizationsDelegate old) => false;
}

FeatureSeriesLocalizations lookupFeatureSeriesLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return FeatureSeriesLocalizationsEn();
    case 'fr':
      return FeatureSeriesLocalizationsFr();
  }

  throw FlutterError(
    'FeatureSeriesLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
