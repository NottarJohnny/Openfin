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
  });
}
