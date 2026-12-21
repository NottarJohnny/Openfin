import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_media_detail_dto.dart';
import 'jellyfin_image_url_builder.dart';
import 'jellyfin_media_credits_mapper.dart';
import 'jellyfin_media_source_option_mapper.dart';
import 'jellyfin_media_stream_parser.dart';
import 'jellyfin_trailer_mapper.dart';

/// Maps a raw [JellyfinMediaDetailDto] payload into an immutable
/// [JellyfinMediaDetail] domain entity, resolving poster/backdrop URLs,
/// external TMDB/IMDb provider IDs, parsed media streams, and normalized
/// playback progress.
abstract final class JellyfinMediaDetailMapper {
  /// Jellyfin ticks per minute (`10,000,000 ticks/second * 60 seconds`).
  static const int ticksPerMinute = 600000000;

  /// Converts [dto] into a [JellyfinMediaDetail] scoped to
  /// [canonicalServerUrl].
  static JellyfinMediaDetail toDomain({
    required JellyfinMediaDetailDto dto,
    required String canonicalServerUrl,
  }) {
    final bool isSeries = dto.type?.trim().toLowerCase() == 'series';
    final String? tagline = dto.taglines.isNotEmpty ? dto.taglines.first : null;
    final String? posterUrl = JellyfinImageUrlBuilder.buildPrimaryPosterUrl(
      canonicalServerUrl: canonicalServerUrl,
      itemId: dto.id,
      primaryImageTag: dto.primaryImageTag,
    );
    final String? backdropUrl = dto.backdropImageTags.isNotEmpty
        ? JellyfinImageUrlBuilder.buildBackdropUrl(
            canonicalServerUrl: canonicalServerUrl,
            itemId: dto.id,
            backdropImageTag: dto.backdropImageTags.first,
          )
        : null;

    final int? parsedMinutes = _resolveRuntimeMinutes(dto.runTimeTicks);
    final int? runtimeMinutes = isSeries ? null : parsedMinutes;
    final int? averageEpisodeRuntimeMinutes = isSeries ? parsedMinutes : null;
    final int? seasonCount =
        isSeries && dto.childCount != null && dto.childCount! > 0
        ? dto.childCount
        : null;

    final int? endYear = _extractYearFromIsoDate(dto.endDate);
    final JellyfinSeriesStatus seriesStatus = isSeries
        ? _normalizeSeriesStatus(dto.status)
        : JellyfinSeriesStatus.unknown;
    final JellyfinExternalIds externalIds = _extractExternalIds(
      dto.providerIds,
    );
    final JellyfinMediaStreamSummary mediaStreams =
        JellyfinMediaStreamParser.parse(dto.mediaStreams);

    final int unplayedEpisodeCount =
        !isSeries ||
            dto.isPlayed ||
            dto.unplayedItemCount == null ||
            dto.unplayedItemCount! <= 0
        ? 0
        : dto.unplayedItemCount!;

    final double? playbackProgressFraction = isSeries
        ? null
        : _resolvePlaybackProgressFraction(
            isPlayed: dto.isPlayed,
            playedPercentage: dto.playedPercentage,
            playbackPositionTicks: dto.playbackPositionTicks,
            runTimeTicks: dto.runTimeTicks,
          );

    return JellyfinMediaDetail(
      id: dto.id,
      title: dto.name,
      isSeries: isSeries,
      tagline: tagline,
      overview: dto.overview,
      posterUrl: posterUrl,
      backdropUrl: backdropUrl,
      releaseYear: dto.productionYear,
      endYear: endYear,
      runtimeMinutes: runtimeMinutes,
      averageEpisodeRuntimeMinutes: averageEpisodeRuntimeMinutes,
      seasonCount: seasonCount,
      communityRating: dto.communityRating,
      officialRating: dto.officialRating,
      seriesStatus: seriesStatus,
      genres: dto.genres,
      mediaSources: JellyfinMediaSourceOptionMapper.toDomainList(
        dto.mediaSources,
      ),
      mediaStreams: mediaStreams,
      externalIds: externalIds,
      isFavorite: dto.isFavorite,
      isPlayed: dto.isPlayed,
      unplayedEpisodeCount: unplayedEpisodeCount,
      playbackProgressFraction: playbackProgressFraction,
      playbackPositionTicks: dto.playbackPositionTicks ?? 0,
      runtimeTicks: dto.runTimeTicks ?? 0,
      localTrailerCount: dto.localTrailerCount > 0 ? dto.localTrailerCount : 0,
      remoteTrailers: JellyfinTrailerMapper.mapRemoteTrailers(
        dto.remoteTrailers,
      ),
      credits: JellyfinMediaCreditsMapper.toDomain(
        people: dto.people,
        studios: dto.studios,
        isSeries: isSeries,
        canonicalServerUrl: canonicalServerUrl,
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

  static int? _extractYearFromIsoDate(String? rawIsoDate) {
    if (rawIsoDate == null || rawIsoDate.trim().isEmpty) {
      return null;
    }
    final DateTime? parsedDate = DateTime.tryParse(rawIsoDate.trim());
    if (parsedDate == null || parsedDate.year <= 0) {
      return null;
    }
    return parsedDate.year;
  }

  static JellyfinSeriesStatus _normalizeSeriesStatus(String? rawStatus) {
    if (rawStatus == null) {
      return JellyfinSeriesStatus.unknown;
    }
    return switch (rawStatus.trim().toLowerCase()) {
      'continuing' => JellyfinSeriesStatus.continuing,
      'ended' => JellyfinSeriesStatus.ended,
      _ => JellyfinSeriesStatus.unknown,
    };
  }

  /// Extracts TMDB and IMDb identifiers from Jellyfin's `ProviderIds` map
  /// using case-insensitive key lookup (Jellyfin plugins occasionally emit
  /// `Tmdb` vs `tmdb` or `Imdb` vs `imdb`).
  static JellyfinExternalIds _extractExternalIds(
    Map<String, String> providerIds,
  ) {
    int? tmdbId;
    String? imdbId;

    for (final MapEntry<String, String> entry in providerIds.entries) {
      final String normalizedKey = entry.key.trim().toLowerCase();
      final String trimmedValue = entry.value.trim();
      if (trimmedValue.isEmpty) {
        continue;
      }
      if (normalizedKey == 'tmdb') {
        tmdbId = int.tryParse(trimmedValue);
      } else if (normalizedKey == 'imdb') {
        imdbId = trimmedValue;
      }
    }

    if (tmdbId == null && imdbId == null) {
      return JellyfinExternalIds.empty;
    }
    return JellyfinExternalIds(tmdbId: tmdbId, imdbId: imdbId);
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
