import 'package:feature_settings/feature_settings.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('SettingsErrorMessageResolverTest', () {
    /// Every `OpenfinErrorLocalizationKeys` constant mapped to the resolver
    /// accessor that must return its dedicated copy.
    final Map<String, String Function(FeatureSettingsLocalizations)>
    expectedMessageByKey =
        <String, String Function(FeatureSettingsLocalizations)>{
          OpenfinErrorLocalizationKeys.invalidLocaleCode:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorInvalidLocaleCode,
          OpenfinErrorLocalizationKeys.emptyThemePreferencesUpdate:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorEmptyThemePreferencesUpdate,
          OpenfinErrorLocalizationKeys.invalidAccentColor:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorInvalidAccentColor,
          OpenfinErrorLocalizationKeys.coreModuleCannotBeDisabled:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorCoreModuleCannotBeDisabled,
          OpenfinErrorLocalizationKeys.featureFlagNotFound:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorFeatureFlagNotFound,
          OpenfinErrorLocalizationKeys.preferencesStorageCorrupted:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorPreferencesStorageCorrupted,
          OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorPreferencesStorageWriteFailed,
          OpenfinErrorLocalizationKeys.invalidServerUrl:
              (FeatureSettingsLocalizations l10n) => l10n.errorInvalidServerUrl,
          OpenfinErrorLocalizationKeys.invalidServerCredentials:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorInvalidServerCredentials,
          OpenfinErrorLocalizationKeys.secureCredentialsCorrupted:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorSecureCredentialsCorrupted,
          OpenfinErrorLocalizationKeys.secureStorageReadFailed:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorSecureStorageReadFailed,
          OpenfinErrorLocalizationKeys.secureStorageWriteFailed:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorSecureStorageWriteFailed,
          OpenfinErrorLocalizationKeys.playerCastVpnRelayNoLocalNetwork:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorPlayerCastVpnRelayNoLocalNetwork,
          OpenfinErrorLocalizationKeys.playerCastVpnRelayUnavailable:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorPlayerCastVpnRelayUnavailable,
          OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorPlayerCastVpnRelayStartFailed,
          OpenfinErrorLocalizationKeys
                  .playerCastVpnRelayForegroundServiceFailed:
              (FeatureSettingsLocalizations l10n) =>
                  l10n.errorPlayerCastVpnRelayForegroundServiceFailed,
          OpenfinErrorLocalizationKeys.unexpected:
              (FeatureSettingsLocalizations l10n) => l10n.errorUnexpected,
        };

    OpenfinError buildError(String localizationKey) {
      return OpenfinError(
        code: 'TEST_CODE',
        localizationKey: localizationKey,
        technicalMessage: 'technical details',
      );
    }

    Future<FeatureSettingsLocalizations> loadLocalizations(
      String languageCode,
    ) {
      return FeatureSettingsLocalizations.delegate.load(Locale(languageCode));
    }

    // Context: Every OpenfinErrorLocalizationKeys constant is resolved against the English bundle.
    // Expected result: Each key returns its dedicated non-empty copy and none degrades to the generic unexpected fallback.
    test(
      'resolve_everyLocalizationKeyInEnglish_returnsDedicatedCopy',
      () async {
        final FeatureSettingsLocalizations localizations =
            await loadLocalizations('en');

        for (final MapEntry<
              String,
              String Function(FeatureSettingsLocalizations)
            >
            entry
            in expectedMessageByKey.entries) {
          final String resolved = SettingsErrorMessageResolver.resolve(
            localizations: localizations,
            error: buildError(entry.key),
          );

          expect(resolved, entry.value(localizations), reason: entry.key);
          expect(resolved.trim(), isNotEmpty, reason: entry.key);
          if (entry.key != OpenfinErrorLocalizationKeys.unexpected) {
            expect(
              resolved,
              isNot(localizations.errorUnexpected),
              reason: entry.key,
            );
          }
        }
      },
    );

    // Context: Every OpenfinErrorLocalizationKeys constant is resolved against the French bundle.
    // Expected result: Each key returns its dedicated French copy, never the fallback and never identical to the English text.
    test(
      'resolve_everyLocalizationKeyInFrench_returnsTranslatedCopy',
      () async {
        final FeatureSettingsLocalizations englishLocalizations =
            await loadLocalizations('en');
        final FeatureSettingsLocalizations frenchLocalizations =
            await loadLocalizations('fr');

        for (final MapEntry<
              String,
              String Function(FeatureSettingsLocalizations)
            >
            entry
            in expectedMessageByKey.entries) {
          final String resolved = SettingsErrorMessageResolver.resolve(
            localizations: frenchLocalizations,
            error: buildError(entry.key),
          );

          expect(resolved, entry.value(frenchLocalizations), reason: entry.key);
          expect(resolved.trim(), isNotEmpty, reason: entry.key);
          expect(
            resolved,
            isNot(entry.value(englishLocalizations)),
            reason: '${entry.key} must be translated to French',
          );
          if (entry.key != OpenfinErrorLocalizationKeys.unexpected) {
            expect(
              resolved,
              isNot(frenchLocalizations.errorUnexpected),
              reason: entry.key,
            );
          }
        }
      },
    );

    // Context: The error carries a localization key that no bundle defines.
    // Expected result: The resolver degrades to the localized generic unexpected message instead of throwing.
    test('resolve_unknownLocalizationKey_returnsUnexpectedFallback', () async {
      final FeatureSettingsLocalizations localizations =
          await loadLocalizations('fr');

      final String resolved = SettingsErrorMessageResolver.resolve(
        localizations: localizations,
        error: buildError('errorDoesNotExist'),
      );

      expect(resolved, localizations.errorUnexpected);
    });
  });
}
