import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_episode_item_dto.dart';
import 'jellyfin_image_url_builder.dart';
import 'jellyfin_media_source_option_mapper.dart';

/// Maps raw [JellyfinEpisodeItemDto] payloads into immutable
/// [JellyfinEpisodeItem] domain entities with optimized `16:9` still URLs,
/// normalized playback progress fractions, and ascending episode ordering.
abstract final class JellyfinEpisodeItemMapper {
  /// Jellyfin ticks per minute (`10,000,000 ticks/second * 60 seconds`).
  static const int ticksPerMinute = 600000000;

  /// Converts a raw `Items` JSON list from `GET Shows/{seriesId}/Episodes` or
  /// `GET Shows/NextUp` into a sorted unmodifiable list of
  /// [JellyfinEpisodeItem] entities.
  static List<JellyfinEpisodeItem> toDomainList({
    required List<Object?> rawItems,
    required String canonicalServerUrl,
    required String fallbackSeriesId,
    String? fallbackSeasonId,
  }) {
    final List<JellyfinEpisodeItem> episodes = <JellyfinEpisodeItem>[];
    for (final Object? rawEntry in rawItems) {
      final JellyfinEpisodeItemDto? dto = JellyfinEpisodeItemDto.tryFromJson(
        rawEntry,
      );
      if (dto == null) {
        continue;
      }
      episodes.add(
        toDomain(
          dto: dto,
          canonicalServerUrl: canonicalServerUrl,
          fallbackSeriesId: fallbackSeriesId,
          fallbackSeasonId: fallbackSeasonId,
        ),
      );
    }

    episodes.sort(
      (JellyfinEpisodeItem first, JellyfinEpisodeItem second) =>
          first.episodeNumber.compareTo(second.episodeNumber),
    );

    return List<JellyfinEpisodeItem>.unmodifiable(episodes);
  }

  /// Converts a single [JellyfinEpisodeItemDto] into a [JellyfinEpisodeItem].
  static JellyfinEpisodeItem toDomain({
    required JellyfinEpisodeItemDto dto,
    required String canonicalServerUrl,
    required String fallbackSeriesId,
    String? fallbackSeasonId,
  }) {
    final int? runtimeMinutes = _resolveRuntimeMinutes(dto.runTimeTicks);
    final DateTime? premiereDate = dto.premiereDate != null
        ? DateTime.tryParse(dto.premiereDate!)
        : null;
    final String? thumbnailUrl = JellyfinImageUrlBuilder.buildPrimaryPosterUrl(
      canonicalServerUrl: canonicalServerUrl,
      itemId: dto.id,
      primaryImageTag: dto.primaryImageTag,
      maxWidth: JellyfinImageUrlBuilder.defaultEpisodeStillMaxWidth,
    );
    final double? playbackProgressFraction = _resolvePlaybackProgressFraction(
      isPlayed: dto.isPlayed,
      playedPercentage: dto.playedPercentage,
      playbackPositionTicks: dto.playbackPositionTicks,
      runTimeTicks: dto.runTimeTicks,
    );

    return JellyfinEpisodeItem(
      id: dto.id,
      seriesId: dto.seriesId ?? fallbackSeriesId,
      seasonId: dto.seasonId ?? fallbackSeasonId,
      seasonNumber: dto.parentIndexNumber ?? 0,
      episodeNumber: dto.indexNumber ?? 0,
      title: dto.name,
      overview: dto.overview,
      runtimeMinutes: runtimeMinutes,
      premiereDate: premiereDate,
      thumbnailUrl: thumbnailUrl,
      isPlayed: dto.isPlayed,
      playbackProgressFraction: playbackProgressFraction,
      playbackPositionTicks: dto.playbackPositionTicks ?? 0,
      mediaSources: JellyfinMediaSourceOptionMapper.toDomainList(
        dto.mediaSources,
      ),
    );
  }

  static int? _resolveRuntimeMinutes(int? runTimeTicks) {
    if (runTimeTicks == null || runTimeTicks <= 0) {
      return null;
    }
    final int roundedMinutes = (runTimeTicks / ticksPerMinute).round();
    return roundedMinutes > 0 ? roundedMinutes : 1;
  }

  static double? _resolvePlaybackProgressFraction({
    required bool isPlayed,
    required double? playedPercentage,
    required int? playbackPositionTicks,
    required int? runTimeTicks,
  }) {
    if (isPlayed) {
      return null;
    }

    double? candidateFraction;
    if (playedPercentage != null) {
      candidateFraction = playedPercentage / 100.0;
    } else if (playbackPositionTicks != null &&
        playbackPositionTicks > 0 &&
        runTimeTicks != null &&
        runTimeTicks > 0) {
      candidateFraction = playbackPositionTicks / runTimeTicks;
    }

    if (candidateFraction == null ||
        !candidateFraction.isFinite ||
        candidateFraction <= 0.0 ||
        candidateFraction >= 1.0) {
      return null;
    }
    return candidateFraction;
  }
}
