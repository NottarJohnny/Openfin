import 'generated/feature_catalogue_localizations.dart';

/// Provides the curated ISO 639-1 original-language options and localized
/// display labels for the Catalogue Filter Popup.
abstract final class CatalogueLanguageLabelResolver {
  /// Ordered list of common ISO 639-1 original language codes offered in the
  /// Catalogue Filter Popup.
  static const List<String> supportedLanguageCodes = <String>[
    'en',
    'fr',
    'ja',
    'ko',
    'es',
    'de',
    'it',
    'pt',
    'zh',
    'hi',
  ];

  /// Resolves an ISO 639-1 [languageCode] into its localized display label.
  static String resolveLabel({
    required String languageCode,
    required FeatureCatalogueLocalizations localizations,
  }) {
    return switch (languageCode.trim().toLowerCase()) {
      'en' => localizations.catalogueLanguageEnglish,
      'fr' => localizations.catalogueLanguageFrench,
      'ja' => localizations.catalogueLanguageJapanese,
      'ko' => localizations.catalogueLanguageKorean,
      'es' => localizations.catalogueLanguageSpanish,
      'de' => localizations.catalogueLanguageGerman,
      'it' => localizations.catalogueLanguageItalian,
      'pt' => localizations.catalogueLanguagePortuguese,
      'zh' => localizations.catalogueLanguageChinese,
      'hi' => localizations.catalogueLanguageHindi,
      _ => languageCode.toUpperCase(),
    };
  }
}
