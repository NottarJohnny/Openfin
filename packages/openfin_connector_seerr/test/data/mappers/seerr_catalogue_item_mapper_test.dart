import 'package:openfin_connector_seerr/src/data/dtos/seerr_catalogue_item_dto.dart';
import 'package:openfin_connector_seerr/src/data/mappers/seerr_catalogue_item_mapper.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrCatalogueItemMapperTest', () {
    // Context: Mapping a complete movie DTO containing a relative TMDB poster path, backdrop path, and available status code (5).
    // Expected result: Produces a SeerrCatalogueItem with normalized TMDB HTTPS poster/backdrop URLs, parsed release year, and available status.
    test('toDomain_movieWithAvailability_mapsAllFieldsAndTmdbPosterUrl', () {
      const SeerrCatalogueItemDto dto = SeerrCatalogueItemDto(
        id: 693134,
        mediaType: 'movie',
        title: 'Dune: Part Two',
        overview: 'Follow the mythic journey of Paul Atreides.',
        posterPath: '/1pdfLvkbY9ohJlCjQH2CZjjYVvJ.jpg',
        backdropPath: '/xOMo8BRK7PfcJv9JCnx7s5hj0PX.jpg',
        voteAverage: 8.3,
        voteCount: 5400,
        releaseDate: '2024-02-27',
        genreIds: <int>[878, 12],
        originalLanguage: 'en',
        mediaInfoStatus: 5,
      );

      final SeerrCatalogueItem? item = SeerrCatalogueItemMapper.tryToDomain(
        dto,
      );

      expect(item, isNotNull);
      expect(item!.tmdbId, 693134);
      expect(item.mediaType, SeerrMediaType.movie);
      expect(item.title, 'Dune: Part Two');
      expect(item.overview, 'Follow the mythic journey of Paul Atreides.');
      expect(
        item.posterUrl,
        'https://image.tmdb.org/t/p/w500/1pdfLvkbY9ohJlCjQH2CZjjYVvJ.jpg',
      );
      expect(
        item.backdropUrl,
        'https://image.tmdb.org/t/p/w780/xOMo8BRK7PfcJv9JCnx7s5hj0PX.jpg',
      );
      expect(item.voteAverage, 8.3);
      expect(item.voteCount, 5400);
      expect(item.releaseDate, '2024-02-27');
      expect(item.releaseYear, 2024);
      expect(item.genreIds, <int>[878, 12]);
      expect(item.originalLanguage, 'en');
      expect(item.availabilityStatus, SeerrMediaAvailabilityStatus.available);
    });

    // Context: Multi-search returns a TMDB person entry (mediaType: 'person').
    // Expected result: tryToDomain returns null so non-media person entries are excluded from the catalogue grid.
    test('toDomain_searchPersonEntry_returnsNull', () {
      const SeerrCatalogueItemDto personDto = SeerrCatalogueItemDto(
        id: 525,
        mediaType: 'person',
        name: 'Christopher Nolan',
      );

      final SeerrCatalogueItem? item = SeerrCatalogueItemMapper.tryToDomain(
        personDto,
        fallbackMediaType: SeerrMediaType.movie,
      );

      expect(item, isNull);
    });

    // Context: Mapping TV series DTOs with Seerr mediaInfo status codes 2, 3, 4, and 5 (plus null/1 unknown).
    // Expected result: Maps status codes cleanly to pending, requested, partiallyAvailable, available, and unknown.
    test(
      'toDomain_tvSeriesAvailabilityStatuses_mapsPendingRequestedPartialAvailable',
      () {
        SeerrCatalogueItem mapWithStatus(int? statusCode) {
          final SeerrCatalogueItemDto dto = SeerrCatalogueItemDto(
            id: 1396,
            mediaType: 'tv',
            name: 'Breaking Bad',
            firstAirDate: '2008-01-20',
            mediaInfoStatus: statusCode,
          );
          return SeerrCatalogueItemMapper.tryToDomain(dto)!;
        }

        expect(
          mapWithStatus(2).availabilityStatus,
          SeerrMediaAvailabilityStatus.pending,
        );
        expect(
          mapWithStatus(3).availabilityStatus,
          SeerrMediaAvailabilityStatus.requested,
        );
        expect(
          mapWithStatus(4).availabilityStatus,
          SeerrMediaAvailabilityStatus.partiallyAvailable,
        );
        expect(
          mapWithStatus(5).availabilityStatus,
          SeerrMediaAvailabilityStatus.available,
        );
        expect(
          mapWithStatus(1).availabilityStatus,
          SeerrMediaAvailabilityStatus.unknown,
        );
        expect(
          mapWithStatus(null).availabilityStatus,
          SeerrMediaAvailabilityStatus.unknown,
        );
        expect(mapWithStatus(5).mediaType, SeerrMediaType.tv);
        expect(mapWithStatus(5).releaseYear, 2008);
      },
    );

    // Context: Seerr returns self-hosted /imageproxy/ and /avatarproxy/ paths alongside standard TMDB /poster.jpg paths while connected over the loopback capability bridge.
    // Expected result: Self-hosted proxy paths resolve against the verified loopback capability wire URL while standard TMDB paths stay on the HTTPS TMDB CDN.
    test(
      'tryToDomain_seerrImageProxyPathInVpnMode_resolvesAgainstLoopbackBridgeUrl',
      () {
        const String bridgeToken =
            'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
        const String seerrWireUrl =
            'http://127.0.0.1:54999/t/$bridgeToken/seerr/seerr';

        const SeerrCatalogueItemDto proxiedDto = SeerrCatalogueItemDto(
          id: 101,
          mediaType: 'movie',
          title: 'Interstellar',
          posterPath: '/imageproxy/tmdb/t/p/w500/interstellar.jpg',
          backdropPath: '/xOMo8BRK7PfcJv9JCnx7s5hj0PX.jpg',
          mediaInfoStatus: 5,
        );

        final SeerrCatalogueItem? mapped = SeerrCatalogueItemMapper.tryToDomain(
          proxiedDto,
          canonicalServerUrl: seerrWireUrl,
        );

        expect(mapped, isNotNull);
        expect(
          mapped!.posterUrl,
          '$seerrWireUrl/imageproxy/tmdb/t/p/w500/interstellar.jpg',
        );
        expect(
          mapped.backdropUrl,
          'https://image.tmdb.org/t/p/w780/xOMo8BRK7PfcJv9JCnx7s5hj0PX.jpg',
        );
        expect(
          SeerrCatalogueItemMapper.resolveArtworkUrl(
            rawPath: '/avatarproxy/user-7.png',
            tmdbBaseUrl: SeerrCatalogueItemMapper.tmdbPosterBaseUrl,
            canonicalServerUrl: seerrWireUrl,
          ),
          '$seerrWireUrl/avatarproxy/user-7.png',
        );
      },
    );
  });
}
