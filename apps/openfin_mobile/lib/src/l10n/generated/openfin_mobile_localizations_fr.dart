// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'openfin_mobile_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class OpenfinMobileLocalizationsFr extends OpenfinMobileLocalizations {
  OpenfinMobileLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Openfin';

  @override
  String get dockDestinationCatalogue => 'Catalogue';

  @override
  String get dockDestinationLibrary => 'Bibliothèque';

  @override
  String get dockDestinationSettings => 'Paramètres';

  @override
  String get modulePlayerName => 'Lecteur vidéo';

  @override
  String dockDestinationSemantics(String label) {
    return 'Onglet $label';
  }

  @override
  String get integrationNameJellyfin => 'Jellyfin';

  @override
  String get integrationNameSeerr => 'Seerr';

  @override
  String unconfiguredServerTitle(String integrationName) {
    return 'Serveur $integrationName non configuré';
  }

  @override
  String unconfiguredServerMessage(String moduleName, String integrationName) {
    return '$moduleName nécessite un serveur $integrationName connecté. Configurez votre connexion dans les Paramètres pour activer ce module.';
  }

  @override
  String get unconfiguredServerActionButton => 'Configurer dans les Paramètres';

  @override
  String get catalogueConnectingBadge => 'Connexion…';

  @override
  String get catalogueConnectingTitle => 'Restauration de la session Seerr';

  @override
  String get catalogueConnectingMessage =>
      'Vérification de votre connexion Seerr enregistrée en HTTPS…';

  @override
  String get catalogueConnectedBadge => 'Connecté';

  @override
  String get catalogueConnectedTitle => 'Seerr connecté';

  @override
  String get catalogueConnectedMessage =>
      'Votre serveur Seerr est connecté et prêt pour la découverte et les demandes du Catalogue.';

  @override
  String get catalogueConnectedManageAction => 'Gérer dans les Paramètres';

  @override
  String get catalogueSessionExpiredBadge => 'Session expirée';

  @override
  String get catalogueSessionExpiredTitle => 'Session Seerr expirée';

  @override
  String get catalogueSessionExpiredMessage =>
      'Votre session Seerr n\'est plus valide. Reconnectez-vous dans les Paramètres pour restaurer l\'accès au Catalogue.';

  @override
  String get catalogueSessionExpiredAction => 'Reconnecter dans les Paramètres';

  @override
  String get catalogueOfflineBadge => 'Hors ligne';

  @override
  String get catalogueOfflineTitle => 'Serveur Seerr hors ligne';

  @override
  String catalogueOfflineMessage(String serverUrl) {
    return 'Impossible de joindre $serverUrl. Votre session enregistrée est conservée.';
  }

  @override
  String get catalogueOfflineRetryAction => 'Réessayer';

  @override
  String get catalogueOpenSettingsAction => 'Ouvrir les intégrations';

  @override
  String get catalogueVaultErrorBadge => 'Erreur du trousseau';

  @override
  String get catalogueVaultErrorTitle => 'Trousseau chiffré indisponible';

  @override
  String get catalogueMetadataServerLabel => 'Serveur';

  @override
  String get catalogueMetadataUserLabel => 'Compte';

  @override
  String get catalogueMetadataVersionLabel => 'Version';

  @override
  String get moduleErrorFallbackTitle => 'Module indisponible';

  @override
  String get moduleErrorFallbackMessage =>
      'Ce module a rencontré une erreur inattendue et a été isolé du reste d\'Openfin.';

  @override
  String get moduleErrorRetryButton => 'Réessayer';

  @override
  String get errorBannerTitle => 'Impossible d\'effectuer l\'action';

  @override
  String get errorBannerDismissButton => 'Fermer';

  @override
  String get errorInvalidLocaleCode =>
      'Le code de langue demandé est invalide.';

  @override
  String get errorEmptyThemePreferencesUpdate =>
      'Aucune modification d\'apparence n\'a été fournie.';

  @override
  String get errorInvalidAccentColor =>
      'La couleur d\'accent sélectionnée est invalide. L\'apparence précédente a été conservée.';

  @override
  String get errorCoreModuleCannotBeDisabled =>
      'Paramètres est un module noyau et ne peut pas être désactivé.';

  @override
  String get errorFeatureFlagNotFound =>
      'Le drapeau de fonctionnalité demandé est introuvable.';

  @override
  String get errorFeatureFlagUnsupportedOnPlatform =>
      'Ce drapeau de fonctionnalité n\'est pas disponible sur cette plateforme.';

  @override
  String get errorPreferencesStorageCorrupted =>
      'Certaines préférences locales enregistrées étaient corrompues et ont été restaurées par défaut.';

  @override
  String get errorPreferencesStorageWriteFailed =>
      'Impossible d\'enregistrer votre préférence localement. Le réglage précédent reste actif.';

  @override
  String get errorInvalidServerUrl =>
      'Saisissez une URL de serveur HTTPS valide (https://...). Les connexions HTTP non chiffrées ne sont pas autorisées.';

  @override
  String get errorInvalidServerCredentials =>
      'Les identifiants du serveur sont incomplets. Vérifiez les champs de compte et de jeton requis.';

  @override
  String get errorSecureCredentialsCorrupted =>
      'Les identifiants de session enregistrés étaient corrompus. Veuillez vous reconnecter.';

  @override
  String get errorSecureStorageReadFailed =>
      'Impossible de lire les identifiants chiffrés du trousseau système. Déverrouillez le stockage de l\'appareil et réessayez.';

  @override
  String get errorSecureStorageWriteFailed =>
      'Impossible d\'enregistrer les identifiants chiffrés dans le trousseau système. Aucun secret n\'a été écrit en clair.';

  @override
  String get errorInsecureHttpUrlRejected =>
      'Les URL http:// non chiffrées sont bloquées pour votre sécurité. Utilisez https:// (ou omettez le protocole pour utiliser HTTPS).';

  @override
  String get errorSeerrServerNotInitialized =>
      'Ce serveur Seerr n\'a pas encore terminé sa configuration initiale. Terminez l\'installation côté serveur.';

  @override
  String get errorSeerrLocalLoginDisabled =>
      'La connexion par compte local est désactivée sur ce serveur Seerr. Utilisez la connexion via compte Jellyfin.';

  @override
  String get errorSeerrJellyfinLoginUnavailable =>
      'La connexion par compte Jellyfin n\'est pas configurée sur ce serveur Seerr. Essayez la connexion par compte local.';

  @override
  String get errorSeerrInvalidCredentials =>
      'Identifiant, e-mail ou mot de passe incorrect. Vérifiez vos identifiants et réessayez.';

  @override
  String get errorSeerrMissingSessionCookie =>
      'Seerr a accepté la connexion sans renvoyer de cookie de session. Vérifiez les en-têtes de votre proxy inverse.';

  @override
  String get errorSeerrSessionExpired =>
      'Votre session Seerr a expiré. Reconnectez-vous pour restaurer l\'accès.';

  @override
  String get errorSeerrInsufficientPermissions =>
      'Votre compte Seerr ne dispose pas des permissions nécessaires pour cette action.';

  @override
  String get errorSeerrServerUnreachable =>
      'Impossible de joindre le serveur Seerr. Vérifiez votre connexion réseau et l\'adresse du serveur.';

  @override
  String get errorSeerrServerTimeout =>
      'Le serveur Seerr met trop de temps à répondre. Réessayez dans un instant.';

  @override
  String get errorSeerrTlsCertificateError =>
      'La connexion sécurisée TLS a échoué. Vérifiez que votre serveur Seerr dispose d\'un certificat HTTPS valide.';

  @override
  String get errorSeerrUnexpectedResponse =>
      'Le serveur Seerr a renvoyé une réponse inattendue. Vérifiez l\'URL et la version du serveur.';

  @override
  String get errorSeerrConnectorNotConfigured =>
      'Le connecteur Seerr n\'est pas initialisé dans cette version de l\'application.';

  @override
  String get errorJellyfinServerNotInitialized =>
      'Ce serveur Jellyfin n\'a pas encore terminé sa configuration initiale. Terminez l\'installation côté serveur.';

  @override
  String get errorJellyfinInvalidCredentials =>
      'Nom d\'utilisateur ou mot de passe incorrect. Vérifiez vos identifiants Jellyfin et réessayez.';

  @override
  String get errorJellyfinMissingAccessToken =>
      'Jellyfin a accepté la connexion sans renvoyer de jeton d\'accès. Vérifiez la configuration de votre serveur et de votre proxy inverse.';

  @override
  String get errorJellyfinSessionExpired =>
      'Votre session Jellyfin a expiré. Reconnectez-vous pour restaurer l\'accès.';

  @override
  String get errorJellyfinInsufficientPermissions =>
      'Votre compte Jellyfin est désactivé ou ne dispose pas des permissions nécessaires pour cette action.';

  @override
  String get errorJellyfinServerUnreachable =>
      'Impossible de joindre le serveur Jellyfin. Vérifiez votre connexion réseau et l\'adresse du serveur.';

  @override
  String get errorJellyfinServerTimeout =>
      'Le serveur Jellyfin met trop de temps à répondre. Réessayez dans un instant.';

  @override
  String get errorJellyfinTlsCertificateError =>
      'La connexion sécurisée TLS a échoué. Vérifiez que votre serveur Jellyfin dispose d\'un certificat HTTPS valide.';

  @override
  String get errorJellyfinUnexpectedResponse =>
      'Le serveur Jellyfin a renvoyé une réponse inattendue. Vérifiez l\'URL et la version du serveur.';

  @override
  String get errorJellyfinConnectorNotConfigured =>
      'Le connecteur Jellyfin n\'est pas initialisé dans cette version de l\'application.';

  @override
  String get errorInvalidComponentSlotId =>
      'L\'identifiant d\'emplacement du composant UI sélectionné est invalide.';

  @override
  String get errorInvalidComponentVariantId =>
      'L\'identifiant de variante du composant UI sélectionné est invalide.';

  @override
  String get errorUnexpected =>
      'Une erreur inattendue s\'est produite. Les paramètres sûrs restent actifs.';

  @override
  String get wireguardQrScannerTitle => 'Scanner un code QR WireGuard';

  @override
  String get wireguardQrScannerInstructions =>
      'Alignez le code QR client WireGuard dans le cadre.';

  @override
  String get wireguardQrScannerPermissionDeniedTitle =>
      'Accès à la caméra refusé';

  @override
  String get wireguardQrScannerPermissionDeniedMessage =>
      'Autorisez l\'accès à la caméra dans les réglages système ou importez un fichier .conf.';

  @override
  String get wireguardQrScannerUnavailableTitle => 'Caméra indisponible';

  @override
  String get wireguardQrScannerUnavailableMessage =>
      'Aucune caméra compatible n\'a été détectée sur cet appareil. Importez ou collez une configuration .conf.';

  @override
  String get wireguardQrScannerCancelAction => 'Annuler';

  @override
  String get errorInvalidNetworkTransportMode =>
      'Le mode de transport réseau sélectionné est invalide.';

  @override
  String get errorWireguardInvalidConfigFormat =>
      'Configuration WireGuard invalide. Vérifiez que les sections [Interface] et [Peer] sont présentes.';

  @override
  String get errorWireguardInvalidPrivateKey =>
      'La clé privée client (PrivateKey) doit être une clé Curve25519 base64 valide de 44 caractères.';

  @override
  String get errorWireguardInvalidPublicKey =>
      'La clé publique serveur (PublicKey) doit être une clé Curve25519 base64 valide de 44 caractères.';

  @override
  String get errorWireguardDuplicateClientAndPeerKey =>
      'La clé publique du serveur ne peut pas être identique à la clé de votre client. Vérifiez vos clés [Interface] et [Peer].';

  @override
  String get errorWireguardInvalidPresharedKey =>
      'La clé pré-partagée (PresharedKey) doit être une clé base64 valide de 44 caractères.';

  @override
  String get errorWireguardInvalidAddressCidr =>
      'Saisissez au moins une adresse CIDR IPv4 ou IPv6 valide pour le tunnel (ex. 10.8.0.2/32).';

  @override
  String get errorWireguardInvalidDnsAddress =>
      'Les serveurs DNS du tunnel doivent être des adresses IPv4 ou IPv6 valides (ex. 10.8.0.1).';

  @override
  String get errorWireguardInvalidMtu =>
      'Le MTU doit être compris entre 1280 et 1500 octets.';

  @override
  String get errorWireguardInvalidEndpoint =>
      'Le point de terminaison (Endpoint) doit être au format hôte:port ou [ipv6]:port avec un port de 1 à 65535.';

  @override
  String get errorWireguardInvalidAllowedIps =>
      'AllowedIPs requiert au moins un bloc CIDR IPv4 ou IPv6 valide (ex. 10.8.0.0/24).';

  @override
  String get errorWireguardInvalidKeepalive =>
      'PersistentKeepalive doit être compris entre 0 et 65535 secondes.';

  @override
  String get errorWireguardProfileNotConfigured =>
      'Aucun profil WireGuard n\'est configuré. Configurez d\'abord un tunnel dans Réseau & VPN.';

  @override
  String get errorWireguardNotConnected =>
      'Le tunnel WireGuard n\'est pas connecté. Connectez le tunnel ou passez en mode Web.';

  @override
  String get errorWireguardHandshakeTimeout =>
      'Le pair WireGuard n\'a pas répondu à la poignée de main cryptographique à temps. Vérifiez l\'adresse, les clés et l\'accès UDP.';

  @override
  String get errorWireguardNativeEngineUnavailable =>
      'Le moteur natif WireGuard n\'est pas embarqué pour cette plateforme. Tout le trafic VPN reste bloqué.';

  @override
  String get errorWireguardTunnelConnectionFailed =>
      'Impossible d\'établir ou d\'acheminer le trafic via le tunnel WireGuard. Tout le trafic serveur reste bloqué en sécurité.';

  @override
  String get errorWireguardTunnelDnsResolutionFailed =>
      'Impossible de résoudre le nom d\'hôte du serveur dans le tunnel WireGuard. Configurez [Interface] DNS ou utilisez l\'IP privée du serveur.';

  @override
  String get errorWireguardUnsupportedOnWeb =>
      'Le tunnel WireGuard intégré n\'est pas disponible dans un navigateur Web.';

  @override
  String get errorWireguardImportCancelled =>
      'L\'importation de la configuration WireGuard a été annulée.';

  @override
  String get errorWireguardImportFailed =>
      'Impossible de lire la configuration WireGuard sélectionnée. Vérifiez qu\'il s\'agit d\'un fichier .conf UTF-8 ou d\'un code QR valide.';

  @override
  String get errorWireguardCameraPermissionDenied =>
      'L\'accès à la caméra a été refusé. Autorisez la caméra ou importez/collez une configuration .conf.';

  @override
  String get errorWireguardQrScannerUnavailable =>
      'Le scan QR par caméra n\'est pas disponible sur cet appareil. Importez ou collez une configuration .conf.';

  @override
  String get errorDisallowedVpnServerUrl =>
      'Saisissez une URL VPN valide (HTTPS, ou HTTP privé RFC1918, CGNAT, IPv6 ULA, AllowedIPs ou DNS du tunnel). Le HTTP public en clair est bloqué.';

  @override
  String get errorMissingWebModeServerUrl =>
      'Aucune URL HTTPS de mode Web n\'est configurée pour ce serveur. Modifiez les URL du serveur ou passez en mode VPN.';

  @override
  String get errorMissingVpnModeServerUrl =>
      'Aucune URL de mode VPN n\'est configurée pour ce serveur. Modifiez les URL du serveur pour en ajouter une.';

  @override
  String get errorPlayerCastVpnRelayNoLocalNetwork =>
      'Connectez-vous au même réseau Wi-Fi que votre récepteur Cast pour diffuser via le VPN WireGuard.';

  @override
  String get errorPlayerCastVpnRelayUnavailable =>
      'Le relais Cast VPN n\'est pas disponible dans cette version native.';

  @override
  String get errorPlayerCastVpnRelayStartFailed =>
      'Impossible de démarrer ou de maintenir le relais Cast VPN local.';

  @override
  String get errorPlayerCastVpnRelayForegroundServiceFailed =>
      'Impossible de démarrer le service d\'arrière-plan Android pour la diffusion via VPN.';

  @override
  String get errorJellyfinQuickConnectDisabled =>
      'Quick Connect est désactivé sur ce serveur Jellyfin. Activez-le dans le tableau de bord Jellyfin ou connectez-vous par mot de passe.';

  @override
  String get errorJellyfinQuickConnectExpired =>
      'Le code Jellyfin Quick Connect a expiré avant sa validation. Générez un nouveau code et réessayez.';

  @override
  String get errorJellyfinQuickConnectFailed =>
      'Impossible de finaliser la connexion Jellyfin Quick Connect. Essayez un nouveau code ou la connexion par mot de passe.';

  @override
  String get errorCompanionOnboardingUnsupported =>
      'La configuration par téléphone (QR) n\'est pas prise en charge sur cette plateforme.';

  @override
  String get errorCompanionOnboardingNoLocalNetwork =>
      'Connectez cet appareil à un réseau Wi-Fi ou Ethernet local (réseau privé) avant de lancer la configuration par téléphone.';

  @override
  String get errorCompanionOnboardingServerStartFailed =>
      'Impossible de démarrer le serveur local de configuration par téléphone. Vérifiez votre réseau local et réessayez.';

  @override
  String get errorCompanionOnboardingSessionExpired =>
      'Le lien d\'appairage par téléphone a expiré. Générez un nouveau QR code pour réessayer.';

  @override
  String get errorCompanionOnboardingNetworkChanged =>
      'Votre réseau local a changé pendant l\'appairage. Générez un nouveau QR code pour vous reconnecter.';

  @override
  String get errorCompanionOnboardingInvalidPayload =>
      'La configuration envoyée est vide ou invalide. Vérifiez les champs signalés sur votre téléphone.';
}
