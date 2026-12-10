import 'package:openfin_core/openfin_core.dart';

import '../dtos/seerr_episode_item_dto.dart';
import 'seerr_catalogue_item_mapper.dart';

/// Maps raw Seerr season episode payloads (`GET api/v1/tv/{id}/season/{n}`)
/// into sorted immutable [SeerrEpisodeItem] domain entities.
abstract final class SeerrEpisodeItemMapper {
  /// Parses a Seerr season detail response payload and extracts its sorted
  /// unmodifiable list of [SeerrEpisodeItem] entities.
  ///
  /// Throws a [FormatException] when [rawJson] is not a JSON object.
  static List<SeerrEpisodeItem> fromSeasonJson(
    Object? rawJson, {
    required int fallbackSeasonNumber,
  }) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Seerr TV season response is not a JSON object.',
      );
    }

    final Object? rawEpisodes = rawJson['episodes'];
    if (rawEpisodes is! List<Object?>) {
      return const <SeerrEpisodeItem>[];
    }

    final List<SeerrEpisodeItem> episodes = <SeerrEpisodeItem>[];
    for (final Object? entry in rawEpisodes) {
      final SeerrEpisodeItemDto? dto = SeerrEpisodeItemDto.tryFromJson(
        entry,
        fallbackSeasonNumber: fallbackSeasonNumber,
      );
      if (dto == null) {
        continue;
      }
      episodes.add(toDomain(dto));
    }

    episodes.sort(
      (SeerrEpisodeItem first, SeerrEpisodeItem second) =>
          first.episodeNumber.compareTo(second.episodeNumber),
    );

    return List<SeerrEpisodeItem>.unmodifiable(episodes);
  }

  /// Converts a single [SeerrEpisodeItemDto] into a [SeerrEpisodeItem].
  static SeerrEpisodeItem toDomain(SeerrEpisodeItemDto dto) {
    final DateTime? parsedAirDate = dto.airDate != null
        ? DateTime.tryParse(dto.airDate!)
        : null;

    return SeerrEpisodeItem(
      seasonNumber: dto.seasonNumber,
      episodeNumber: dto.episodeNumber,
      title: dto.name,
      overview: dto.overview,
      runtimeMinutes: dto.runtime,
      airDate: parsedAirDate,
      stillUrl: _normalizeStillUrl(dto.stillPath),
    );
  }

  static String? _normalizeStillUrl(String? rawStillPath) {
    if (rawStillPath == null) {
      return null;
    }
    final String trimmed = rawStillPath.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '${SeerrCatalogueItemMapper.tmdbPosterBaseUrl}$trimmed';
    }
    return null;
  }
}
