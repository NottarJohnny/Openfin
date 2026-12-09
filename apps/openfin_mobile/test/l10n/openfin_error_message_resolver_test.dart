import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_mobile/src/l10n/generated/openfin_mobile_localizations.dart';
import 'package:openfin_mobile/src/l10n/openfin_error_message_resolver.dart';

void main() {
  group('OpenfinErrorMessageResolverTest', () {
    /// Every `OpenfinErrorLocalizationKeys` constant mapped to the localization
    /// accessor that must return its dedicated copy.
    final Map<String, String Function(OpenfinMobileLocalizations)>
    expectedMessageByKey =
        <String, String Function(OpenfinMobileLocalizations)>{
          OpenfinErrorLocalizationKeys.invalidLocaleCode:
              (OpenfinMobileLocalizations l10n) => l10n.errorInvalidLocaleCode,
          OpenfinErrorLocalizationKeys.emptyThemePreferencesUpdate:
              (OpenfinMobileLocalizations l10n) =>
                  l10n.errorEmptyThemePreferencesUpdate,
          OpenfinErrorLocalizationKeys.invalidAccentColor:
              (OpenfinMobileLocalizations l10n) => l10n.errorInvalidAccentColor,
          OpenfinErrorLocalizationKeys.coreModuleCannotBeDisabled:
              (OpenfinMobileLocalizations l10n) =>
                  l10n.errorCoreModuleCannotBeDisabled,
          OpenfinErrorLocalizationKeys.featureFlagNotFound:
              (OpenfinMobileLocalizations l10n) =>
                  l10n.errorFeatureFlagNotFound,
          OpenfinErrorLocalizationKeys.preferencesStorageCorrupted:
              (OpenfinMobileLocalizations l10n) =>
                  l10n.errorPreferencesStorageCorrupted,
          OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed:
              (OpenfinMobileLocalizations l10n) =>
                  l10n.errorPreferencesStorageWriteFailed,
          OpenfinErrorLocalizationKeys.invalidServerUrl:
              (OpenfinMobileLocalizations l10n) => l10n.errorInvalidServerUrl,
          OpenfinErrorLocalizationKeys.invalidServerCredentials:
              (OpenfinMobileLocalizations l10n) =>
                  l10n.errorInvalidServerCredentials,
          OpenfinErrorLocalizationKeys.secureCredentialsCorrupted:
              (OpenfinMobileLocalizations l10n) =>
                  l10n.errorSecureCredentialsCorrupted,
          OpenfinErrorLocalizationKeys.secureStorageReadFailed:
              (OpenfinMobileLocalizations l10n) =>
                  l10n.errorSecureStorageReadFailed,
          OpenfinErrorLocalizationKeys.secureStorageWriteFailed:
              (OpenfinMobileLocalizations l10n) =>
                  l10n.errorSecureStorageWriteFailed,
          OpenfinErrorLocalizationKeys.unexpected:
              (OpenfinMobileLocalizations l10n) => l10n.errorUnexpected,
        };

    OpenfinError buildError(String localizationKey) {
      return OpenfinError(
        code: 'TEST_CODE',
        localizationKey: localizationKey,
        technicalMessage: 'technical details',
      );
    }

    Future<OpenfinMobileLocalizations> loadLocalizations(String languageCode) {
      return OpenfinMobileLocalizations.delegate.load(Locale(languageCode));
    }

    // Context: Every OpenfinErrorLocalizationKeys constant is resolved against the English bundle.
    // Expected result: Each key returns its dedicated non-empty copy and none degrades to the generic unexpected fallback.
    test(
      'resolve_everyLocalizationKeyInEnglish_returnsDedicatedCopy',
      () async {
        final OpenfinMobileLocalizations localizations =
            await loadLocalizations('en');

        for (final MapEntry<String, String Function(OpenfinMobileLocalizations)>
            entry
            in expectedMessageByKey.entries) {
          final String resolved = OpenfinErrorMessageResolver.resolve(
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
        final OpenfinMobileLocalizations englishLocalizations =
            await loadLocalizations('en');
        final OpenfinMobileLocalizations frenchLocalizations =
            await loadLocalizations('fr');

        for (final MapEntry<String, String Function(OpenfinMobileLocalizations)>
            entry
            in expectedMessageByKey.entries) {
          final String resolved = OpenfinErrorMessageResolver.resolve(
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
      final OpenfinMobileLocalizations localizations = await loadLocalizations(
        'fr',
      );

      final String resolved = OpenfinErrorMessageResolver.resolve(
        localizations: localizations,
        error: buildError('errorDoesNotExist'),
      );

      expect(resolved, localizations.errorUnexpected);
    });
  });
}
