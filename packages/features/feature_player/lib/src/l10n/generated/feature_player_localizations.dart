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

  /// No description provided for @playerTooltipCast.
  ///
  /// In en, this message translates to:
  /// **'Cast to device'**
  String get playerTooltipCast;

  /// No description provided for @playerTooltipCastConnected.
  ///
  /// In en, this message translates to:
  /// **'Casting to {deviceName}'**
  String playerTooltipCastConnected(String deviceName);

  /// No description provided for @playerCastPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Cast to device'**
  String get playerCastPickerTitle;

  /// No description provided for @playerCastPickerCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close Cast picker'**
  String get playerCastPickerCloseTooltip;

  /// No description provided for @playerCastPickerScanning.
  ///
  /// In en, this message translates to:
  /// **'Searching for devices…'**
  String get playerCastPickerScanning;

  /// No description provided for @playerCastPickerEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Cast devices found'**
  String get playerCastPickerEmptyTitle;

  /// No description provided for @playerCastPickerEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Make sure your TV or Chromecast is on the same Wi-Fi network and that Openfin has Local Network permission enabled in system settings.'**
  String get playerCastPickerEmptyMessage;

  /// No description provided for @playerCastPickerRescanButton.
  ///
  /// In en, this message translates to:
  /// **'Rescan'**
  String get playerCastPickerRescanButton;

  /// No description provided for @playerCastPickerConnectedBadge.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get playerCastPickerConnectedBadge;

  /// No description provided for @playerCastPickerConnectingBadge.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get playerCastPickerConnectingBadge;

  /// No description provided for @playerCastPickerVolumeLabel.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get playerCastPickerVolumeLabel;

  /// No description provided for @playerCastPickerDisconnectButton.
  ///
  /// In en, this message translates to:
  /// **'Stop Casting'**
  String get playerCastPickerDisconnectButton;

  /// No description provided for @playerCastPickerAirPlayButton.
  ///
  /// In en, this message translates to:
  /// **'AirPlay & Bluetooth Devices'**
  String get playerCastPickerAirPlayButton;

  /// No description provided for @playerCastAmbientStatus.
  ///
  /// In en, this message translates to:
  /// **'Casting to {deviceName}'**
  String playerCastAmbientStatus(String deviceName);

  /// No description provided for @playerCastVpnRelayBadge.
  ///
  /// In en, this message translates to:
  /// **'Relaying via VPN'**
  String get playerCastVpnRelayBadge;

  /// No description provided for @playerCastIosVpnForegroundBanner.
  ///
  /// In en, this message translates to:
  /// **'Keep Openfin open in the foreground while casting over VPN so iOS doesn\'t pause the relay.'**
  String get playerCastIosVpnForegroundBanner;

  /// No description provided for @playerNoticeCastConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect to the Cast device. Continuing playback locally.'**
  String get playerNoticeCastConnectionFailed;

  /// No description provided for @playerNoticeCastMediaLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the stream on the Cast device. Resumed locally.'**
  String get playerNoticeCastMediaLoadFailed;

  /// No description provided for @playerNoticeCastDisconnectedResumedLocally.
  ///
  /// In en, this message translates to:
  /// **'Cast session ended. Resumed playback locally.'**
  String get playerNoticeCastDisconnectedResumedLocally;

  /// No description provided for @playerNoticeCastPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Local network permission is required to discover Cast devices.'**
  String get playerNoticeCastPermissionDenied;

  /// No description provided for @playerNoticeCastDisabledResumedLocally.
  ///
  /// In en, this message translates to:
  /// **'Video casting was disabled. Resumed playback locally.'**
  String get playerNoticeCastDisabledResumedLocally;

  /// No description provided for @playerNoticeCastUnavailableInVpnMode.
  ///
  /// In en, this message translates to:
  /// **'Casting over WireGuard VPN is disabled. Enable Cast over WireGuard VPN in Settings → Modules & Feature Flags to cast in VPN mode.'**
  String get playerNoticeCastUnavailableInVpnMode;

  /// No description provided for @playerNoticeCastDisconnectedForVpnMode.
  ///
  /// In en, this message translates to:
  /// **'WireGuard VPN mode enabled. Disconnected Cast session and resumed playback locally.'**
  String get playerNoticeCastDisconnectedForVpnMode;

  /// No description provided for @playerNoticeCastVpnRelayDisabledResumedLocally.
  ///
  /// In en, this message translates to:
  /// **'Cast over WireGuard VPN was disabled. Disconnected Cast session and resumed playback locally.'**
  String get playerNoticeCastVpnRelayDisabledResumedLocally;

  /// No description provided for @playerNoticeCastDisconnectedForTransportSwitch.
  ///
  /// In en, this message translates to:
  /// **'Network transport mode changed. Disconnected Cast session and resumed playback locally.'**
  String get playerNoticeCastDisconnectedForTransportSwitch;

  /// No description provided for @playerNoticeCastVpnRelayNoLocalNetwork.
  ///
  /// In en, this message translates to:
  /// **'Connect to the same Wi-Fi network as your TV or Chromecast to cast while WireGuard VPN is active.'**
  String get playerNoticeCastVpnRelayNoLocalNetwork;

  /// No description provided for @playerNoticeCastVpnRelayUnavailable.
  ///
  /// In en, this message translates to:
  /// **'VPN Cast relay is unavailable in this build. Continuing playback locally.'**
  String get playerNoticeCastVpnRelayUnavailable;

  /// No description provided for @playerNoticeCastVpnRelayStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Local VPN Cast relay was interrupted or couldn\'t start. Resumed playback locally.'**
  String get playerNoticeCastVpnRelayStartFailed;

  /// No description provided for @trailerPlayerBadgeLabel.
  ///
  /// In en, this message translates to:
  /// **'Trailer'**
  String get trailerPlayerBadgeLabel;

  /// No description provided for @trailerPlayerLoadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading trailer…'**
  String get trailerPlayerLoadingLabel;

  /// No description provided for @trailerTooltipMute.
  ///
  /// In en, this message translates to:
  /// **'Mute trailer'**
  String get trailerTooltipMute;

  /// No description provided for @trailerTooltipUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute trailer'**
  String get trailerTooltipUnmute;

  /// No description provided for @trailerActionOpenExternally.
  ///
  /// In en, this message translates to:
  /// **'Open Externally'**
  String get trailerActionOpenExternally;

  /// No description provided for @trailerErrorUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Trailer playback unavailable'**
  String get trailerErrorUnavailableTitle;

  /// No description provided for @trailerErrorUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'Openfin could not play this trailer in-app. Try again or open it externally.'**
  String get trailerErrorUnavailableMessage;

  /// No description provided for @trailerErrorRestrictedTitle.
  ///
  /// In en, this message translates to:
  /// **'Trailer restricted'**
  String get trailerErrorRestrictedTitle;

  /// No description provided for @trailerErrorRestrictedMessage.
  ///
  /// In en, this message translates to:
  /// **'This trailer cannot be played in-app due to provider restrictions. You can open it externally instead.'**
  String get trailerErrorRestrictedMessage;

  /// No description provided for @trailerErrorNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection interrupted'**
  String get trailerErrorNetworkTitle;

  /// No description provided for @trailerErrorNetworkMessage.
  ///
  /// In en, this message translates to:
  /// **'Unable to load this trailer. Check your network connection and try again.'**
  String get trailerErrorNetworkMessage;

  /// No description provided for @trailerErrorUnauthorizedTitle.
  ///
  /// In en, this message translates to:
  /// **'Server authorization required'**
  String get trailerErrorUnauthorizedTitle;

  /// No description provided for @trailerErrorUnauthorizedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your Jellyfin session could not be authorized for this local trailer. Check your server credentials in Settings or try again.'**
  String get trailerErrorUnauthorizedMessage;

  /// No description provided for @trailerErrorExternalLaunchFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not open externally'**
  String get trailerErrorExternalLaunchFailedTitle;

  /// No description provided for @trailerErrorExternalLaunchFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'No compatible external app or web browser was found to open this trailer link.'**
  String get trailerErrorExternalLaunchFailedMessage;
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
