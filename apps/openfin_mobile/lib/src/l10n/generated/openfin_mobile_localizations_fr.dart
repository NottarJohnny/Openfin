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
  String get dockDestinationMovies => 'Films';

  @override
  String get dockDestinationSeries => 'Séries';

  @override
  String get dockDestinationSettings => 'Paramètres';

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
  String get jellyfinConnectingBadge => 'Connexion…';

  @override
  String get jellyfinConnectingTitle => 'Restauration de la session Jellyfin';

  @override
  String get jellyfinConnectingMessage =>
      'Vérification de votre connexion Jellyfin enregistrée en HTTPS…';

  @override
  String get jellyfinConnectedBadge => 'Connecté';

  @override
  String get jellyfinConnectedTitle => 'Jellyfin connecté';

  @override
  String jellyfinConnectedMessage(String moduleName) {
    return 'Votre serveur Jellyfin est connecté et prêt pour la navigation dans $moduleName.';
  }

  @override
  String get jellyfinConnectedManageAction => 'Gérer dans les Paramètres';

  @override
  String get jellyfinSessionExpiredBadge => 'Session expirée';

  @override
  String get jellyfinSessionExpiredTitle => 'Session Jellyfin expirée';

  @override
  String jellyfinSessionExpiredMessage(String moduleName) {
    return 'Votre session Jellyfin n\'est plus valide. Reconnectez-vous dans les Paramètres pour restaurer l\'accès à $moduleName.';
  }

  @override
  String get jellyfinSessionExpiredAction => 'Reconnecter dans les Paramètres';

  @override
  String get jellyfinOfflineBadge => 'Hors ligne';

  @override
  String get jellyfinOfflineTitle => 'Serveur Jellyfin hors ligne';

  @override
  String jellyfinOfflineMessage(String serverUrl) {
    return 'Impossible de joindre $serverUrl. Votre session enregistrée est conservée.';
  }

  @override
  String get jellyfinOfflineRetryAction => 'Réessayer';

  @override
  String get jellyfinOpenSettingsAction => 'Ouvrir les intégrations';

  @override
  String get jellyfinVaultErrorBadge => 'Erreur du trousseau';

  @override
  String get jellyfinVaultErrorTitle => 'Trousseau chiffré indisponible';

  @override
  String get jellyfinMetadataServerNameLabel => 'Nom du serveur';

  @override
  String get jellyfinMetadataServerUrlLabel => 'URL du serveur';

  @override
  String get jellyfinMetadataUserLabel => 'Compte';

  @override
  String get jellyfinMetadataVersionLabel => 'Version';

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
}
