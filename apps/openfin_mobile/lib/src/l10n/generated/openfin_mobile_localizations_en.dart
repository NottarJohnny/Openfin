// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'openfin_mobile_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class OpenfinMobileLocalizationsEn extends OpenfinMobileLocalizations {
  OpenfinMobileLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Openfin';

  @override
  String get dockDestinationCatalogue => 'Catalogue';

  @override
  String get dockDestinationMovies => 'Movies';

  @override
  String get dockDestinationSeries => 'Series';

  @override
  String get dockDestinationSettings => 'Settings';

  @override
  String dockDestinationSemantics(String label) {
    return '$label tab';
  }

  @override
  String get integrationNameJellyfin => 'Jellyfin';

  @override
  String get integrationNameSeerr => 'Seerr';

  @override
  String unconfiguredServerTitle(String integrationName) {
    return '$integrationName Server Not Configured';
  }

  @override
  String unconfiguredServerMessage(String moduleName, String integrationName) {
    return '$moduleName requires a connected $integrationName server. Configure your connection in Settings to unlock this module.';
  }

  @override
  String get unconfiguredServerActionButton => 'Configure in Settings';

  @override
  String get moduleErrorFallbackTitle => 'Module unavailable';

  @override
  String get moduleErrorFallbackMessage =>
      'This module encountered an unexpected error and was safely isolated from the rest of Openfin.';

  @override
  String get moduleErrorRetryButton => 'Retry';

  @override
  String get errorBannerTitle => 'Unable to complete action';

  @override
  String get errorBannerDismissButton => 'Dismiss';

  @override
  String get errorInvalidLocaleCode => 'The requested language tag is invalid.';

  @override
  String get errorEmptyThemePreferencesUpdate =>
      'No appearance changes were provided.';

  @override
  String get errorInvalidAccentColor =>
      'Selected accent color is invalid. Previous appearance was preserved.';

  @override
  String get errorCoreModuleCannotBeDisabled =>
      'Settings is a core module and cannot be disabled.';

  @override
  String get errorFeatureFlagNotFound =>
      'The requested feature flag could not be found.';

  @override
  String get errorPreferencesStorageCorrupted =>
      'Some saved local preferences were corrupted and have been restored to safe defaults.';

  @override
  String get errorPreferencesStorageWriteFailed =>
      'Unable to save your preference locally. Your previous setting remains active.';

  @override
  String get errorInvalidServerUrl =>
      'Enter a valid HTTPS server URL (https://...). Unencrypted HTTP connections are not permitted.';

  @override
  String get errorInvalidServerCredentials =>
      'Server credentials are incomplete. Check the required account and token fields.';

  @override
  String get errorSecureCredentialsCorrupted =>
      'Saved server session credentials were corrupted. Please sign in again.';

  @override
  String get errorSecureStorageReadFailed =>
      'Unable to read encrypted credentials from the system keyring. Unlock your device storage and try again.';

  @override
  String get errorSecureStorageWriteFailed =>
      'Unable to save encrypted credentials to the system keyring. No secrets were written to local storage.';

  @override
  String get errorUnexpected =>
      'An unexpected error occurred. Safe defaults remain active.';
}
