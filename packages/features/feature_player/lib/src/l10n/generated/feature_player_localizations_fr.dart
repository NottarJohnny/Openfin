// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'feature_player_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class FeaturePlayerLocalizationsFr extends FeaturePlayerLocalizations {
  FeaturePlayerLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get playerTooltipBack => 'Fermer le lecteur';

  @override
  String get playerTooltipPlay => 'Lecture';

  @override
  String get playerTooltipPause => 'Pause';

  @override
  String get playerTooltipRewind10 => 'Reculer de 10 secondes';

  @override
  String get playerTooltipForward10 => 'Avancer de 10 secondes';

  @override
  String get playerTooltipLock => 'Verrouiller les contrôles';

  @override
  String get playerTooltipUnlock => 'Déverrouiller les contrôles';

  @override
  String get playerTooltipPip => 'Image dans l\'image';

  @override
  String get playerTooltipQuality => 'Qualité du flux';

  @override
  String get playerTooltipAudio => 'Pistes audio';

  @override
  String get playerTooltipSubtitles => 'Sous-titres';

  @override
  String get playerTooltipMore => 'Plus d\'options';

  @override
  String get playerTooltipPreviousEpisode => 'Épisode précédent';

  @override
  String get playerTooltipNextEpisode => 'Épisode suivant';

  @override
  String get playerBufferingLabel => 'Chargement de la vidéo…';

  @override
  String get playerPopoverQualityTitle => 'Qualité';

  @override
  String get playerQualitySectionTitle => 'Qualité';

  @override
  String get playerVersionSectionTitle => 'Version';

  @override
  String get playerQualityAutoOriginal => 'Auto (Original)';

  @override
  String get playerQualityModeDirectPlay => 'Lecture directe';

  @override
  String get playerQualityModeDirectStream => 'Flux direct';

  @override
  String get playerQualityModeHlsTranscode => 'Transcodage HLS';

  @override
  String playerVersionFallbackLabel(int index) {
    return 'Version $index';
  }

  @override
  String get playerNoticeQualitySwitchFailed =>
      'Impossible de changer la qualité. Flux précédent restauré.';

  @override
  String get playerNoticeVersionSwitchFailed =>
      'Impossible de changer de version. Flux précédent restauré.';

  @override
  String get playerNoticeTranscodingNotPermitted =>
      'Le transcodage n\'est pas autorisé pour ce compte. Flux précédent restauré.';

  @override
  String get playerNoticeQualityResetToAuto =>
      'Qualité réinitialisée sur Auto (Original) pour cette version.';

  @override
  String get playerNoticeDismissTooltip => 'Fermer la notification';

  @override
  String get playerQualityAutoDirectPlay => 'Auto (Lecture directe)';

  @override
  String get playerQualityAutoDirectStream => 'Auto (Flux direct)';

  @override
  String get playerQualityAutoHls => 'Auto (HLS)';

  @override
  String get playerPopoverAudioTitle => 'Audio';

  @override
  String get playerPopoverSubtitlesTitle => 'Sous-titres';

  @override
  String get playerSubtitleOff => 'Désactivés';

  @override
  String get playerTrackUnknownLanguage => 'Langue inconnue';

  @override
  String get playerTrackDefaultBadge => 'Par défaut';

  @override
  String get playerTrackForcedBadge => 'Forcés';

  @override
  String get playerTrackExternalBadge => 'Externe';

  @override
  String get playerPopoverMoreTitle => 'Options de lecture';

  @override
  String get playerAspectRatioSectionTitle => 'Format d\'image';

  @override
  String get playerFitContain => 'Ajuster';

  @override
  String get playerFitCover => 'Remplir';

  @override
  String get playerFitStretch => 'Étirer';

  @override
  String get playerSpeedSectionTitle => 'Vitesse de lecture';

  @override
  String get playerSkipIntro => 'Passer l\'intro';

  @override
  String get playerSkipOutro => 'Passer le générique';

  @override
  String get playerSkipRecap => 'Passer le récapitulatif';

  @override
  String get playerUpNextHeading => 'Épisode suivant';

  @override
  String playerUpNextCountdown(int seconds) {
    return 'Lecture dans $seconds s';
  }

  @override
  String get playerUpNextPlayNow => 'Lire maintenant';

  @override
  String get playerUpNextCancel => 'Annuler';

  @override
  String get playerControlsLockedMessage => 'Contrôles verrouillés';

  @override
  String get playerControlsTapToUnlock => 'Appuyer pour déverrouiller';

  @override
  String get playerBrightnessSemantics => 'Luminosité de l\'écran';

  @override
  String get playerVolumeSemantics => 'Volume multimédia';

  @override
  String get playerErrorUnconfiguredTitle => 'Jellyfin non configuré';

  @override
  String get playerErrorUnconfiguredMessage =>
      'Connectez un serveur Jellyfin dans les Paramètres pour lire vos vidéos.';

  @override
  String get playerErrorSessionExpiredTitle => 'Session Jellyfin expirée';

  @override
  String get playerErrorSessionExpiredMessage =>
      'Reconnectez-vous à votre serveur Jellyfin dans les Paramètres pour continuer la lecture.';

  @override
  String get playerErrorNetworkTitle => 'Connexion interrompue';

  @override
  String get playerErrorNetworkMessage =>
      'Impossible de joindre votre serveur Jellyfin. Vérifiez votre connexion réseau et réessayez.';

  @override
  String get playerErrorPlaybackFailedTitle => 'Échec de la lecture';

  @override
  String get playerErrorPlaybackFailedMessage =>
      'Openfin n\'a pas pu lire ce flux vidéo. Réessayez ou fermez le lecteur.';

  @override
  String get playerActionRetry => 'Réessayer';

  @override
  String get playerActionClose => 'Fermer';

  @override
  String get playerActionOpenSettings => 'Ouvrir les Paramètres';
}
