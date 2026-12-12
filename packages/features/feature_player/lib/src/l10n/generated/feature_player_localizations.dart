import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'feature_player_localizations_en.dart';
import 'feature_player_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of FeaturePlayerLocalizations
/// returned by `FeaturePlayerLocalizations.of(context)`.
///
/// Applications need to include `FeaturePlayerLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/feature_player_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: FeaturePlayerLocalizations.localizationsDelegates,
///   supportedLocales: FeaturePlayerLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the FeaturePlayerLocalizations.supportedLocales
/// property.
abstract class FeaturePlayerLocalizations {
  FeaturePlayerLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static FeaturePlayerLocalizations of(BuildContext context) {
    return Localizations.of<FeaturePlayerLocalizations>(
      context,
      FeaturePlayerLocalizations,
    )!;
  }

  static const LocalizationsDelegate<FeaturePlayerLocalizations> delegate =
      _FeaturePlayerLocalizationsDelegate();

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

  /// No description provided for @playerTooltipBack.
  ///
  /// In en, this message translates to:
  /// **'Close player'**
  String get playerTooltipBack;

  /// No description provided for @playerTooltipPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playerTooltipPlay;

  /// No description provided for @playerTooltipPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get playerTooltipPause;

  /// No description provided for @playerTooltipRewind10.
  ///
  /// In en, this message translates to:
  /// **'Rewind 10 seconds'**
  String get playerTooltipRewind10;

  /// No description provided for @playerTooltipForward10.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get playerTooltipForward10;

  /// No description provided for @playerTooltipLock.
  ///
  /// In en, this message translates to:
  /// **'Lock controls'**
  String get playerTooltipLock;

  /// No description provided for @playerTooltipUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock controls'**
  String get playerTooltipUnlock;

  /// No description provided for @playerTooltipPip.
  ///
  /// In en, this message translates to:
  /// **'Picture-in-Picture'**
  String get playerTooltipPip;

  /// No description provided for @playerTooltipQuality.
  ///
  /// In en, this message translates to:
  /// **'Stream quality'**
  String get playerTooltipQuality;

  /// No description provided for @playerTooltipAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio tracks'**
  String get playerTooltipAudio;

  /// No description provided for @playerTooltipSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get playerTooltipSubtitles;

  /// No description provided for @playerTooltipMore.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get playerTooltipMore;

  /// No description provided for @playerTooltipPreviousEpisode.
  ///
  /// In en, this message translates to:
  /// **'Previous episode'**
  String get playerTooltipPreviousEpisode;

  /// No description provided for @playerTooltipNextEpisode.
  ///
  /// In en, this message translates to:
  /// **'Next episode'**
  String get playerTooltipNextEpisode;

  /// No description provided for @playerBufferingLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading video…'**
  String get playerBufferingLabel;

  /// No description provided for @playerPopoverQualityTitle.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get playerPopoverQualityTitle;

  /// No description provided for @playerQualitySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get playerQualitySectionTitle;

  /// No description provided for @playerVersionSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get playerVersionSectionTitle;

  /// No description provided for @playerQualityAutoOriginal.
  ///
  /// In en, this message translates to:
  /// **'Auto (Original)'**
  String get playerQualityAutoOriginal;

  /// No description provided for @playerQualityModeDirectPlay.
  ///
  /// In en, this message translates to:
  /// **'Direct Play'**
  String get playerQualityModeDirectPlay;

  /// No description provided for @playerQualityModeDirectStream.
  ///
  /// In en, this message translates to:
  /// **'Direct Stream'**
  String get playerQualityModeDirectStream;

  /// No description provided for @playerQualityModeHlsTranscode.
  ///
  /// In en, this message translates to:
  /// **'HLS Transcode'**
  String get playerQualityModeHlsTranscode;

  /// No description provided for @playerVersionFallbackLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {index}'**
  String playerVersionFallbackLabel(int index);

  /// No description provided for @playerNoticeQualitySwitchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t switch quality. Restored previous stream.'**
  String get playerNoticeQualitySwitchFailed;

  /// No description provided for @playerNoticeVersionSwitchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t switch version. Restored previous stream.'**
  String get playerNoticeVersionSwitchFailed;

  /// No description provided for @playerNoticeTranscodingNotPermitted.
  ///
  /// In en, this message translates to:
  /// **'Transcoding is not allowed for this account. Restored previous stream.'**
  String get playerNoticeTranscodingNotPermitted;

  /// No description provided for @playerNoticeQualityResetToAuto.
  ///
  /// In en, this message translates to:
  /// **'Quality reset to Auto (Original) for this version.'**
  String get playerNoticeQualityResetToAuto;

  /// No description provided for @playerNoticeDismissTooltip.
  ///
  /// In en, this message translates to:
  /// **'Dismiss notice'**
  String get playerNoticeDismissTooltip;

  /// No description provided for @playerQualityAutoDirectPlay.
  ///
  /// In en, this message translates to:
  /// **'Auto (Direct Play)'**
  String get playerQualityAutoDirectPlay;

  /// No description provided for @playerQualityAutoDirectStream.
  ///
  /// In en, this message translates to:
  /// **'Auto (Direct Stream)'**
  String get playerQualityAutoDirectStream;

  /// No description provided for @playerQualityAutoHls.
  ///
  /// In en, this message translates to:
  /// **'Auto (HLS)'**
  String get playerQualityAutoHls;

  /// No description provided for @playerPopoverAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get playerPopoverAudioTitle;

  /// No description provided for @playerPopoverSubtitlesTitle.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get playerPopoverSubtitlesTitle;

  /// No description provided for @playerSubtitleOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get playerSubtitleOff;

  /// No description provided for @playerTrackUnknownLanguage.
  ///
  /// In en, this message translates to:
  /// **'Unknown language'**
  String get playerTrackUnknownLanguage;

  /// No description provided for @playerTrackDefaultBadge.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get playerTrackDefaultBadge;

  /// No description provided for @playerTrackForcedBadge.
  ///
  /// In en, this message translates to:
  /// **'Forced'**
  String get playerTrackForcedBadge;

  /// No description provided for @playerTrackExternalBadge.
  ///
  /// In en, this message translates to:
  /// **'External'**
  String get playerTrackExternalBadge;

  /// No description provided for @playerPopoverMoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Playback Options'**
  String get playerPopoverMoreTitle;

  /// No description provided for @playerAspectRatioSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Aspect Ratio'**
  String get playerAspectRatioSectionTitle;

  /// No description provided for @playerFitContain.
  ///
  /// In en, this message translates to:
  /// **'Contain'**
  String get playerFitContain;

  /// No description provided for @playerFitCover.
  ///
  /// In en, this message translates to:
  /// **'Cover / Fill'**
  String get playerFitCover;

  /// No description provided for @playerFitStretch.
  ///
  /// In en, this message translates to:
  /// **'Stretch'**
  String get playerFitStretch;

  /// No description provided for @playerSpeedSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Playback Speed'**
  String get playerSpeedSectionTitle;

  /// No description provided for @playerSkipIntro.
  ///
  /// In en, this message translates to:
  /// **'Skip Intro'**
  String get playerSkipIntro;

  /// No description provided for @playerSkipOutro.
  ///
  /// In en, this message translates to:
  /// **'Skip Outro'**
  String get playerSkipOutro;

  /// No description provided for @playerSkipRecap.
  ///
  /// In en, this message translates to:
  /// **'Skip Recap'**
  String get playerSkipRecap;

  /// No description provided for @playerUpNextHeading.
  ///
  /// In en, this message translates to:
  /// **'Next Episode'**
  String get playerUpNextHeading;

  /// No description provided for @playerUpNextCountdown.
  ///
  /// In en, this message translates to:
  /// **'Playing in {seconds}s'**
  String playerUpNextCountdown(int seconds);

  /// No description provided for @playerUpNextPlayNow.
  ///
  /// In en, this message translates to:
  /// **'Play Now'**
  String get playerUpNextPlayNow;

  /// No description provided for @playerUpNextCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get playerUpNextCancel;

  /// No description provided for @playerControlsLockedMessage.
  ///
  /// In en, this message translates to:
  /// **'Controls locked'**
  String get playerControlsLockedMessage;

  /// No description provided for @playerControlsTapToUnlock.
  ///
  /// In en, this message translates to:
  /// **'Tap to unlock'**
  String get playerControlsTapToUnlock;

  /// No description provided for @playerBrightnessSemantics.
  ///
  /// In en, this message translates to:
  /// **'Screen brightness'**
  String get playerBrightnessSemantics;

  /// No description provided for @playerVolumeSemantics.
  ///
  /// In en, this message translates to:
  /// **'Media volume'**
  String get playerVolumeSemantics;

  /// No description provided for @playerErrorUnconfiguredTitle.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin not configured'**
  String get playerErrorUnconfiguredTitle;

  /// No description provided for @playerErrorUnconfiguredMessage.
  ///
  /// In en, this message translates to:
  /// **'Connect a Jellyfin server in Settings to stream videos.'**
  String get playerErrorUnconfiguredMessage;

  /// No description provided for @playerErrorSessionExpiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin session expired'**
  String get playerErrorSessionExpiredTitle;

  /// No description provided for @playerErrorSessionExpiredMessage.
  ///
  /// In en, this message translates to:
  /// **'Sign in to your Jellyfin server again in Settings to continue watching.'**
  String get playerErrorSessionExpiredMessage;

  /// No description provided for @playerErrorNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection interrupted'**
  String get playerErrorNetworkTitle;

  /// No description provided for @playerErrorNetworkMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to reach your Jellyfin server. Check your network connection and try again.'**
  String get playerErrorNetworkMessage;

  /// No description provided for @playerErrorPlaybackFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Playback failed'**
  String get playerErrorPlaybackFailedTitle;

  /// No description provided for @playerErrorPlaybackFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Openfin could not play this video stream. Try again or close the player.'**
  String get playerErrorPlaybackFailedMessage;

  /// No description provided for @playerActionRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get playerActionRetry;

  /// No description provided for @playerActionClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get playerActionClose;

  /// No description provided for @playerActionOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get playerActionOpenSettings;
}

class _FeaturePlayerLocalizationsDelegate
    extends LocalizationsDelegate<FeaturePlayerLocalizations> {
  const _FeaturePlayerLocalizationsDelegate();

  @override
  Future<FeaturePlayerLocalizations> load(Locale locale) {
    return SynchronousFuture<FeaturePlayerLocalizations>(
      lookupFeaturePlayerLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_FeaturePlayerLocalizationsDelegate old) => false;
}

FeaturePlayerLocalizations lookupFeaturePlayerLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return FeaturePlayerLocalizationsEn();
    case 'fr':
      return FeaturePlayerLocalizationsFr();
  }

  throw FlutterError(
    'FeaturePlayerLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
