import 'package:openfin_core/openfin_core.dart';

import '../dtos/seerr_cast_member_dto.dart';
import '../dtos/seerr_crew_member_dto.dart';
import 'seerr_catalogue_item_mapper.dart';

/// Maps raw Seerr `createdBy`, `networks`, `productionCompanies`, and
/// `credits.{crew,cast}` fields into a normalized [MediaCredits] domain entity.
abstract final class SeerrMediaCreditsMapper {
  static const String _directorJob = 'director';
  static const String _creatorJob = 'creator';
  static const String _showrunnerJob = 'showrunner';
  static const String _screenplayJob = 'screenplay';
  static const String _writerJob = 'writer';
  static const String _storyJob = 'story';

  /// Converts raw Seerr detail credit collections into [MediaCredits].
  static MediaCredits toDomain({
    required bool isSeries,
    required List<String> createdBy,
    required List<String> networks,
    required List<String> productionCompanies,
    required List<SeerrCrewMemberDto> crew,
    required List<SeerrCastMemberDto> cast,
    String? canonicalServerUrl,
  }) {
    final List<String> crewDirectors = <String>[];
    final List<String> crewCreatorsOrShowrunners = <String>[];
    final List<String> primaryWriters = <String>[];
    final List<String> storyWriters = <String>[];

    for (final SeerrCrewMemberDto member in crew) {
      final String? normalizedJob = member.job?.trim().toLowerCase();
      switch (normalizedJob) {
        case _directorJob:
          crewDirectors.add(member.name);
        case _creatorJob:
        case _showrunnerJob:
          crewCreatorsOrShowrunners.add(member.name);
        case _screenplayJob:
        case _writerJob:
          primaryWriters.add(member.name);
        case _storyJob:
          storyWriters.add(member.name);
        default:
          break;
      }
    }

    final ({MediaPrimaryCrewRole role, List<String> names}) primaryCrew =
        _resolvePrimaryCrew(
          isSeries: isSeries,
          createdBy: createdBy,
          crewCreatorsOrShowrunners: crewCreatorsOrShowrunners,
          crewDirectors: crewDirectors,
        );

    // WHY: Prioritize `Screenplay` and `Writer` credits strictly before
    // `Story` credits so the 5-name Key Credits cap highlights primary script
    // authors first, while still deduplicating anyone credited in both tiers.
    final List<String> writers = MediaCreditsNormalizer.deduplicateNames(
      <String>[...primaryWriters, ...storyWriters],
    );

    final ({MediaStudioRole role, List<String> names}) studioGroup =
        _resolveStudiosOrNetworks(
          isSeries: isSeries,
          networks: networks,
          productionCompanies: productionCompanies,
        );

    final List<MediaCastMember> normalizedCast = _mapAndSortCast(
      rawCast: cast,
      canonicalServerUrl: canonicalServerUrl,
    );

    final MediaCredits mappedCredits = MediaCredits(
      primaryCrewRole: primaryCrew.role,
      primaryCrewNames: primaryCrew.names,
      writers: writers,
      studioRole: studioGroup.role,
      studios: studioGroup.names,
      cast: normalizedCast,
    );
    return mappedCredits.hasAnyCredits ? mappedCredits : MediaCredits.empty;
  }

  static ({MediaPrimaryCrewRole role, List<String> names}) _resolvePrimaryCrew({
    required bool isSeries,
    required List<String> createdBy,
    required List<String> crewCreatorsOrShowrunners,
    required List<String> crewDirectors,
  }) {
    final List<String> uniqueDirectors =
        MediaCreditsNormalizer.deduplicateNames(crewDirectors);
    if (!isSeries) {
      return (role: MediaPrimaryCrewRole.director, names: uniqueDirectors);
    }

    // WHY: TV series follow a 3-tier creative lead fallback chain:
    // 1. Top-level TMDB `createdBy` (authoritative series creators)
    // 2. Crew entries credited as `Creator` or `Showrunner`
    // 3. Crew `Director` entries (switching the label role to `director` so
    //    limited series and anime with only directors still display accurate
    //    localized labels).
    final List<String> uniqueCreatedBy =
        MediaCreditsNormalizer.deduplicateNames(createdBy);
    if (uniqueCreatedBy.isNotEmpty) {
      return (role: MediaPrimaryCrewRole.creator, names: uniqueCreatedBy);
    }

    final List<String> uniqueCrewCreators =
        MediaCreditsNormalizer.deduplicateNames(crewCreatorsOrShowrunners);
    if (uniqueCrewCreators.isNotEmpty) {
      return (role: MediaPrimaryCrewRole.creator, names: uniqueCrewCreators);
    }

    if (uniqueDirectors.isNotEmpty) {
      return (role: MediaPrimaryCrewRole.director, names: uniqueDirectors);
    }

    return (role: MediaPrimaryCrewRole.creator, names: const <String>[]);
  }

  static ({MediaStudioRole role, List<String> names})
  _resolveStudiosOrNetworks({
    required bool isSeries,
    required List<String> networks,
    required List<String> productionCompanies,
  }) {
    final List<String> uniqueProductionCompanies =
        MediaCreditsNormalizer.deduplicateNames(productionCompanies);
    if (!isSeries) {
      return (role: MediaStudioRole.studio, names: uniqueProductionCompanies);
    }

    // WHY: For TV series, broadcast/streaming `networks` (e.g. HBO, Apple TV+)
    // are prioritized over `productionCompanies`; when `networks` is empty,
    // fall back to `productionCompanies` with the `Studio` / `Studios` label.
    final List<String> uniqueNetworks = MediaCreditsNormalizer.deduplicateNames(
      networks,
    );
    if (uniqueNetworks.isNotEmpty) {
      return (role: MediaStudioRole.network, names: uniqueNetworks);
    }

    return (role: MediaStudioRole.studio, names: uniqueProductionCompanies);
  }

  static List<MediaCastMember> _mapAndSortCast({
    required List<SeerrCastMemberDto> rawCast,
    required String? canonicalServerUrl,
  }) {
    if (rawCast.isEmpty) {
      return const <MediaCastMember>[];
    }

    // WHY: Seerr/TMDB cast lists can arrive unsorted or with missing `order`
    // values on older/partial records. Performing an explicit stable sort by
    // `order` ascending—placing `null` orders strictly after ordered entries
    // while breaking ties by original server index—ensures top-billed actors
    // always lead the rail deterministically before capping at 20.
    final List<({int originalIndex, SeerrCastMemberDto member})> indexedCast =
        <({int originalIndex, SeerrCastMemberDto member})>[
          for (
            int memberIndex = 0;
            memberIndex < rawCast.length;
            memberIndex += 1
          )
            (originalIndex: memberIndex, member: rawCast[memberIndex]),
        ];

    indexedCast.sort((
      ({int originalIndex, SeerrCastMemberDto member}) first,
      ({int originalIndex, SeerrCastMemberDto member}) second,
    ) {
      final int? firstOrder = first.member.order;
      final int? secondOrder = second.member.order;
      if (firstOrder != null && secondOrder != null) {
        final int orderComparison = firstOrder.compareTo(secondOrder);
        if (orderComparison != 0) {
          return orderComparison;
        }
        return first.originalIndex.compareTo(second.originalIndex);
      }
      if (firstOrder != null) {
        return -1;
      }
      if (secondOrder != null) {
        return 1;
      }
      return first.originalIndex.compareTo(second.originalIndex);
    });

    final List<MediaCastMember> mappedCast = <MediaCastMember>[
      for (final ({int originalIndex, SeerrCastMemberDto member}) entry
          in indexedCast)
        MediaCastMember(
          id: entry.member.id?.toString(),
          name: entry.member.name,
          role: entry.member.character,
          profileImageUrl: SeerrCatalogueItemMapper.resolveArtworkUrl(
            rawPath: entry.member.profilePath,
            tmdbBaseUrl: SeerrCatalogueItemMapper.tmdbProfileBaseUrl,
            canonicalServerUrl: canonicalServerUrl,
          ),
        ),
    ];

    return MediaCreditsNormalizer.deduplicateAndCapCast(mappedCast);
  }
}
