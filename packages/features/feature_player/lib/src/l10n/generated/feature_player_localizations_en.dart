// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'feature_player_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class FeaturePlayerLocalizationsEn extends FeaturePlayerLocalizations {
  FeaturePlayerLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get playerTooltipBack => 'Close player';

  @override
  String get playerTooltipPlay => 'Play';

  @override
  String get playerTooltipPause => 'Pause';

  @override
  String get playerTooltipRewind10 => 'Rewind 10 seconds';

  @override
  String get playerTooltipForward10 => 'Forward 10 seconds';

  @override
  String get playerTooltipLock => 'Lock controls';

  @override
  String get playerTooltipUnlock => 'Unlock controls';

  @override
  String get playerTooltipPip => 'Picture-in-Picture';

  @override
  String get playerTooltipQuality => 'Stream quality';

  @override
  String get playerTooltipAudio => 'Audio tracks';

  @override
  String get playerTooltipSubtitles => 'Subtitles';

  @override
  String get playerTooltipMore => 'More options';

  @override
  String get playerTooltipPreviousEpisode => 'Previous episode';

  @override
  String get playerTooltipNextEpisode => 'Next episode';

  @override
  String get playerBufferingLabel => 'Loading video…';

  @override
  String get playerPopoverQualityTitle => 'Quality';

  @override
  String get playerQualitySectionTitle => 'Quality';

  @override
  String get playerVersionSectionTitle => 'Version';

  @override
  String get playerQualityAutoOriginal => 'Auto (Original)';

  @override
  String get playerQualityModeDirectPlay => 'Direct Play';

  @override
  String get playerQualityModeDirectStream => 'Direct Stream';

  @override
  String get playerQualityModeHlsTranscode => 'HLS Transcode';

  @override
  String playerVersionFallbackLabel(int index) {
    return 'Version $index';
  }

  @override
  String get playerNoticeQualitySwitchFailed =>
      'Couldn\'t switch quality. Restored previous stream.';

  @override
  String get playerNoticeVersionSwitchFailed =>
      'Couldn\'t switch version. Restored previous stream.';

  @override
  String get playerNoticeTranscodingNotPermitted =>
      'Transcoding is not allowed for this account. Restored previous stream.';

  @override
  String get playerNoticeQualityResetToAuto =>
      'Quality reset to Auto (Original) for this version.';

  @override
  String get playerNoticeDismissTooltip => 'Dismiss notice';

  @override
  String get playerQualityAutoDirectPlay => 'Auto (Direct Play)';

  @override
  String get playerQualityAutoDirectStream => 'Auto (Direct Stream)';

  @override
  String get playerQualityAutoHls => 'Auto (HLS)';

  @override
  String get playerPopoverAudioTitle => 'Audio';

  @override
  String get playerPopoverSubtitlesTitle => 'Subtitles';

  @override
  String get playerSubtitleOff => 'Off';

  @override
  String get playerTrackUnknownLanguage => 'Unknown language';

  @override
  String get playerTrackDefaultBadge => 'Default';

  @override
  String get playerTrackForcedBadge => 'Forced';

  @override
  String get playerTrackExternalBadge => 'External';

  @override
  String get playerPopoverMoreTitle => 'Playback Options';

  @override
  String get playerAspectRatioSectionTitle => 'Aspect Ratio';

  @override
  String get playerFitContain => 'Contain';

  @override
  String get playerFitCover => 'Cover / Fill';

  @override
  String get playerFitStretch => 'Stretch';

  @override
  String get playerSpeedSectionTitle => 'Playback Speed';

  @override
  String get playerSkipIntro => 'Skip Intro';

  @override
  String get playerSkipOutro => 'Skip Outro';

  @override
  String get playerSkipRecap => 'Skip Recap';

  @override
  String get playerUpNextHeading => 'Next Episode';

  @override
  String playerUpNextCountdown(int seconds) {
    return 'Playing in ${seconds}s';
  }

  @override
  String get playerUpNextPlayNow => 'Play Now';

  @override
  String get playerUpNextCancel => 'Cancel';

  @override
  String get playerControlsLockedMessage => 'Controls locked';

  @override
  String get playerControlsTapToUnlock => 'Tap to unlock';

  @override
  String get playerBrightnessSemantics => 'Screen brightness';

  @override
  String get playerVolumeSemantics => 'Media volume';

  @override
  String get playerErrorUnconfiguredTitle => 'Jellyfin not configured';

  @override
  String get playerErrorUnconfiguredMessage =>
      'Connect a Jellyfin server in Settings to stream videos.';

  @override
  String get playerErrorSessionExpiredTitle => 'Jellyfin session expired';

  @override
  String get playerErrorSessionExpiredMessage =>
      'Sign in to your Jellyfin server again in Settings to continue watching.';

  @override
  String get playerErrorNetworkTitle => 'Connection interrupted';

  @override
  String get playerErrorNetworkMessage =>
      'Unable to reach your Jellyfin server. Check your network connection and try again.';

  @override
  String get playerErrorPlaybackFailedTitle => 'Playback failed';

  @override
  String get playerErrorPlaybackFailedMessage =>
      'Openfin could not play this video stream. Try again or close the player.';

  @override
  String get playerActionRetry => 'Retry';

  @override
  String get playerActionClose => 'Close';

  @override
  String get playerActionOpenSettings => 'Open Settings';

  @override
  String get playerTooltipCast => 'Cast to device';

  @override
  String playerTooltipCastConnected(String deviceName) {
    return 'Casting to $deviceName';
  }

  @override
  String get playerCastPickerTitle => 'Cast to device';

  @override
  String get playerCastPickerCloseTooltip => 'Close Cast picker';

  @override
  String get playerCastPickerScanning => 'Searching for devices…';

  @override
  String get playerCastPickerEmptyTitle => 'No Cast devices found';

  @override
  String get playerCastPickerEmptyMessage =>
      'Make sure your TV or Chromecast is on the same Wi-Fi network and that Openfin has Local Network permission enabled in system settings.';

  @override
  String get playerCastPickerRescanButton => 'Rescan';

  @override
  String get playerCastPickerConnectedBadge => 'Connected';

  @override
  String get playerCastPickerConnectingBadge => 'Connecting…';

  @override
  String get playerCastPickerVolumeLabel => 'Volume';

  @override
  String get playerCastPickerDisconnectButton => 'Stop Casting';

  @override
  String get playerCastPickerAirPlayButton => 'AirPlay & Bluetooth Devices';

  @override
  String playerCastAmbientStatus(String deviceName) {
    return 'Casting to $deviceName';
  }

  @override
  String get playerCastVpnRelayBadge => 'Relaying via VPN';

  @override
  String get playerCastIosVpnForegroundBanner =>
      'Keep Openfin open in the foreground while casting over VPN so iOS doesn\'t pause the relay.';

  @override
  String get playerNoticeCastConnectionFailed =>
      'Couldn\'t connect to the Cast device. Continuing playback locally.';

  @override
  String get playerNoticeCastMediaLoadFailed =>
      'Couldn\'t load the stream on the Cast device. Resumed locally.';

  @override
  String get playerNoticeCastDisconnectedResumedLocally =>
      'Cast session ended. Resumed playback locally.';

  @override
  String get playerNoticeCastPermissionDenied =>
      'Local network permission is required to discover Cast devices.';

  @override
  String get playerNoticeCastDisabledResumedLocally =>
      'Video casting was disabled. Resumed playback locally.';

  @override
  String get playerNoticeCastUnavailableInVpnMode =>
      'Casting over WireGuard VPN is disabled. Enable Cast over WireGuard VPN in Settings → Modules & Feature Flags to cast in VPN mode.';

  @override
  String get playerNoticeCastDisconnectedForVpnMode =>
      'WireGuard VPN mode enabled. Disconnected Cast session and resumed playback locally.';

  @override
  String get playerNoticeCastVpnRelayDisabledResumedLocally =>
      'Cast over WireGuard VPN was disabled. Disconnected Cast session and resumed playback locally.';

  @override
  String get playerNoticeCastDisconnectedForTransportSwitch =>
      'Network transport mode changed. Disconnected Cast session and resumed playback locally.';

  @override
  String get playerNoticeCastVpnRelayNoLocalNetwork =>
      'Connect to the same Wi-Fi network as your TV or Chromecast to cast while WireGuard VPN is active.';

  @override
  String get playerNoticeCastVpnRelayUnavailable =>
      'VPN Cast relay is unavailable in this build. Continuing playback locally.';

  @override
  String get playerNoticeCastVpnRelayStartFailed =>
      'Local VPN Cast relay was interrupted or couldn\'t start. Resumed playback locally.';

  @override
  String get trailerPlayerBadgeLabel => 'Trailer';

  @override
  String get trailerPlayerLoadingLabel => 'Loading trailer…';

  @override
  String get trailerTooltipMute => 'Mute trailer';

  @override
  String get trailerTooltipUnmute => 'Unmute trailer';

  @override
  String get trailerActionOpenExternally => 'Open Externally';

  @override
  String get trailerErrorUnavailableTitle => 'Trailer playback unavailable';

  @override
  String get trailerErrorUnavailableMessage =>
      'Openfin could not play this trailer in-app. Try again or open it externally.';

  @override
  String get trailerErrorRestrictedTitle => 'Trailer restricted';

  @override
  String get trailerErrorRestrictedMessage =>
      'This trailer cannot be played in-app due to provider restrictions. You can open it externally instead.';

  @override
  String get trailerErrorNetworkTitle => 'Connection interrupted';

  @override
  String get trailerErrorNetworkMessage =>
      'Unable to load this trailer. Check your network connection and try again.';

  @override
  String get trailerErrorUnauthorizedTitle => 'Server authorization required';

  @override
  String get trailerErrorUnauthorizedMessage =>
      'Your Jellyfin session could not be authorized for this local trailer. Check your server credentials in Settings or try again.';

  @override
  String get trailerErrorExternalLaunchFailedTitle =>
      'Could not open externally';

  @override
  String get trailerErrorExternalLaunchFailedMessage =>
      'No compatible external app or web browser was found to open this trailer link.';
}
