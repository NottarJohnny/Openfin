import 'package:openfin_connector_seerr/src/data/dtos/seerr_media_detail_dto.dart';
import 'package:openfin_connector_seerr/src/data/mappers/seerr_media_detail_mapper.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrMediaDetailMapperTest', () {
    // Context: Seerr movie detail JSON includes onUserWatchlist: true and valid metadata.
    // Expected result: Maps onUserWatchlist to SeerrMediaDetail.isOnUserWatchlist = true along with normalized TMDB URLs.
    test('toDomain_onUserWatchlistTrue_setsIsOnUserWatchlistTrue', () {
      final SeerrMediaDetailDto dto = SeerrMediaDetailDto.fromJson(
        <String, Object?>{
          'id': 693134,
          'title': 'Dune: Part Two',
          'posterPath': '/dune2.jpg',
          'backdropPath': '/dune2-bg.jpg',
          'releaseDate': '2024-02-27',
          'runtime': 166,
          'onUserWatchlist': true,
          'mediaInfo': <String, Object?>{'id': 12, 'status': 5},
        },
      );

      final SeerrMediaDetail detail = SeerrMediaDetailMapper.toDomain(
        dto: dto,
        mediaType: SeerrMediaType.movie,
      );

      expect(detail.tmdbId, 693134);
      expect(detail.title, 'Dune: Part Two');
      expect(detail.isOnUserWatchlist, isTrue);
      expect(detail.posterUrl, endsWith('/dune2.jpg'));
      expect(detail.backdropUrl, endsWith('/dune2-bg.jpg'));
      expect(detail.availabilityStatus, SeerrMediaAvailabilityStatus.available);
    });

    // Context: Seerr TV detail JSON omits onUserWatchlist and includes Specials (season 0) before Season 1.
    // Expected result: Defaults isOnUserWatchlist to false and sorts Specials after numbered seasons.
    test(
      'toDomain_missingOnUserWatchlistAndSpecials_defaultsFalseAndSortsSeasons',
      () {
        final SeerrMediaDetailDto dto = SeerrMediaDetailDto.fromJson(
          <String, Object?>{
            'id': 95396,
            'name': 'Severance',
            'firstAirDate': '2022-02-18',
            'numberOfSeasons': 2,
            'seasons': <Object?>[
              <String, Object?>{
                'seasonNumber': 0,
                'name': 'Specials',
                'episodeCount': 2,
              },
              <String, Object?>{
                'seasonNumber': 2,
                'name': 'Season 2',
                'episodeCount': 10,
              },
              <String, Object?>{
                'seasonNumber': 1,
                'name': 'Season 1',
                'episodeCount': 9,
              },
            ],
          },
        );

        final SeerrMediaDetail detail = SeerrMediaDetailMapper.toDomain(
          dto: dto,
          mediaType: SeerrMediaType.tv,
        );

        expect(detail.isOnUserWatchlist, isFalse);
        expect(
          detail.seasons.map((SeerrSeasonSummary s) => s.seasonNumber).toList(),
          <int>[1, 2, 0],
        );
      },
    );

    // Context: Seerr TV detail JSON includes createdBy, networks, productionCompanies, and credits.{crew,cast}.
    // Expected result: SeerrMediaDetailMapper attaches normalized MediaCredits with creators, writers, networks, and ordered cast portrait URLs.
    test('toDomain_fullDetailPayload_attachesMappedCredits', () {
      final SeerrMediaDetailDto dto = SeerrMediaDetailDto.fromJson(
        <String, Object?>{
          'id': 95396,
          'name': 'Severance',
          'firstAirDate': '2022-02-18',
          'createdBy': <Object?>[
            <String, Object?>{'id': 1, 'name': 'Dan Erickson'},
          ],
          'networks': <Object?>[
            <String, Object?>{'id': 2552, 'name': 'Apple TV+'},
          ],
          'productionCompanies': <Object?>[
            <String, Object?>{'id': 10, 'name': 'Red Hour Productions'},
          ],
          'credits': <String, Object?>{
            'crew': <Object?>[
              <String, Object?>{
                'id': 50,
                'name': 'Dan Erickson',
                'job': 'Writer',
              },
              <String, Object?>{
                'id': 51,
                'name': 'Ben Stiller',
                'job': 'Director',
              },
            ],
            'cast': <Object?>[
              <String, Object?>{
                'id': 102,
                'name': 'Britt Lower',
                'character': 'Helly R.',
                'profilePath': '/britt.jpg',
                'order': 1,
              },
              <String, Object?>{
                'id': 101,
                'name': 'Adam Scott',
                'character': 'Mark Scout',
                'profilePath': '/adam.jpg',
                'order': 0,
              },
            ],
          },
        },
      );

      final SeerrMediaDetail detail = SeerrMediaDetailMapper.toDomain(
        dto: dto,
        mediaType: SeerrMediaType.tv,
      );

      expect(detail.credits.primaryCrewRole, MediaPrimaryCrewRole.creator);
      expect(detail.credits.primaryCrewNames, <String>['Dan Erickson']);
      expect(detail.credits.writers, <String>['Dan Erickson']);
      expect(detail.credits.studioRole, MediaStudioRole.network);
      expect(detail.credits.studios, <String>['Apple TV+']);
      expect(detail.credits.cast, hasLength(2));
      expect(detail.credits.cast[0].name, 'Adam Scott');
      expect(detail.credits.cast[0].role, 'Mark Scout');
      expect(
        detail.credits.cast[0].profileImageUrl,
        'https://image.tmdb.org/t/p/w185/adam.jpg',
      );
      expect(detail.credits.cast[1].name, 'Britt Lower');
    });
  });
}
