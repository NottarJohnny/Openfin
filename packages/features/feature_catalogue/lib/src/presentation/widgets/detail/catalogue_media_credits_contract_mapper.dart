import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Pure presentation mapper translating domain [MediaCredits], live
/// [MediaDetailDisplayPreferences], `capability.detail.credits` enablement,
/// and [FeatureCatalogueLocalizations] into a pure-UI
/// [MediaDetailCreditsSectionData] for Seerr Catalogue Media Detail views.
abstract final class CatalogueMediaCreditsContractMapper {
  /// Builds a [MediaDetailCreditsSectionData] or returns `null` when
  /// [isCreditsCapabilityEnabled] is `false`, [credits] has no entries, or all
  /// enabled credit groups are empty.
  static MediaDetailCreditsSectionData? mapToSectionData({
    required MediaCredits credits,
    required MediaDetailDisplayPreferences preferences,
    required bool isCreditsCapabilityEnabled,
    required FeatureCatalogueLocalizations localizations,
  }) {
    if (!isCreditsCapabilityEnabled || !credits.hasAnyCredits) {
      return null;
    }

    final List<MediaDetailCreditRowData> creditRows =
        <MediaDetailCreditRowData>[];

    if (preferences.showCreditsCrew) {
      if (credits.primaryCrewNames.isNotEmpty) {
        final String label =
            credits.primaryCrewRole == MediaPrimaryCrewRole.creator
            ? localizations.catalogueDetailCreditsCreatorLabel(
                credits.primaryCrewNames.length,
              )
            : localizations.catalogueDetailCreditsDirectorLabel(
                credits.primaryCrewNames.length,
              );
        final String value = MediaCreditsTextFormatter.formatNames(
          names: credits.primaryCrewNames,
          overflowSuffixBuilder:
              localizations.catalogueDetailCreditsOverflowMore,
        );
        creditRows.add(MediaDetailCreditRowData(label: label, value: value));
      }

      if (credits.writers.isNotEmpty) {
        final String label = localizations.catalogueDetailCreditsWriterLabel(
          credits.writers.length,
        );
        final String value = MediaCreditsTextFormatter.formatNames(
          names: credits.writers,
          overflowSuffixBuilder:
              localizations.catalogueDetailCreditsOverflowMore,
        );
        creditRows.add(MediaDetailCreditRowData(label: label, value: value));
      }
    }

    if (preferences.showCreditsStudios && credits.studios.isNotEmpty) {
      final String label = credits.studioRole == MediaStudioRole.network
          ? localizations.catalogueDetailCreditsNetworkLabel(
              credits.studios.length,
            )
          : localizations.catalogueDetailCreditsStudioLabel(
              credits.studios.length,
            );
      final String value = MediaCreditsTextFormatter.formatNames(
        names: credits.studios,
        overflowSuffixBuilder: localizations.catalogueDetailCreditsOverflowMore,
      );
      creditRows.add(MediaDetailCreditRowData(label: label, value: value));
    }

    final List<MediaDetailCastMemberData> castMembers =
        <MediaDetailCastMemberData>[];
    if (preferences.showCreditsCast && credits.cast.isNotEmpty) {
      for (
        int memberIndex = 0;
        memberIndex < credits.cast.length;
        memberIndex += 1
      ) {
        final MediaCastMember member = credits.cast[memberIndex];
        final String? trimmedRole = member.role?.trim();
        final bool hasRole = trimmedRole != null && trimmedRole.isNotEmpty;
        final String memberKey = member.id != null && member.id!.isNotEmpty
            ? 'catalogue_cast_${member.id}'
            : 'catalogue_cast_${memberIndex}_${member.name}';
        final String semanticsLabel = hasRole
            ? localizations.catalogueDetailCreditsCastRoleSemantics(
                member.name,
                trimmedRole,
              )
            : member.name;

        castMembers.add(
          MediaDetailCastMemberData(
            memberKey: memberKey,
            name: member.name,
            role: hasRole ? trimmedRole : null,
            profileImageUrl: member.profileImageUrl,
            semanticsLabel: semanticsLabel,
          ),
        );
      }
    }

    if (creditRows.isEmpty && castMembers.isEmpty) {
      return null;
    }

    return MediaDetailCreditsSectionData(
      creditRows: creditRows,
      castSectionTitle: castMembers.isNotEmpty
          ? localizations.catalogueDetailCreditsCastTitle
          : null,
      castMembers: castMembers,
    );
  }
}
