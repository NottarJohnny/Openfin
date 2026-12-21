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

    // Context: Resolving localized title and description for the player.feature.cast capability flag in English and French.
    // Expected result: Returns distinct, non-empty EN and FR localized copy that does not fall back to raw flag IDs or translation keys.
    test('resolveTitleAndDescription_playerFeatureCast_returnsEnAndFrCopy', () {
      final FeatureFlagDefinition castFlagDefinition = FeatureFlagDefinition(
        id: FeatureFlagIds.playerFeatureCast,
        titleKey: 'flagPlayerFeatureCastTitle',
        descriptionKey: 'flagPlayerFeatureCastDescription',
        scope: FeatureFlagScope.capability,
        lifecycle: FeatureFlagLifecycle.permanent,
        defaultEnabled: true,
      );

      final FeatureSettingsLocalizations englishLocalizations =
          FeatureSettingsLocalizationsEn();
      final FeatureSettingsLocalizations frenchLocalizations =
          FeatureSettingsLocalizationsFr();

      final String englishTitle = FeatureFlagLabelResolver.resolveTitle(
        localizations: englishLocalizations,
        definition: castFlagDefinition,
      );
      final String englishDescription =
          FeatureFlagLabelResolver.resolveDescription(
            localizations: englishLocalizations,
            definition: castFlagDefinition,
          );
      final String frenchTitle = FeatureFlagLabelResolver.resolveTitle(
        localizations: frenchLocalizations,
        definition: castFlagDefinition,
      );
      final String frenchDescription =
          FeatureFlagLabelResolver.resolveDescription(
            localizations: frenchLocalizations,
            definition: castFlagDefinition,
          );

      expect(englishTitle.trim(), isNotEmpty);
      expect(englishTitle, isNot(castFlagDefinition.id));
      expect(englishTitle, isNot(castFlagDefinition.titleKey));
      expect(englishDescription.trim(), isNotEmpty);
      expect(englishDescription, isNot(castFlagDefinition.descriptionKey));

      expect(frenchTitle.trim(), isNotEmpty);
      expect(frenchTitle, isNot(castFlagDefinition.id));
      expect(frenchTitle, isNot(castFlagDefinition.titleKey));
      expect(frenchDescription.trim(), isNotEmpty);
      expect(frenchDescription, isNot(castFlagDefinition.descriptionKey));
      expect(frenchDescription, isNot(englishDescription));
    });

    // Context: Resolving localized title and description for the player.feature.cast_vpn_relay capability flag in English and French.
    // Expected result: Returns distinct, non-empty EN and FR localized copy without falling back to raw flag IDs or keys.
    test(
      'resolveTitleAndDescription_playerFeatureCastVpnRelay_returnsEnAndFrCopy',
      () {
        final FeatureFlagDefinition vpnRelayDefinition = FeatureFlagDefinition(
          id: FeatureFlagIds.playerFeatureCastVpnRelay,
          titleKey: 'flagPlayerFeatureCastVpnRelayTitle',
          descriptionKey: 'flagPlayerFeatureCastVpnRelayDescription',
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
        );

        final FeatureSettingsLocalizations enL10n =
            FeatureSettingsLocalizationsEn();
        final FeatureSettingsLocalizations frL10n =
            FeatureSettingsLocalizationsFr();

        final String enTitle = FeatureFlagLabelResolver.resolveTitle(
          localizations: enL10n,
          definition: vpnRelayDefinition,
        );
        final String enDesc = FeatureFlagLabelResolver.resolveDescription(
          localizations: enL10n,
          definition: vpnRelayDefinition,
        );
        final String frTitle = FeatureFlagLabelResolver.resolveTitle(
          localizations: frL10n,
          definition: vpnRelayDefinition,
        );
        final String frDesc = FeatureFlagLabelResolver.resolveDescription(
          localizations: frL10n,
          definition: vpnRelayDefinition,
        );

        expect(enTitle, 'Cast over WireGuard VPN');
        expect(enDesc.trim(), isNotEmpty);
        expect(enDesc, isNot(vpnRelayDefinition.descriptionKey));
        expect(frTitle, 'Diffusion via VPN WireGuard');
        expect(frDesc.trim(), isNotEmpty);
        expect(frDesc, isNot(vpnRelayDefinition.descriptionKey));
        expect(frDesc, isNot(enDesc));
      },
    );

    // Context: Resolving localized title and description for capability.detail.credits in English and French.
    // Expected result: Returns distinct, non-empty EN and FR localized copy without falling back to raw flag IDs or keys.
    test(
      'resolveTitleAndDescription_capabilityDetailCredits_returnsEnAndFrCopy',
      () {
        final FeatureFlagDefinition creditsDefinition = FeatureFlagDefinition(
          id: FeatureFlagIds.capabilityDetailCredits,
          titleKey: 'flagCapabilityDetailCreditsTitle',
          descriptionKey: 'flagCapabilityDetailCreditsDescription',
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
        );

        final FeatureSettingsLocalizations enL10n =
            FeatureSettingsLocalizationsEn();
        final FeatureSettingsLocalizations frL10n =
            FeatureSettingsLocalizationsFr();

        final String enTitle = FeatureFlagLabelResolver.resolveTitle(
          localizations: enL10n,
          definition: creditsDefinition,
        );
        final String enDesc = FeatureFlagLabelResolver.resolveDescription(
          localizations: enL10n,
          definition: creditsDefinition,
        );
        final String frTitle = FeatureFlagLabelResolver.resolveTitle(
          localizations: frL10n,
          definition: creditsDefinition,
        );
        final String frDesc = FeatureFlagLabelResolver.resolveDescription(
          localizations: frL10n,
          definition: creditsDefinition,
        );

        expect(enTitle, 'Media Detail Credits & Cast');
        expect(enDesc.trim(), isNotEmpty);
        expect(enDesc, isNot(creditsDefinition.descriptionKey));
        expect(frTitle, 'Crédits et distribution (détails média)');
        expect(frDesc.trim(), isNotEmpty);
        expect(frDesc, isNot(creditsDefinition.descriptionKey));
        expect(frDesc, isNot(enDesc));
      },
    );
  });
}
