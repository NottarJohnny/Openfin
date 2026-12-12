import 'package:feature_settings/src/l10n/feature_flag_label_resolver.dart';
import 'package:feature_settings/src/l10n/generated/feature_settings_localizations.dart';
import 'package:feature_settings/src/l10n/generated/feature_settings_localizations_en.dart';
import 'package:feature_settings/src/l10n/generated/feature_settings_localizations_fr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('FeatureFlagLabelResolverTest', () {
    final List<FeatureFlagDefinition> forYouFlagDefinitions =
        <FeatureFlagDefinition>[
          FeatureFlagDefinition(
            id: FeatureFlagIds.sectionCatalogueTrending,
            titleKey: 'flagSectionCatalogueTrendingTitle',
            descriptionKey: 'flagSectionCatalogueTrendingDescription',
            scope: FeatureFlagScope.section,
            lifecycle: FeatureFlagLifecycle.permanent,
            defaultEnabled: true,
          ),
          FeatureFlagDefinition(
            id: FeatureFlagIds.sectionCatalogueRecommendations,
            titleKey: 'flagSectionCatalogueRecommendationsTitle',
            descriptionKey: 'flagSectionCatalogueRecommendationsDescription',
            scope: FeatureFlagScope.section,
            lifecycle: FeatureFlagLifecycle.permanent,
            defaultEnabled: true,
          ),
          FeatureFlagDefinition(
            id: FeatureFlagIds.sectionCatalogueWatchlist,
            titleKey: 'flagSectionCatalogueWatchlistTitle',
            descriptionKey: 'flagSectionCatalogueWatchlistDescription',
            scope: FeatureFlagScope.section,
            lifecycle: FeatureFlagLifecycle.permanent,
            defaultEnabled: true,
          ),
          FeatureFlagDefinition(
            id: FeatureFlagIds.sectionCatalogueRecentRequests,
            titleKey: 'flagSectionCatalogueRecentRequestsTitle',
            descriptionKey: 'flagSectionCatalogueRecentRequestsDescription',
            scope: FeatureFlagScope.section,
            lifecycle: FeatureFlagLifecycle.permanent,
            defaultEnabled: true,
          ),
          FeatureFlagDefinition(
            id: FeatureFlagIds.sectionCataloguePopularMovies,
            titleKey: 'flagSectionCataloguePopularMoviesTitle',
            descriptionKey: 'flagSectionCataloguePopularMoviesDescription',
            scope: FeatureFlagScope.section,
            lifecycle: FeatureFlagLifecycle.permanent,
            defaultEnabled: true,
          ),
          FeatureFlagDefinition(
            id: FeatureFlagIds.sectionCataloguePopularSeries,
            titleKey: 'flagSectionCataloguePopularSeriesTitle',
            descriptionKey: 'flagSectionCataloguePopularSeriesDescription',
            scope: FeatureFlagScope.section,
            lifecycle: FeatureFlagLifecycle.permanent,
            defaultEnabled: true,
          ),
          FeatureFlagDefinition(
            id: FeatureFlagIds.sectionCatalogueUpcomingMovies,
            titleKey: 'flagSectionCatalogueUpcomingMoviesTitle',
            descriptionKey: 'flagSectionCatalogueUpcomingMoviesDescription',
            scope: FeatureFlagScope.section,
            lifecycle: FeatureFlagLifecycle.permanent,
            defaultEnabled: true,
          ),
          FeatureFlagDefinition(
            id: FeatureFlagIds.sectionCatalogueUpcomingSeries,
            titleKey: 'flagSectionCatalogueUpcomingSeriesTitle',
            descriptionKey: 'flagSectionCatalogueUpcomingSeriesDescription',
            scope: FeatureFlagScope.section,
            lifecycle: FeatureFlagLifecycle.permanent,
            defaultEnabled: true,
          ),
        ];

    // Context: Resolving localized titles and descriptions for all 8 For You section flags in English and French.
    // Expected result: Every flag resolves to a non-empty localized title and description distinct from raw flag IDs/keys in both EN and FR.
    test(
      'resolveTitleAndDescription_forYouSectionFlags_returnsLocalizedEnAndFrCopy',
      () {
        final List<FeatureSettingsLocalizations> locales =
            <FeatureSettingsLocalizations>[
              FeatureSettingsLocalizationsEn(),
              FeatureSettingsLocalizationsFr(),
            ];

        for (final FeatureSettingsLocalizations localizations in locales) {
          for (final FeatureFlagDefinition definition
              in forYouFlagDefinitions) {
            final String title = FeatureFlagLabelResolver.resolveTitle(
              localizations: localizations,
              definition: definition,
            );
            final String description =
                FeatureFlagLabelResolver.resolveDescription(
                  localizations: localizations,
                  definition: definition,
                );

            expect(title.trim(), isNotEmpty);
            expect(title, isNot(definition.id));
            expect(title, isNot(definition.titleKey));

            expect(description.trim(), isNotEmpty);
            expect(description, isNot(definition.descriptionKey));
          }
        }
      },
    );
  });
}
