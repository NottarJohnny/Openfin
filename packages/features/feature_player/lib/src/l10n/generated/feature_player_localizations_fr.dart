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

  @override
  String get playerTooltipCast => 'Diffuser sur un appareil';

  @override
  String playerTooltipCastConnected(String deviceName) {
    return 'Diffusion sur $deviceName';
  }

  @override
  String get playerCastPickerTitle => 'Diffuser sur un appareil';

  @override
  String get playerCastPickerCloseTooltip => 'Fermer le sélecteur Cast';

  @override
  String get playerCastPickerScanning => 'Recherche d\'appareils…';

  @override
  String get playerCastPickerEmptyTitle => 'Aucun appareil Cast détecté';

  @override
  String get playerCastPickerEmptyMessage =>
      'Vérifiez que votre téléviseur ou Chromecast est connecté au même réseau Wi-Fi et que l\'autorisation Réseau local est activée pour Openfin dans les réglages système.';

  @override
  String get playerCastPickerRescanButton => 'Rechercher à nouveau';

  @override
  String get playerCastPickerConnectedBadge => 'Connecté';

  @override
  String get playerCastPickerConnectingBadge => 'Connexion…';

  @override
  String get playerCastPickerVolumeLabel => 'Volume';

  @override
  String get playerCastPickerDisconnectButton => 'Arrêter la diffusion';

  @override
  String get playerCastPickerAirPlayButton => 'Appareils AirPlay et Bluetooth';

  @override
  String playerCastAmbientStatus(String deviceName) {
    return 'Diffusion sur $deviceName';
  }

  @override
  String get playerCastVpnRelayBadge => 'Relais via VPN';

  @override
  String get playerCastIosVpnForegroundBanner =>
      'Gardez Openfin au premier plan pendant la diffusion via VPN afin qu\'iOS n\'interrompe pas le relais.';

  @override
  String get playerNoticeCastConnectionFailed =>
      'Impossible de se connecter à l\'appareil Cast. Lecture maintenue en local.';

  @override
  String get playerNoticeCastMediaLoadFailed =>
      'Impossible de charger le flux sur l\'appareil Cast. Lecture reprise en local.';

  @override
  String get playerNoticeCastDisconnectedResumedLocally =>
      'Session Cast terminée. Lecture reprise en local.';

  @override
  String get playerNoticeCastPermissionDenied =>
      'L\'autorisation d\'accès au réseau local est requise pour détecter les appareils Cast.';

  @override
  String get playerNoticeCastDisabledResumedLocally =>
      'La diffusion vidéo a été désactivée. Lecture reprise en local.';

  @override
  String get playerNoticeCastUnavailableInVpnMode =>
      'La diffusion via VPN WireGuard est désactivée. Activez « Diffusion via VPN WireGuard » dans Paramètres → Modules et drapeaux pour diffuser en mode VPN.';

  @override
  String get playerNoticeCastDisconnectedForVpnMode =>
      'Mode VPN WireGuard activé. Session Cast interrompue et lecture reprise en local.';

  @override
  String get playerNoticeCastVpnRelayDisabledResumedLocally =>
      'La diffusion via VPN WireGuard a été désactivée. Session Cast interrompue et lecture reprise en local.';

  @override
  String get playerNoticeCastDisconnectedForTransportSwitch =>
      'Mode de transport réseau modifié. Session Cast interrompue et lecture reprise en local.';

  @override
  String get playerNoticeCastVpnRelayNoLocalNetwork =>
      'Connectez-vous au même réseau Wi-Fi que votre téléviseur ou Chromecast pour diffuser avec le VPN WireGuard actif.';

  @override
  String get playerNoticeCastVpnRelayUnavailable =>
      'Le relais Cast VPN est indisponible dans cette version. Lecture maintenue en local.';

  @override
  String get playerNoticeCastVpnRelayStartFailed =>
      'Le relais Cast VPN local a été interrompu ou n\'a pas pu démarrer. Lecture reprise en local.';

  @override
  String get trailerPlayerBadgeLabel => 'Bande-annonce';

  @override
  String get trailerPlayerLoadingLabel => 'Chargement de la bande-annonce…';

  @override
  String get trailerTooltipMute => 'Couper le son de la bande-annonce';

  @override
  String get trailerTooltipUnmute => 'Activer le son de la bande-annonce';

  @override
  String get trailerActionOpenExternally => 'Ouvrir dans une app externe';

  @override
  String get trailerErrorUnavailableTitle =>
      'Lecture de la bande-annonce indisponible';

  @override
  String get trailerErrorUnavailableMessage =>
      'Openfin n\'a pas pu lire cette bande-annonce dans l\'application. Réessayez ou ouvrez-la dans une app externe.';

  @override
  String get trailerErrorRestrictedTitle => 'Bande-annonce restreinte';

  @override
  String get trailerErrorRestrictedMessage =>
      'Cette bande-annonce ne peut pas être lue dans l\'application en raison des restrictions du fournisseur. Vous pouvez l\'ouvrir dans une app externe.';

  @override
  String get trailerErrorNetworkTitle => 'Connexion interrompue';

  @override
  String get trailerErrorNetworkMessage =>
      'Impossible de charger cette bande-annonce. Vérifiez votre connexion réseau et réessayez.';

  @override
  String get trailerErrorUnauthorizedTitle => 'Autorisation du serveur requise';

  @override
  String get trailerErrorUnauthorizedMessage =>
      'Votre session Jellyfin n\'a pas pu être autorisée pour cette bande-annonce locale. Vérifiez vos identifiants dans les Paramètres ou réessayez.';

  @override
  String get trailerErrorExternalLaunchFailedTitle =>
      'Ouverture externe impossible';

  @override
  String get trailerErrorExternalLaunchFailedMessage =>
      'Aucune application externe ou navigateur compatible n\'a été trouvé pour ouvrir ce lien.';
}
