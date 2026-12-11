import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_season_item_dto.dart';

/// Maps raw Jellyfin season payloads into immutable [JellyfinSeasonItem]
/// domain entities, ordering regular seasons ascending (`1, 2, ...`) and
/// always placing `Specials` (`seasonNumber == 0`) at the end of the list.
abstract final class JellyfinSeasonItemMapper {
  /// Converts a raw `Items` JSON list from `GET Shows/{seriesId}/Seasons` into
  /// a sorted unmodifiable list of [JellyfinSeasonItem] entities.
  static List<JellyfinSeasonItem> toDomainList(List<Object?> rawItems) {
    final List<JellyfinSeasonItem> seasons = <JellyfinSeasonItem>[];
    for (final Object? rawEntry in rawItems) {
      final JellyfinSeasonItemDto? dto = JellyfinSeasonItemDto.tryFromJson(
        rawEntry,
      );
      if (dto == null) {
        continue;
      }
      seasons.add(toDomain(dto));
    }

    // WHY: Jellyfin returns `Specials` with `IndexNumber == 0`, which would
    // sort before `Season 1` under plain numeric ordering. Placing `Specials`
    // (`seasonNumber == 0`) last keeps the horizontal season rail intuitive
    // (`Season 1`, `Season 2`, ..., `Specials`) across both Jellyfin and Seerr.
    seasons.sort(_compareSeasons);

    return List<JellyfinSeasonItem>.unmodifiable(seasons);
  }

  /// Converts a single [JellyfinSeasonItemDto] into a [JellyfinSeasonItem].
  static JellyfinSeasonItem toDomain(JellyfinSeasonItemDto dto) {
    final int seasonNumber = dto.indexNumber ?? 0;
    final int unplayedEpisodeCount =
        dto.isPlayed ||
            dto.unplayedItemCount == null ||
            dto.unplayedItemCount! <= 0
        ? 0
        : dto.unplayedItemCount!;
    final int episodeCount = dto.childCount != null && dto.childCount! > 0
        ? dto.childCount!
        : 0;

    return JellyfinSeasonItem(
      id: dto.id,
      seasonNumber: seasonNumber,
      name: dto.name,
      isPlayed: dto.isPlayed,
      unplayedEpisodeCount: unplayedEpisodeCount,
      episodeCount: episodeCount,
    );
  }

  static int _compareSeasons(
    JellyfinSeasonItem first,
    JellyfinSeasonItem second,
  ) {
    if (first.isSpecials != second.isSpecials) {
      return first.isSpecials ? 1 : -1;
    }
    return first.seasonNumber.compareTo(second.seasonNumber);
  }
}
