import 'dart:collection';

import 'package:openfin_core/openfin_core.dart';

import '../dtos/seerr_media_detail_dto.dart';
import '../dtos/seerr_media_request_dto.dart';
import '../dtos/seerr_season_summary_dto.dart';
import 'seerr_catalogue_item_mapper.dart';
import 'seerr_media_credits_mapper.dart';
import 'seerr_related_video_mapper.dart';

/// Maps raw [SeerrMediaDetailDto] and [SeerrMediaRequestDto] payloads into
/// immutable [SeerrMediaDetail] and [SeerrMediaRequestSummary] domain
/// entities.
///
/// Normalizes TMDB poster/backdrop URLs, merges per-season availability
/// statuses, deduplicates original/spoken language codes, and sorts TV series
/// seasons ascending with `Specials` (`seasonNumber == 0`) always placed last.
abstract final class SeerrMediaDetailMapper {
  /// Converts [dto] into a [SeerrMediaDetail] for [mediaType].
  ///
  /// Throws a [FormatException] when the payload lacks a displayable title.
  static SeerrMediaDetail toDomain({
    required SeerrMediaDetailDto dto,
    required SeerrMediaType mediaType,
    String? canonicalServerUrl,
  }) {
    final bool isSeries = mediaType == SeerrMediaType.tv;
    final String? resolvedTitle = isSeries
        ? (dto.name ?? dto.title)
        : (dto.title ?? dto.name);
    if (resolvedTitle == null || resolvedTitle.trim().isEmpty) {
      throw const FormatException(
        'Seerr media detail response is missing a non-empty title or name.',
      );
    }

    final int? releaseYear = _parseYear(
      isSeries
          ? (dto.firstAirDate ?? dto.releaseDate)
          : (dto.releaseDate ?? dto.firstAirDate),
    );
    final int? endYear = isSeries ? _parseYear(dto.lastAirDate) : null;

    final int? runtimeMinutes =
        !isSeries && dto.runtime != null && dto.runtime! > 0
        ? dto.runtime
        : null;
    final int? averageEpisodeRuntimeMinutes = isSeries
        ? _computeAverageRuntime(dto.episodeRunTime)
        : null;

    final List<SeerrSeasonSummary> seasons = isSeries
        ? _mapAndSortSeasons(dto.seasons)
        : const <SeerrSeasonSummary>[];

    final int? seasonCount = isSeries
        ? _resolveSeasonCount(
            reportedNumberOfSeasons: dto.numberOfSeasons,
            mappedSeasons: seasons,
          )
        : null;

    final List<SeerrMediaRequestSummary> requests = dto.requests
        .map(mapRequestDto)
        .toList(growable: false);

    return SeerrMediaDetail(
      tmdbId: dto.id,
      imdbId: dto.imdbId,
      mediaInfoId: dto.mediaInfoId,
      mediaType: mediaType,
      title: resolvedTitle.trim(),
      tagline: dto.tagline,
      overview: dto.overview,
      posterUrl: SeerrCatalogueItemMapper.resolveArtworkUrl(
        rawPath: dto.posterPath,
        tmdbBaseUrl: SeerrCatalogueItemMapper.tmdbPosterBaseUrl,
        canonicalServerUrl: canonicalServerUrl,
      ),
      backdropUrl: SeerrCatalogueItemMapper.resolveArtworkUrl(
        rawPath: dto.backdropPath,
        tmdbBaseUrl: SeerrCatalogueItemMapper.tmdbBackdropBaseUrl,
        canonicalServerUrl: canonicalServerUrl,
      ),
      releaseYear: releaseYear,
      endYear: endYear,
      runtimeMinutes: runtimeMinutes,
      averageEpisodeRuntimeMinutes: averageEpisodeRuntimeMinutes,
      seasonCount: seasonCount,
      voteAverage: dto.voteAverage,
      contentRating: dto.contentRating,
      seriesStatus: dto.status,
      genres: dto.genres,
      spokenLanguages: _mergeSpokenLanguages(
        originalLanguage: dto.originalLanguage,
        spokenLanguages: dto.spokenLanguages,
      ),
      availabilityStatus: SeerrCatalogueItemMapper.mapAvailabilityStatus(
        dto.mediaInfoStatus,
      ),
      isOnUserWatchlist: dto.onUserWatchlist,
      requests: requests,
      seasons: seasons,
      trailers: SeerrRelatedVideoMapper.toDomainList(dto.relatedVideos),
      credits: SeerrMediaCreditsMapper.toDomain(
        isSeries: isSeries,
        createdBy: dto.createdBy,
        networks: dto.networks,
        productionCompanies: dto.productionCompanies,
        crew: dto.crew,
        cast: dto.cast,
        canonicalServerUrl: canonicalServerUrl,
      ),
    );
  }

  /// Converts a [SeerrMediaRequestDto] into an immutable
  /// [SeerrMediaRequestSummary].
  static SeerrMediaRequestSummary mapRequestDto(SeerrMediaRequestDto dto) {
    return SeerrMediaRequestSummary(
      requestId: dto.id,
      status: dto.status,
      is4k: dto.is4k,
      requestedByUserId: dto.requestedByUserId,
      seasonNumbers: dto.seasonNumbers,
    );
  }

  /// Maps raw season DTOs into [SeerrSeasonSummary] entities sorted ascending
  /// by `seasonNumber`, always placing `Specials` (`seasonNumber == 0`) last.
  static List<SeerrSeasonSummary> _mapAndSortSeasons(
    List<SeerrSeasonSummaryDto> rawSeasons,
  ) {
    final List<SeerrSeasonSummary> seasons = rawSeasons
        .map(
          (SeerrSeasonSummaryDto seasonDto) => SeerrSeasonSummary(
            seasonNumber: seasonDto.seasonNumber,
            name: seasonDto.name,
            episodeCount: seasonDto.episodeCount,
            airDate: seasonDto.airDate,
            availabilityStatus: SeerrCatalogueItemMapper.mapAvailabilityStatus(
              seasonDto.mediaInfoStatus,
            ),
          ),
        )
        .toList();

    // WHY: TMDB/Seerr lists `Specials` (`seasonNumber == 0`) before `Season 1`.
    // Moving `Specials` to the end keeps the horizontal season pill rail
    // consistent with Jellyfin (`Season 1`, `Season 2`, ..., `Specials`).
    seasons.sort((SeerrSeasonSummary first, SeerrSeasonSummary second) {
      if (first.isSpecials != second.isSpecials) {
        return first.isSpecials ? 1 : -1;
      }
      return first.seasonNumber.compareTo(second.seasonNumber);
    });

    return List<SeerrSeasonSummary>.unmodifiable(seasons);
  }

  static int? _resolveSeasonCount({
    required int? reportedNumberOfSeasons,
    required List<SeerrSeasonSummary> mappedSeasons,
  }) {
    if (reportedNumberOfSeasons != null && reportedNumberOfSeasons > 0) {
      return reportedNumberOfSeasons;
    }
    final int regularCount = mappedSeasons
        .where((SeerrSeasonSummary season) => !season.isSpecials)
        .length;
    return regularCount > 0 ? regularCount : null;
  }

  /// Combines `originalLanguage` (placed first when present) with
  /// `spokenLanguages` into a deduplicated lowercase ISO 639-1 list.
  static List<String> _mergeSpokenLanguages({
    required String? originalLanguage,
    required List<String> spokenLanguages,
  }) {
    final LinkedHashSet<String> uniqueCodes = LinkedHashSet<String>();
    if (originalLanguage != null && originalLanguage.trim().isNotEmpty) {
      uniqueCodes.add(originalLanguage.trim().toLowerCase());
    }
    for (final String code in spokenLanguages) {
      final String normalized = code.trim().toLowerCase();
      if (normalized.isNotEmpty) {
        uniqueCodes.add(normalized);
      }
    }
    return List<String>.unmodifiable(uniqueCodes);
  }

  static int? _computeAverageRuntime(List<int> runtimes) {
    if (runtimes.isEmpty) {
      return null;
    }
    int totalMinutes = 0;
    for (final int minutes in runtimes) {
      totalMinutes += minutes;
    }
    final int average = (totalMinutes / runtimes.length).round();
    return average > 0 ? average : null;
  }

  static int? _parseYear(String? rawDate) {
    if (rawDate == null || rawDate.length < 4) {
      return null;
    }
    return int.tryParse(rawDate.substring(0, 4));
  }
}
