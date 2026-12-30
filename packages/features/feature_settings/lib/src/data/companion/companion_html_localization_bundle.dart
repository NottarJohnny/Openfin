import 'package:openfin_core/openfin_core.dart';

/// Embedded English (`en`) and French (`fr`) translation bundle serialized
/// directly into the self-contained Phone Companion LAN HTML onboarding page.
///
/// Zero external CDN requests or network-loaded locale bundles are ever needed.
abstract final class CompanionHtmlLocalizationBundle {
  /// Returns the normalized supported locale code (`en` or `fr`) for
  /// [rawLocaleCode].
  static String normalizeLocaleCode(String rawLocaleCode) {
    final String lowerCode = rawLocaleCode.trim().toLowerCase();
    if (lowerCode.startsWith('fr')) {
      return 'fr';
    }
    return 'en';
  }

  /// Complete EN + FR localization dictionary embedded as JSON inside the
  /// served Phone Companion HTML page.
  static Map<String, Map<String, String>> buildTranslationsMap() {
    return <String, Map<String, String>>{
      'en': <String, String>{
        'pageTitle': 'Openfin TV Setup',
        'pageSubtitle':
            'Configure WireGuard VPN, Jellyfin, and Seerr directly from your phone.',
        'privacyBanner':
            'Local Wi-Fi only • Single-use pairing token • Sent directly to your TV and never to the cloud.',
        'langSwitchLabel': 'Language',
        'wireguardTitle': 'WireGuard VPN',
        'wireguardSubtitle':
            'Optional. Upload a .conf file or paste your WireGuard configuration.',
        'wireguardUploadBtn': 'Choose .conf File',
        'wireguardFileSelected': 'Loaded file:',
        'wireguardProfileNameLabel': 'Profile Label (optional)',
        'wireguardProfileNamePlaceholder': 'Home VPN',
        'wireguardConfigLabel': 'WireGuard Configuration (.conf)',
        'wireguardConfigPlaceholder':
            '[Interface]\nPrivateKey = ...\n\n[Peer]\nPublicKey = ...',
        'jellyfinTitle': 'Jellyfin Media Server',
        'jellyfinSubtitle':
            'Optional. Enter your server URL(s) and optionally sign in now.',
        'jellyfinWebUrlLabel': 'Web Mode URL (HTTPS)',
        'jellyfinWebUrlPlaceholder': 'jellyfin.example.com',
        'useSameUrlLabel': 'Use the same URL over VPN',
        'jellyfinVpnUrlLabel': 'VPN Mode URL',
        'jellyfinVpnUrlPlaceholder': '10.8.0.1:8096',
        'jellyfinUsernameLabel': 'Username (optional)',
        'jellyfinUsernamePlaceholder': 'alice',
        'jellyfinPasswordLabel': 'Password (optional)',
        'jellyfinPasswordPlaceholder': 'Leave blank for Quick Connect',
        'jellyfinQuickConnectTip':
            'Tip: Leave Username & Password blank to sign in passwordlessly using Jellyfin Quick Connect on your TV.',
        'seerrTitle': 'Seerr Catalogue & Requests',
        'seerrSubtitle':
            'Optional. Enter your Seerr server URL(s) and optional account credentials.',
        'seerrWebUrlLabel': 'Web Mode URL (HTTPS)',
        'seerrWebUrlPlaceholder': 'seerr.example.com',
        'seerrVpnUrlLabel': 'VPN Mode URL',
        'seerrVpnUrlPlaceholder': '10.8.0.1:5055',
        'seerrAuthModeLabel': 'Sign-in Account Type',
        'seerrAuthModeJellyfin': 'Jellyfin Account',
        'seerrAuthModeLocal': 'Local Seerr Account',
        'seerrIdentifierJellyfinLabel': 'Jellyfin Username (optional)',
        'seerrIdentifierLocalLabel': 'Seerr Email (optional)',
        'seerrIdentifierPlaceholder': 'alice or alice@example.com',
        'seerrPasswordLabel': 'Password (optional)',
        'seerrPasswordPlaceholder': 'Optional password',
        'submitButton': 'Send & Connect TV',
        'submittingButton': 'Sending to TV...',
        'statusApplyingTitle': 'Applying Configuration on TV...',
        'statusCompletedTitle': 'TV Configuration Complete',
        'statusPartialTitle': 'TV Configuration Finished with Notices',
        'statusExpiredTitle': 'Pairing Session Expired',
        'statusExpiredMessage':
            'This single-use link expired or was closed on your TV. Generate a new QR code on the TV to retry.',
        'statusPayloadTooLarge':
            'Submitted configuration exceeds the 64 KiB security limit.',
        'statusCloseTabHint':
            'Connection finished and this local pairing link is now closed. You can safely close this browser tab.',
        'statusNetworkError':
            'Unable to reach your TV on the local network. Check that both devices remain on the same Wi-Fi.',
        'step_wireguard': 'WireGuard VPN',
        'step_jellyfin': 'Jellyfin',
        'step_seerr': 'Seerr',
        'step_status_pending': 'Pending',
        'step_status_in_progress': 'Connecting...',
        'step_status_succeeded': 'Connected',
        'step_status_staged_awaiting_sign_in': 'URL Saved',
        'step_status_skipped': 'Skipped',
        'step_status_failed': 'Failed',
        'msg_companionOnboardingStepPending': 'Waiting...',
        'msg_companionOnboardingStepInProgress': 'Applying configuration...',
        'msg_companionOnboardingStepConnected': 'Connected and saved securely.',
        'msg_companionOnboardingStepStagedQuickConnect':
            'URL saved — Ready for Quick Connect on TV.',
        'msg_companionOnboardingStepStagedSignIn':
            'URL saved — Sign-in required on TV.',
        'msg_companionOnboardingStepSkippedVpn':
            'Skipped because WireGuard VPN did not connect.',
        'msg_companionOnboardingStepFailed': 'Could not apply this service.',
        OpenfinErrorLocalizationKeys.companionOnboardingInvalidPayload:
            'Fill in at least one valid WireGuard, Jellyfin, or Seerr section.',
        OpenfinErrorLocalizationKeys.insecureHttpUrlRejected:
            'Unencrypted HTTP URLs are blocked in Web mode. Use HTTPS.',
        OpenfinErrorLocalizationKeys.invalidServerUrl:
            'Enter a valid HTTPS server address.',
        OpenfinErrorLocalizationKeys.disallowedVpnServerUrl:
            'Enter a valid VPN URL (HTTPS or private RFC1918/CGNAT/ULA/AllowedIPs/tunnel-DNS host).',
        OpenfinErrorLocalizationKeys.missingWebModeServerUrl:
            'A Web Mode HTTPS URL is required when reusing the same URL over VPN.',
        OpenfinErrorLocalizationKeys.invalidServerCredentials:
            'Provide both username/identifier and password, or leave both blank.',
        OpenfinErrorLocalizationKeys.wireguardInvalidConfigFormat:
            'Invalid WireGuard .conf format. Ensure [Interface] and [Peer] sections are present.',
        OpenfinErrorLocalizationKeys.wireguardInvalidPrivateKey:
            'Invalid WireGuard PrivateKey (32-byte base64 required).',
        OpenfinErrorLocalizationKeys.wireguardInvalidPublicKey:
            'Invalid WireGuard Peer PublicKey (32-byte base64 required).',
        OpenfinErrorLocalizationKeys.wireguardDuplicateClientAndPeerKey:
            'Client PrivateKey and Peer PublicKey must not match.',
        OpenfinErrorLocalizationKeys.wireguardInvalidPresharedKey:
            'Invalid WireGuard PresharedKey.',
        OpenfinErrorLocalizationKeys.wireguardInvalidAddressCidr:
            'Invalid WireGuard [Interface] Address CIDR.',
        OpenfinErrorLocalizationKeys.wireguardInvalidDnsAddress:
            'Invalid WireGuard [Interface] DNS IP address.',
        OpenfinErrorLocalizationKeys.wireguardInvalidMtu:
            'WireGuard MTU must be between 1280 and 1500.',
        OpenfinErrorLocalizationKeys.wireguardInvalidEndpoint:
            'Invalid WireGuard [Peer] Endpoint (host:port required).',
        OpenfinErrorLocalizationKeys.wireguardInvalidAllowedIps:
            'Invalid WireGuard [Peer] AllowedIPs CIDR.',
        OpenfinErrorLocalizationKeys.wireguardInvalidKeepalive:
            'WireGuard PersistentKeepalive must be between 0 and 65535.',
        OpenfinErrorLocalizationKeys.featureFlagUnsupportedOnPlatform:
            'This integration is currently disabled in Openfin TV Settings.',
        OpenfinErrorLocalizationKeys.wireguardHandshakeTimeout:
            'WireGuard peer handshake timed out.',
        OpenfinErrorLocalizationKeys.wireguardProfileNotConfigured:
            'A WireGuard profile is required for VPN-only server URLs.',
        OpenfinErrorLocalizationKeys.wireguardNotConnected:
            'WireGuard VPN tunnel is not connected. Server traffic stays blocked.',
        OpenfinErrorLocalizationKeys.wireguardNativeEngineUnavailable:
            'The native WireGuard VPN engine is unavailable in this TV build.',
        OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed:
            'Unable to connect or route traffic through the WireGuard tunnel.',
        OpenfinErrorLocalizationKeys.wireguardTunnelDnsResolutionFailed:
            'Unable to resolve the server hostname inside the WireGuard tunnel.',
        OpenfinErrorLocalizationKeys.wireguardUnsupportedOnWeb:
            'Embedded WireGuard VPN tunneling is not supported on Web builds.',
        OpenfinErrorLocalizationKeys.jellyfinInvalidCredentials:
            'Jellyfin rejected the username or password.',
        OpenfinErrorLocalizationKeys.jellyfinServerUnreachable:
            'Unable to reach the Jellyfin server.',
        OpenfinErrorLocalizationKeys.jellyfinServerTimeout:
            'The Jellyfin server took too long to respond.',
        OpenfinErrorLocalizationKeys.jellyfinTlsCertificateError:
            'TLS certificate verification failed for the Jellyfin server.',
        OpenfinErrorLocalizationKeys.jellyfinServerNotInitialized:
            'This Jellyfin server has not completed its initial startup wizard.',
        OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse:
            'The Jellyfin server returned an unexpected response.',
        OpenfinErrorLocalizationKeys.jellyfinInsufficientPermissions:
            'This Jellyfin account is disabled or lacks required permissions.',
        OpenfinErrorLocalizationKeys.jellyfinMissingAccessToken:
            'Jellyfin accepted sign-in without returning an access token.',
        OpenfinErrorLocalizationKeys.jellyfinSessionExpired:
            'The Jellyfin session expired. Sign in again on your TV.',
        OpenfinErrorLocalizationKeys.jellyfinConnectorNotConfigured:
            'The Jellyfin connector is not available in this build.',
        OpenfinErrorLocalizationKeys.seerrInvalidCredentials:
            'Seerr rejected the account credentials.',
        OpenfinErrorLocalizationKeys.seerrServerUnreachable:
            'Unable to reach the Seerr server.',
        OpenfinErrorLocalizationKeys.seerrServerTimeout:
            'The Seerr server took too long to respond.',
        OpenfinErrorLocalizationKeys.seerrTlsCertificateError:
            'TLS certificate verification failed for the Seerr server.',
        OpenfinErrorLocalizationKeys.seerrServerNotInitialized:
            'This Seerr server has not completed its initial setup.',
        OpenfinErrorLocalizationKeys.seerrLocalLoginDisabled:
            'Local Seerr account login is disabled on this server. Try Jellyfin Account.',
        OpenfinErrorLocalizationKeys.seerrJellyfinLoginUnavailable:
            'Jellyfin account login is not configured on this Seerr server. Try Local Account.',
        OpenfinErrorLocalizationKeys.seerrUnexpectedResponse:
            'The Seerr server returned an unexpected response.',
        OpenfinErrorLocalizationKeys.seerrInsufficientPermissions:
            'This Seerr account lacks the permissions required for this action.',
        OpenfinErrorLocalizationKeys.seerrMissingSessionCookie:
            'Seerr accepted sign-in without returning a session cookie.',
        OpenfinErrorLocalizationKeys.seerrSessionExpired:
            'The Seerr session expired. Sign in again on your TV.',
        OpenfinErrorLocalizationKeys.seerrConnectorNotConfigured:
            'The Seerr connector is not available in this build.',
        OpenfinErrorLocalizationKeys.secureStorageWriteFailed:
            'Unable to save encrypted credentials in the TV keyring.',
        OpenfinErrorLocalizationKeys.secureStorageReadFailed:
            'Unable to read encrypted credentials from the TV keyring.',
        OpenfinErrorLocalizationKeys.secureCredentialsCorrupted:
            'Saved encrypted credentials on the TV were corrupted. Sign in again.',
        OpenfinErrorLocalizationKeys.missingVpnModeServerUrl:
            'A VPN Mode server URL is required while VPN mode is active.',
        OpenfinErrorLocalizationKeys.unexpected:
            'An unexpected error occurred while applying this configuration.',
      },
      'fr': <String, String>{
        'pageTitle': 'Configuration Openfin TV',
        'pageSubtitle':
            'Configurez WireGuard VPN, Jellyfin et Seerr directement depuis votre téléphone.',
        'privacyBanner':
            'Wi-Fi local uniquement • Jeton à usage unique • Envoyé directement à votre TV, jamais vers le cloud.',
        'langSwitchLabel': 'Langue',
        'wireguardTitle': 'VPN WireGuard',
        'wireguardSubtitle':
            'Optionnel. Importez un fichier .conf ou collez votre configuration WireGuard.',
        'wireguardUploadBtn': 'Choisir un fichier .conf',
        'wireguardFileSelected': 'Fichier chargé :',
        'wireguardProfileNameLabel': 'Nom du profil (optionnel)',
        'wireguardProfileNamePlaceholder': 'VPN Maison',
        'wireguardConfigLabel': 'Configuration WireGuard (.conf)',
        'wireguardConfigPlaceholder':
            '[Interface]\nPrivateKey = ...\n\n[Peer]\nPublicKey = ...',
        'jellyfinTitle': 'Serveur multimédia Jellyfin',
        'jellyfinSubtitle':
            'Optionnel. Saisissez vos URLs serveur et connectez-vous si souhaité.',
        'jellyfinWebUrlLabel': 'URL mode Web (HTTPS)',
        'jellyfinWebUrlPlaceholder': 'jellyfin.exemple.com',
        'useSameUrlLabel': 'Utiliser la même URL en mode VPN',
        'jellyfinVpnUrlLabel': 'URL mode VPN',
        'jellyfinVpnUrlPlaceholder': '10.8.0.1:8096',
        'jellyfinUsernameLabel': "Nom d'utilisateur (optionnel)",
        'jellyfinUsernamePlaceholder': 'alice',
        'jellyfinPasswordLabel': 'Mot de passe (optionnel)',
        'jellyfinPasswordPlaceholder': 'Laissez vide pour Quick Connect',
        'jellyfinQuickConnectTip':
            "Astuce : laissez l'identifiant et le mot de passe vides pour vous connecter sans mot de passe avec Jellyfin Quick Connect sur la TV.",
        'seerrTitle': 'Catalogue et demandes Seerr',
        'seerrSubtitle':
            'Optionnel. Saisissez vos URLs Seerr et vos identifiants si souhaité.',
        'seerrWebUrlLabel': 'URL mode Web (HTTPS)',
        'seerrWebUrlPlaceholder': 'seerr.exemple.com',
        'seerrVpnUrlLabel': 'URL mode VPN',
        'seerrVpnUrlPlaceholder': '10.8.0.1:5055',
        'seerrAuthModeLabel': 'Type de compte',
        'seerrAuthModeJellyfin': 'Compte Jellyfin',
        'seerrAuthModeLocal': 'Compte Seerr local',
        'seerrIdentifierJellyfinLabel':
            "Nom d'utilisateur Jellyfin (optionnel)",
        'seerrIdentifierLocalLabel': 'E-mail Seerr (optionnel)',
        'seerrIdentifierPlaceholder': 'alice ou alice@exemple.com',
        'seerrPasswordLabel': 'Mot de passe (optionnel)',
        'seerrPasswordPlaceholder': 'Mot de passe optionnel',
        'submitButton': 'Envoyer et connecter la TV',
        'submittingButton': 'Envoi vers la TV...',
        'statusApplyingTitle': 'Application de la configuration sur la TV...',
        'statusCompletedTitle': 'Configuration TV terminée',
        'statusPartialTitle': 'Configuration TV terminée avec avertissements',
        'statusExpiredTitle': "Session d'appairage expirée",
        'statusExpiredMessage':
            'Ce lien à usage unique a expiré ou a été fermé sur la TV. Générez un nouveau QR code sur la TV pour réessayer.',
        'statusPayloadTooLarge':
            'La configuration envoyée dépasse la limite de sécurité de 64 Kio.',
        'statusCloseTabHint':
            'La configuration est terminée et ce lien local est désormais fermé. Vous pouvez fermer cet onglet en toute sécurité.',
        'statusNetworkError':
            'Impossible de joindre votre TV sur le réseau local. Vérifiez que les deux appareils restent sur le même Wi-Fi.',
        'step_wireguard': 'VPN WireGuard',
        'step_jellyfin': 'Jellyfin',
        'step_seerr': 'Seerr',
        'step_status_pending': 'En attente',
        'step_status_in_progress': 'Connexion...',
        'step_status_succeeded': 'Connecté',
        'step_status_staged_awaiting_sign_in': 'URL enregistrée',
        'step_status_skipped': 'Ignoré',
        'step_status_failed': 'Échec',
        'msg_companionOnboardingStepPending': 'En attente...',
        'msg_companionOnboardingStepInProgress':
            'Application de la configuration...',
        'msg_companionOnboardingStepConnected':
            'Connecté et enregistré de façon sécurisée.',
        'msg_companionOnboardingStepStagedQuickConnect':
            'URL enregistrée — Prêt pour Quick Connect sur la TV.',
        'msg_companionOnboardingStepStagedSignIn':
            'URL enregistrée — Connexion requise sur la TV.',
        'msg_companionOnboardingStepSkippedVpn':
            "Ignoré car le VPN WireGuard n'a pas pu se connecter.",
        'msg_companionOnboardingStepFailed':
            "Impossible d'appliquer ce service.",
        OpenfinErrorLocalizationKeys.companionOnboardingInvalidPayload:
            'Renseignez au moins une section WireGuard, Jellyfin ou Seerr valide.',
        OpenfinErrorLocalizationKeys.insecureHttpUrlRejected:
            'Les URLs HTTP non chiffrées sont bloquées en mode Web. Utilisez HTTPS.',
        OpenfinErrorLocalizationKeys.invalidServerUrl:
            'Saisissez une adresse serveur HTTPS valide.',
        OpenfinErrorLocalizationKeys.disallowedVpnServerUrl:
            'Saisissez une URL VPN valide (HTTPS ou hôte privé RFC1918/CGNAT/ULA/AllowedIPs/DNS du tunnel).',
        OpenfinErrorLocalizationKeys.missingWebModeServerUrl:
            'Une URL Web HTTPS est requise pour réutiliser la même URL en mode VPN.',
        OpenfinErrorLocalizationKeys.invalidServerCredentials:
            "Renseignez à la fois l'identifiant et le mot de passe, ou laissez les deux vides.",
        OpenfinErrorLocalizationKeys.wireguardInvalidConfigFormat:
            'Format WireGuard .conf invalide. Vérifiez les sections [Interface] et [Peer].',
        OpenfinErrorLocalizationKeys.wireguardInvalidPrivateKey:
            'Clé privée WireGuard invalide (base64 32 octets requise).',
        OpenfinErrorLocalizationKeys.wireguardInvalidPublicKey:
            'Clé publique du pair WireGuard invalide.',
        OpenfinErrorLocalizationKeys.wireguardDuplicateClientAndPeerKey:
            'La clé privée client et la clé publique du pair ne doivent pas correspondre.',
        OpenfinErrorLocalizationKeys.wireguardInvalidPresharedKey:
            'Clé pré-partagée WireGuard invalide.',
        OpenfinErrorLocalizationKeys.wireguardInvalidAddressCidr:
            'Adresse CIDR [Interface] WireGuard invalide.',
        OpenfinErrorLocalizationKeys.wireguardInvalidDnsAddress:
            'Adresse IP DNS [Interface] WireGuard invalide.',
        OpenfinErrorLocalizationKeys.wireguardInvalidMtu:
            'Le MTU WireGuard doit être compris entre 1280 et 1500.',
        OpenfinErrorLocalizationKeys.wireguardInvalidEndpoint:
            'Endpoint [Peer] WireGuard invalide (hôte:port requis).',
        OpenfinErrorLocalizationKeys.wireguardInvalidAllowedIps:
            'AllowedIPs [Peer] WireGuard invalide.',
        OpenfinErrorLocalizationKeys.wireguardInvalidKeepalive:
            'PersistentKeepalive WireGuard doit être compris entre 0 et 65535.',
        OpenfinErrorLocalizationKeys.featureFlagUnsupportedOnPlatform:
            'Cette intégration est actuellement désactivée dans les paramètres Openfin TV.',
        OpenfinErrorLocalizationKeys.wireguardHandshakeTimeout:
            'Le handshake WireGuard a expiré.',
        OpenfinErrorLocalizationKeys.wireguardProfileNotConfigured:
            'Un profil WireGuard est requis pour les URLs VPN uniquement.',
        OpenfinErrorLocalizationKeys.wireguardNotConnected:
            "Le tunnel VPN WireGuard n'est pas connecté. Le trafic serveur reste bloqué.",
        OpenfinErrorLocalizationKeys.wireguardNativeEngineUnavailable:
            "Le moteur natif WireGuard n'est pas disponible dans cette version TV.",
        OpenfinErrorLocalizationKeys.wireguardTunnelConnectionFailed:
            "Impossible d'établir ou d'acheminer le trafic via le tunnel WireGuard.",
        OpenfinErrorLocalizationKeys.wireguardTunnelDnsResolutionFailed:
            "Impossible de résoudre le nom d'hôte du serveur dans le tunnel WireGuard.",
        OpenfinErrorLocalizationKeys.wireguardUnsupportedOnWeb:
            "Le tunnel WireGuard intégré n'est pas pris en charge sur Web.",
        OpenfinErrorLocalizationKeys.jellyfinInvalidCredentials:
            "Jellyfin a refusé le nom d'utilisateur ou le mot de passe.",
        OpenfinErrorLocalizationKeys.jellyfinServerUnreachable:
            'Impossible de joindre le serveur Jellyfin.',
        OpenfinErrorLocalizationKeys.jellyfinServerTimeout:
            'Le serveur Jellyfin met trop de temps à répondre.',
        OpenfinErrorLocalizationKeys.jellyfinTlsCertificateError:
            'La vérification du certificat TLS a échoué pour le serveur Jellyfin.',
        OpenfinErrorLocalizationKeys.jellyfinServerNotInitialized:
            "Ce serveur Jellyfin n'a pas encore terminé sa configuration initiale.",
        OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse:
            'Le serveur Jellyfin a renvoyé une réponse inattendue.',
        OpenfinErrorLocalizationKeys.jellyfinInsufficientPermissions:
            'Ce compte Jellyfin est désactivé ou manque des permissions requises.',
        OpenfinErrorLocalizationKeys.jellyfinMissingAccessToken:
            "Jellyfin a accepté la connexion sans renvoyer de jeton d'accès.",
        OpenfinErrorLocalizationKeys.jellyfinSessionExpired:
            'La session Jellyfin a expiré. Reconnectez-vous sur votre TV.',
        OpenfinErrorLocalizationKeys.jellyfinConnectorNotConfigured:
            "Le connecteur Jellyfin n'est pas disponible dans cette version.",
        OpenfinErrorLocalizationKeys.seerrInvalidCredentials:
            'Seerr a refusé les identifiants du compte.',
        OpenfinErrorLocalizationKeys.seerrServerUnreachable:
            'Impossible de joindre le serveur Seerr.',
        OpenfinErrorLocalizationKeys.seerrServerTimeout:
            'Le serveur Seerr met trop de temps à répondre.',
        OpenfinErrorLocalizationKeys.seerrTlsCertificateError:
            'La vérification du certificat TLS a échoué pour le serveur Seerr.',
        OpenfinErrorLocalizationKeys.seerrServerNotInitialized:
            "Ce serveur Seerr n'a pas encore terminé sa configuration initiale.",
        OpenfinErrorLocalizationKeys.seerrLocalLoginDisabled:
            'La connexion par compte local Seerr est désactivée. Essayez Compte Jellyfin.',
        OpenfinErrorLocalizationKeys.seerrJellyfinLoginUnavailable:
            "La connexion par compte Jellyfin n'est pas configurée sur ce serveur Seerr. Essayez Compte local.",
        OpenfinErrorLocalizationKeys.seerrUnexpectedResponse:
            'Le serveur Seerr a renvoyé une réponse inattendue.',
        OpenfinErrorLocalizationKeys.seerrInsufficientPermissions:
            'Ce compte Seerr ne dispose pas des permissions nécessaires.',
        OpenfinErrorLocalizationKeys.seerrMissingSessionCookie:
            'Seerr a accepté la connexion sans renvoyer de cookie de session.',
        OpenfinErrorLocalizationKeys.seerrSessionExpired:
            'La session Seerr a expiré. Reconnectez-vous sur votre TV.',
        OpenfinErrorLocalizationKeys.seerrConnectorNotConfigured:
            "Le connecteur Seerr n'est pas disponible dans cette version.",
        OpenfinErrorLocalizationKeys.secureStorageWriteFailed:
            "Impossible d'enregistrer les identifiants chiffrés dans le trousseau TV.",
        OpenfinErrorLocalizationKeys.secureStorageReadFailed:
            'Impossible de lire les identifiants chiffrés du trousseau TV.',
        OpenfinErrorLocalizationKeys.secureCredentialsCorrupted:
            'Les identifiants chiffrés sur la TV étaient corrompus. Reconnectez-vous.',
        OpenfinErrorLocalizationKeys.missingVpnModeServerUrl:
            'Une URL de serveur en mode VPN est requise lorsque le mode VPN est actif.',
        OpenfinErrorLocalizationKeys.unexpected:
            "Une erreur inattendue s'est produite lors de l'application de la configuration.",
      },
    };
  }
}
