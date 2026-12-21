import 'package:feature_library/src/l10n/generated/feature_library_localizations.dart';
import 'package:feature_library/src/l10n/generated/feature_library_localizations_en.dart';
import 'package:feature_library/src/l10n/generated/feature_library_localizations_fr.dart';
import 'package:feature_library/src/presentation/widgets/detail/library_media_credits_contract_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('LibraryMediaCreditsContractMapperTest', () {
    final FeatureLibraryLocalizations enLocalizations =
        FeatureLibraryLocalizationsEn();
    final FeatureLibraryLocalizations frLocalizations =
        FeatureLibraryLocalizationsFr();

    final MediaCredits sampleMovieCredits = MediaCredits(
      primaryCrewNames: const <String>['Denis Villeneuve'],
      writers: const <String>['Jon Spaihts', 'Denis Villeneuve'],
      studios: const <String>['Legendary Pictures'],
      cast: const <MediaCastMember>[
        MediaCastMember(
          id: 'p-1',
          name: 'Timothée Chalamet',
          role: 'Paul Atreides',
        ),
        MediaCastMember(name: 'Zendaya'),
      ],
    );

    // Context: capability.detail.credits is disabled while credits contain populated crew, studios, and cast.
    // Expected result: mapToSectionData returns null so the detail screen omits the credits section completely.
    test('mapToSectionData_capabilityDisabled_returnsNull', () {
      final MediaDetailCreditsSectionData? result =
          LibraryMediaCreditsContractMapper.mapToSectionData(
            credits: sampleMovieCredits,
            preferences: MediaDetailDisplayPreferences.defaults,
            isCreditsCapabilityEnabled: false,
            localizations: enLocalizations,
          );

      expect(result, isNull);
    });

    // Context: Credits contain singular and plural counts (including 7 writers triggering the 5-name overflow cap) mapped in English and French.
    // Expected result: Resolves exact singular/plural EN and FR labels and appends localized "+2 more" / "+2 autres" overflow suffixes.
    test(
      'mapToSectionData_singularAndPluralCounts_resolvesEnAndFrLabelsAndOverflow',
      () {
        final MediaCredits multiCredits = MediaCredits(
          primaryCrewNames: const <String>['Director One', 'Director Two'],
          writers: const <String>[
            'Writer 1',
            'Writer 2',
            'Writer 3',
            'Writer 4',
            'Writer 5',
            'Writer 6',
            'Writer 7',
          ],
          studios: const <String>['Studio One'],
          cast: const <MediaCastMember>[
            MediaCastMember(id: 'p-1', name: 'Actor One', role: 'Lead'),
          ],
        );

        final MediaDetailCreditsSectionData? enSection =
            LibraryMediaCreditsContractMapper.mapToSectionData(
              credits: multiCredits,
              preferences: MediaDetailDisplayPreferences.defaults,
              isCreditsCapabilityEnabled: true,
              localizations: enLocalizations,
            );
        final MediaDetailCreditsSectionData? frSection =
            LibraryMediaCreditsContractMapper.mapToSectionData(
              credits: multiCredits,
              preferences: MediaDetailDisplayPreferences.defaults,
              isCreditsCapabilityEnabled: true,
              localizations: frLocalizations,
            );

        expect(enSection, isNotNull);
        expect(enSection!.creditRows, hasLength(3));
        expect(enSection.creditRows[0].label, 'Directors');
        expect(enSection.creditRows[0].value, 'Director One, Director Two');
        expect(enSection.creditRows[1].label, 'Writers');
        expect(
          enSection.creditRows[1].value,
          'Writer 1, Writer 2, Writer 3, Writer 4, Writer 5 +2 more',
        );
        expect(enSection.creditRows[2].label, 'Studio');
        expect(enSection.creditRows[2].value, 'Studio One');
        expect(enSection.castSectionTitle, 'Cast');

        expect(frSection, isNotNull);
        expect(frSection!.creditRows[0].label, 'Réalisateurs');
        expect(frSection.creditRows[1].label, 'Scénaristes');
        expect(
          frSection.creditRows[1].value,
          'Writer 1, Writer 2, Writer 3, Writer 4, Writer 5 +2 autres',
        );
        expect(frSection.creditRows[2].label, 'Studio');
        expect(frSection.castSectionTitle, 'Distribution');

        final MediaDetailCreditsSectionData? singularEn =
            LibraryMediaCreditsContractMapper.mapToSectionData(
              credits: sampleMovieCredits,
              preferences: MediaDetailDisplayPreferences.defaults,
              isCreditsCapabilityEnabled: true,
              localizations: enLocalizations,
            );
        expect(singularEn!.creditRows[0].label, 'Director');
      },
    );

    // Context: Individual visibility toggles (showCreditsCrew, showCreditsStudios, showCreditsCast) are turned OFF selectively.
    // Expected result: Omits only the disabled subsections and returns null when all three toggles are OFF.
    test(
      'mapToSectionData_individualPreferencesOff_omitsOnlyDisabledSubsections',
      () {
        final MediaDetailCreditsSectionData? noCrew =
            LibraryMediaCreditsContractMapper.mapToSectionData(
              credits: sampleMovieCredits,
              preferences: const MediaDetailDisplayPreferences(
                showCreditsCrew: false,
              ),
              isCreditsCapabilityEnabled: true,
              localizations: enLocalizations,
            );
        expect(noCrew, isNotNull);
        expect(noCrew!.creditRows, hasLength(1));
        expect(noCrew.creditRows.single.label, 'Studio');
        expect(noCrew.castMembers, hasLength(2));

        final MediaDetailCreditsSectionData? noCast =
            LibraryMediaCreditsContractMapper.mapToSectionData(
              credits: sampleMovieCredits,
              preferences: const MediaDetailDisplayPreferences(
                showCreditsCast: false,
              ),
              isCreditsCapabilityEnabled: true,
              localizations: enLocalizations,
            );
        expect(noCast, isNotNull);
        expect(noCast!.creditRows, hasLength(3));
        expect(noCast.castMembers, isEmpty);
        expect(noCast.castSectionTitle, isNull);

        final MediaDetailCreditsSectionData? allHidden =
            LibraryMediaCreditsContractMapper.mapToSectionData(
              credits: sampleMovieCredits,
              preferences: const MediaDetailDisplayPreferences(
                showCreditsCrew: false,
                showCreditsStudios: false,
                showCreditsCast: false,
              ),
              isCreditsCapabilityEnabled: true,
              localizations: enLocalizations,
            );
        expect(allHidden, isNull);
      },
    );

    // Context: Cast list contains one actor with a character role and one actor without a role, mapped in English and French.
    // Expected result: Emits "{actor} as {role}" / "{actor} dans le rôle de {role}" when role is present and falls back to "{actor}" when absent.
    test(
      'mapToSectionData_castWithAndWithoutRole_buildsAccessibleRoleSemantics',
      () {
        final MediaDetailCreditsSectionData? enSection =
            LibraryMediaCreditsContractMapper.mapToSectionData(
              credits: sampleMovieCredits,
              preferences: MediaDetailDisplayPreferences.defaults,
              isCreditsCapabilityEnabled: true,
              localizations: enLocalizations,
            );
        final MediaDetailCreditsSectionData? frSection =
            LibraryMediaCreditsContractMapper.mapToSectionData(
              credits: sampleMovieCredits,
              preferences: MediaDetailDisplayPreferences.defaults,
              isCreditsCapabilityEnabled: true,
              localizations: frLocalizations,
            );

        expect(
          enSection!.castMembers[0].semanticsLabel,
          'Timothée Chalamet as Paul Atreides',
        );
        expect(enSection.castMembers[1].role, isNull);
        expect(enSection.castMembers[1].semanticsLabel, 'Zendaya');

        expect(
          frSection!.castMembers[0].semanticsLabel,
          'Timothée Chalamet dans le rôle de Paul Atreides',
        );
        expect(frSection.castMembers[1].semanticsLabel, 'Zendaya');
      },
    );
  });
}
