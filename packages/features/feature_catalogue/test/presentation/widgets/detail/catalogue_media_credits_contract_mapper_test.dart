import 'package:feature_catalogue/src/l10n/generated/feature_catalogue_localizations.dart';
import 'package:feature_catalogue/src/l10n/generated/feature_catalogue_localizations_en.dart';
import 'package:feature_catalogue/src/l10n/generated/feature_catalogue_localizations_fr.dart';
import 'package:feature_catalogue/src/presentation/widgets/detail/catalogue_media_credits_contract_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('CatalogueMediaCreditsContractMapperTest', () {
    final FeatureCatalogueLocalizations enLocalizations =
        FeatureCatalogueLocalizationsEn();
    final FeatureCatalogueLocalizations frLocalizations =
        FeatureCatalogueLocalizationsFr();

    final MediaCredits sampleTvCredits = MediaCredits(
      primaryCrewRole: MediaPrimaryCrewRole.creator,
      primaryCrewNames: const <String>['Dan Erickson'],
      writers: const <String>['Dan Erickson', 'Wei-Ning Yu'],
      studioRole: MediaStudioRole.network,
      studios: const <String>['Apple TV+', 'HBO'],
      cast: const <MediaCastMember>[
        MediaCastMember(id: '101', name: 'Adam Scott', role: 'Mark Scout'),
        MediaCastMember(id: '102', name: 'Britt Lower'),
      ],
    );

    // Context: capability.detail.credits is disabled while Seerr MediaCredits contain populated creators, networks, and cast.
    // Expected result: mapToSectionData returns null so Catalogue detail views omit the credits section.
    test('mapToSectionData_capabilityDisabled_returnsNull', () {
      final MediaDetailCreditsSectionData? result =
          CatalogueMediaCreditsContractMapper.mapToSectionData(
            credits: sampleTvCredits,
            preferences: MediaDetailDisplayPreferences.defaults,
            isCreditsCapabilityEnabled: false,
            localizations: enLocalizations,
          );

      expect(result, isNull);
    });

    // Context: TV credits include singular/plural creators, writers, and networks (plus overflow > 5 networks) mapped in English and French.
    // Expected result: Resolves Creator/Creators, Network/Networks (Créateur/Créateurs, Chaîne/Chaînes) and localized overflow suffixes.
    test(
      'mapToSectionData_tvNetworksAndCreators_resolvesSingularPluralEnAndFrLabels',
      () {
        final MediaDetailCreditsSectionData? enSection =
            CatalogueMediaCreditsContractMapper.mapToSectionData(
              credits: sampleTvCredits,
              preferences: MediaDetailDisplayPreferences.defaults,
              isCreditsCapabilityEnabled: true,
              localizations: enLocalizations,
            );
        final MediaDetailCreditsSectionData? frSection =
            CatalogueMediaCreditsContractMapper.mapToSectionData(
              credits: sampleTvCredits,
              preferences: MediaDetailDisplayPreferences.defaults,
              isCreditsCapabilityEnabled: true,
              localizations: frLocalizations,
            );

        expect(enSection, isNotNull);
        expect(enSection!.creditRows, hasLength(3));
        expect(enSection.creditRows[0].label, 'Creator');
        expect(enSection.creditRows[0].value, 'Dan Erickson');
        expect(enSection.creditRows[1].label, 'Writers');
        expect(enSection.creditRows[2].label, 'Networks');
        expect(enSection.creditRows[2].value, 'Apple TV+, HBO');
        expect(enSection.castSectionTitle, 'Cast');

        expect(frSection, isNotNull);
        expect(frSection!.creditRows[0].label, 'Créateur');
        expect(frSection.creditRows[1].label, 'Scénaristes');
        expect(frSection.creditRows[2].label, 'Chaînes');
        expect(frSection.castSectionTitle, 'Distribution');

        final MediaCredits overflowTvCredits = MediaCredits(
          primaryCrewRole: MediaPrimaryCrewRole.creator,
          primaryCrewNames: const <String>['Creator A', 'Creator B'],
          studioRole: MediaStudioRole.network,
          studios: const <String>[
            'Net 1',
            'Net 2',
            'Net 3',
            'Net 4',
            'Net 5',
            'Net 6',
          ],
        );

        final MediaDetailCreditsSectionData? frOverflow =
            CatalogueMediaCreditsContractMapper.mapToSectionData(
              credits: overflowTvCredits,
              preferences: MediaDetailDisplayPreferences.defaults,
              isCreditsCapabilityEnabled: true,
              localizations: frLocalizations,
            );
        expect(frOverflow!.creditRows[0].label, 'Créateurs');
        expect(frOverflow.creditRows[1].label, 'Chaînes');
        expect(
          frOverflow.creditRows[1].value,
          'Net 1, Net 2, Net 3, Net 4, Net 5 +1 autres',
        );
      },
    );

    // Context: Individual credits visibility preferences are selectively turned OFF.
    // Expected result: Omits only disabled subsections and returns null when all three toggles are disabled.
    test(
      'mapToSectionData_individualPreferencesOff_omitsOnlyDisabledSubsections',
      () {
        final MediaDetailCreditsSectionData? studiosOnly =
            CatalogueMediaCreditsContractMapper.mapToSectionData(
              credits: sampleTvCredits,
              preferences: const MediaDetailDisplayPreferences(
                showCreditsCrew: false,
                showCreditsCast: false,
              ),
              isCreditsCapabilityEnabled: true,
              localizations: enLocalizations,
            );

        expect(studiosOnly, isNotNull);
        expect(studiosOnly!.creditRows, hasLength(1));
        expect(studiosOnly.creditRows.single.label, 'Networks');
        expect(studiosOnly.castMembers, isEmpty);
        expect(studiosOnly.castSectionTitle, isNull);

        final MediaDetailCreditsSectionData? allOff =
            CatalogueMediaCreditsContractMapper.mapToSectionData(
              credits: sampleTvCredits,
              preferences: const MediaDetailDisplayPreferences(
                showCreditsCrew: false,
                showCreditsStudios: false,
                showCreditsCast: false,
              ),
              isCreditsCapabilityEnabled: true,
              localizations: enLocalizations,
            );
        expect(allOff, isNull);
      },
    );

    // Context: Cast contains an actor with a role and an actor without a role mapped in English and French.
    // Expected result: Produces localized role semantics when role is present and bare actor name when role is absent.
    test(
      'mapToSectionData_castWithAndWithoutRole_buildsAccessibleRoleSemantics',
      () {
        final MediaDetailCreditsSectionData? enSection =
            CatalogueMediaCreditsContractMapper.mapToSectionData(
              credits: sampleTvCredits,
              preferences: MediaDetailDisplayPreferences.defaults,
              isCreditsCapabilityEnabled: true,
              localizations: enLocalizations,
            );
        final MediaDetailCreditsSectionData? frSection =
            CatalogueMediaCreditsContractMapper.mapToSectionData(
              credits: sampleTvCredits,
              preferences: MediaDetailDisplayPreferences.defaults,
              isCreditsCapabilityEnabled: true,
              localizations: frLocalizations,
            );

        expect(
          enSection!.castMembers[0].semanticsLabel,
          'Adam Scott as Mark Scout',
        );
        expect(enSection.castMembers[1].role, isNull);
        expect(enSection.castMembers[1].semanticsLabel, 'Britt Lower');

        expect(
          frSection!.castMembers[0].semanticsLabel,
          'Adam Scott dans le rôle de Mark Scout',
        );
        expect(frSection.castMembers[1].semanticsLabel, 'Britt Lower');
      },
    );
  });
}
