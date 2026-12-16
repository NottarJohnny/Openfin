import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

import '../dtos/seerr_media_detail_dto.dart';
import '../mappers/seerr_media_detail_mapper.dart';
import 'seerr_api_paths.dart';

/// Hydrates minimal Seerr media references (`tmdbId` + `mediaType`) into full
/// [SeerrCatalogueItem] entries via `GET api/v1/movie/{id}` or
/// `GET api/v1/tv/{id}` using bounded parallel batches.
///
/// // WHY: Seerr's `GET api/v1/user/{userId}/requests` returns `MediaRequest`
/// // rows whose nested `media` object contains `tmdbId`, `mediaType`, and
/// // `status` while omitting `title`, `posterPath`, and `backdropPath`. Some
/// // Seerr/Jellyseerr builds also omit artwork or `mediaInfo` on
/// // `GET api/v1/user/{userId}/watchlist`. Hydrating in bounded batches of 4
/// // keeps rails fast without overwhelming self-hosted Seerr instances or
/// // TMDB upstream rate limits, and gracefully skips individual `404` items
/// // removed from TMDB rather than failing the entire discovery rail.
abstract final class SeerrMediaMetadataHydrator {
  /// Maximum number of concurrent detail hydration requests dispatched per
  /// batch.
  static const int maxConcurrentHydrations = 4;

  static const String _cookieHeaderName = 'Cookie';

  /// Hydrates [targets] in bounded batches of [maxConcurrentHydrations],
  /// preserving the caller's original order and dropping items whose detail
  /// lookup returns `404` or fails to parse.
  static Future<List<SeerrCatalogueItem>> hydrateTargets({
    required Dio dioClient,
    required String sessionCookie,
    required String languageCode,
    required List<
      ({
        int tmdbId,
        SeerrMediaType mediaType,
        SeerrMediaAvailabilityStatus fallbackStatus,
      })
    >
    targets,
    String? canonicalServerUrl,
  }) async {
    if (targets.isEmpty) {
      return const <SeerrCatalogueItem>[];
    }

    final List<SeerrCatalogueItem> hydratedItems = <SeerrCatalogueItem>[];
    final String trimmedLanguage = languageCode.trim();

    for (
      int batchStart = 0;
      batchStart < targets.length;
      batchStart += maxConcurrentHydrations
    ) {
      final int batchEnd = batchStart + maxConcurrentHydrations > targets.length
          ? targets.length
          : batchStart + maxConcurrentHydrations;
      final List<
        ({
          int tmdbId,
          SeerrMediaType mediaType,
          SeerrMediaAvailabilityStatus fallbackStatus,
        })
      >
      batch = targets.sublist(batchStart, batchEnd);

      final List<SeerrCatalogueItem?> batchResults =
          await Future.wait<SeerrCatalogueItem?>(
            batch.map(
              (
                ({
                  int tmdbId,
                  SeerrMediaType mediaType,
                  SeerrMediaAvailabilityStatus fallbackStatus,
                })
                target,
              ) => _hydrateSingleTarget(
                dioClient: dioClient,
                sessionCookie: sessionCookie,
                languageCode: trimmedLanguage,
                tmdbId: target.tmdbId,
                mediaType: target.mediaType,
                fallbackStatus: target.fallbackStatus,
                canonicalServerUrl: canonicalServerUrl,
              ),
            ),
          );

      for (final SeerrCatalogueItem? hydratedItem in batchResults) {
        if (hydratedItem != null) {
          hydratedItems.add(hydratedItem);
        }
      }
    }

    return List<SeerrCatalogueItem>.unmodifiable(hydratedItems);
  }

  static Future<SeerrCatalogueItem?> _hydrateSingleTarget({
    required Dio dioClient,
    required String sessionCookie,
    required String languageCode,
    required int tmdbId,
    required SeerrMediaType mediaType,
    required SeerrMediaAvailabilityStatus fallbackStatus,
    String? canonicalServerUrl,
  }) async {
    final String endpointPath = mediaType == SeerrMediaType.movie
        ? SeerrApiPaths.movieDetail(tmdbId)
        : SeerrApiPaths.tvDetail(tmdbId);

    try {
      final Response<Object?> response = await dioClient.get<Object?>(
        endpointPath,
        queryParameters: <String, Object?>{
          if (languageCode.isNotEmpty) 'language': languageCode,
        },
        options: Options(
          headers: <String, Object?>{_cookieHeaderName: sessionCookie},
        ),
      );
      final SeerrMediaDetailDto detailDto = SeerrMediaDetailDto.fromJson(
        response.data,
      );
      final SeerrMediaDetail detail = SeerrMediaDetailMapper.toDomain(
        dto: detailDto,
        mediaType: mediaType,
        canonicalServerUrl: canonicalServerUrl,
      );
      // WHY: Drop hydrated entries that resolve without a usable display title
      // so a partial or corrupted TMDB detail response never renders a blank
      // card or breaks the rest of the rail.
      if (detail.title.trim().isEmpty) {
        return null;
      }
      final SeerrMediaAvailabilityStatus resolvedStatus =
          detail.availabilityStatus != SeerrMediaAvailabilityStatus.unknown
          ? detail.availabilityStatus
          : fallbackStatus;

      return SeerrCatalogueItem(
        tmdbId: detail.tmdbId,
        mediaType: detail.mediaType,
        title: detail.title,
        overview: detail.overview,
        posterUrl: detail.posterUrl,
        backdropUrl: detail.backdropUrl,
        voteAverage: detail.voteAverage,
        releaseYear: detail.releaseYear,
        availabilityStatus: resolvedStatus,
      );
    } on DioException catch (dioException) {
      // WHY: Propagate authentication failures (`401`/`403`) so the rail
      // surfaces an auth-expired recovery prompt, while skipping individual
      // `404`/transient per-item hydration errors gracefully.
      final int? statusCode = dioException.response?.statusCode;
      if (statusCode == 401 || statusCode == 403) {
        rethrow;
      }
      return null;
    } on FormatException {
      return null;
    } on TypeError {
      // WHY: Guard against unexpected JSON field types in an individual TMDB
      // detail payload so one malformed item never fails the entire rail.
      return null;
    }
  }
}
