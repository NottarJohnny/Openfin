import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_recommendation_seed_dto.dart';

/// Maps raw [JellyfinRecommendationSeedDto] rows into validated, deduplicated
/// [JellyfinRecommendationSeed] domain entities.
abstract final class JellyfinRecommendationSeedMapper {
  /// Maps raw Jellyfin item JSON objects into deduplicated
  /// [JellyfinRecommendationSeed] entries capped at [limit], dropping items
  /// that are not `Movie`/`Series` or lack a strictly positive numeric TMDB ID.
  static List<JellyfinRecommendationSeed> toDomainList({
    required Iterable<Object?> rawItems,
    required int limit,
    Set<String>? seenCompositeKeys,
  }) {
    if (limit <= 0) {
      return const <JellyfinRecommendationSeed>[];
    }

    final Set<String> deduplicationKeys = seenCompositeKeys ?? <String>{};
    final List<JellyfinRecommendationSeed> seeds =
        <JellyfinRecommendationSeed>[];

    for (final Object? rawItem in rawItems) {
      if (seeds.length >= limit) {
        break;
      }
      final JellyfinRecommendationSeedDto? dto =
          JellyfinRecommendationSeedDto.tryFromJson(rawItem);
      if (dto == null) {
        continue;
      }
      final JellyfinRecommendationSeed? seed = tryToDomain(dto);
      if (seed == null) {
        continue;
      }
      final String compositeKey = '${seed.mediaType.name}:${seed.tmdbId}';
      if (!deduplicationKeys.add(compositeKey)) {
        continue;
      }
      seeds.add(seed);
    }

    return List<JellyfinRecommendationSeed>.unmodifiable(seeds);
  }

  /// Converts a single [dto] into a [JellyfinRecommendationSeed], returning
  /// `null` when [dto.type] is unsupported or [dto.tmdbProviderId] is not a
  /// strictly positive integer.
  static JellyfinRecommendationSeed? tryToDomain(
    JellyfinRecommendationSeedDto dto,
  ) {
    final SeerrMediaType? mediaType = switch (dto.type.trim().toLowerCase()) {
      'movie' => SeerrMediaType.movie,
      'series' => SeerrMediaType.tv,
      _ => null,
    };
    if (mediaType == null) {
      return null;
    }

    final int? parsedTmdbId = dto.tmdbProviderId != null
        ? int.tryParse(dto.tmdbProviderId!)
        : null;
    if (parsedTmdbId == null || parsedTmdbId <= 0) {
      return null;
    }

    return JellyfinRecommendationSeed(
      tmdbId: parsedTmdbId,
      mediaType: mediaType,
      title: dto.name,
      jellyfinItemId: dto.id,
      isFavorite: dto.isFavorite,
    );
  }
}
