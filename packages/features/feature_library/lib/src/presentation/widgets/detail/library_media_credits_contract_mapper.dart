import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_library_localizations.dart';

/// Pure presentation mapper translating domain [MediaCredits], live
/// [MediaDetailDisplayPreferences], `capability.detail.credits` enablement,
/// and [FeatureLibraryLocalizations] into a pure-UI
/// [MediaDetailCreditsSectionData] for Jellyfin Media Detail views.
abstract final class LibraryMediaCreditsContractMapper {
  /// Builds a [MediaDetailCreditsSectionData] or returns `null` when
  /// [isCreditsCapabilityEnabled] is `false`, [credits] has no entries, or all
  /// enabled credit groups are empty.
  static MediaDetailCreditsSectionData? mapToSectionData({
    required MediaCredits credits,
    required MediaDetailDisplayPreferences preferences,
    required bool isCreditsCapabilityEnabled,
    required FeatureLibraryLocalizations localizations,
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
            ? localizations.libraryDetailCreditsCreatorLabel(
                credits.primaryCrewNames.length,
              )
            : localizations.libraryDetailCreditsDirectorLabel(
                credits.primaryCrewNames.length,
              );
        final String value = MediaCreditsTextFormatter.formatNames(
          names: credits.primaryCrewNames,
          overflowSuffixBuilder: localizations.libraryDetailCreditsOverflowMore,
        );
        creditRows.add(MediaDetailCreditRowData(label: label, value: value));
      }

      if (credits.writers.isNotEmpty) {
        final String label = localizations.libraryDetailCreditsWriterLabel(
          credits.writers.length,
        );
        final String value = MediaCreditsTextFormatter.formatNames(
          names: credits.writers,
          overflowSuffixBuilder: localizations.libraryDetailCreditsOverflowMore,
        );
        creditRows.add(MediaDetailCreditRowData(label: label, value: value));
      }
    }

    if (preferences.showCreditsStudios && credits.studios.isNotEmpty) {
      final String label = credits.studioRole == MediaStudioRole.network
          ? localizations.libraryDetailCreditsNetworkLabel(
              credits.studios.length,
            )
          : localizations.libraryDetailCreditsStudioLabel(
              credits.studios.length,
            );
      final String value = MediaCreditsTextFormatter.formatNames(
        names: credits.studios,
        overflowSuffixBuilder: localizations.libraryDetailCreditsOverflowMore,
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
            ? 'library_cast_${member.id}'
            : 'library_cast_${memberIndex}_${member.name}';
        final String semanticsLabel = hasRole
            ? localizations.libraryDetailCreditsCastRoleSemantics(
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
          ? localizations.libraryDetailCreditsCastTitle
          : null,
      castMembers: castMembers,
    );
  }
}
