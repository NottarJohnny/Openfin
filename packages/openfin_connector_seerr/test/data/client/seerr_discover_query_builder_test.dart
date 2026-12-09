import 'package:openfin_connector_seerr/src/data/client/seerr_discover_query_builder.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrDiscoverQueryBuilderTest', () {
    // Context: Building Seerr discovery query parameters for Movies with releaseDate sort and year/rating/runtime bounds.
    // Expected result: Emits primary_release_date sort key and primaryReleaseDateGte/Lte date parameters alongside all core bounds.
    test('buildQueryParameters_movieFilters_usesPrimaryReleaseDateKeys', () {
      const DiscoverSeerrCatalogueRequest request =
          DiscoverSeerrCatalogueRequest(
            serverUrl: 'https://seerr.example.com',
            sessionCredential: 'connect.sid=abc',
            mediaType: SeerrMediaType.movie,
            page: 2,
            languageCode: 'en',
            filters: SeerrCatalogueFilterCriteria(
              sortField: SeerrCatalogueSortField.releaseDate,
              genreId: 28,
              releaseYearFrom: 2015,
              releaseYearTo: 2024,
              minVoteAverage: 7.0,
              maxVoteAverage: 9.5,
              minVoteCount: 200,
              minRuntimeMinutes: 90,
              maxRuntimeMinutes: 160,
            ),
          );

      final Map<String, Object?> params =
          SeerrDiscoverQueryBuilder.buildQueryParameters(request);

      expect(params['page'], 2);
      expect(params['sortBy'], 'primary_release_date.desc');
      expect(params['genre'], 28);
      expect(params['primaryReleaseDateGte'], '2015-01-01');
      expect(params['primaryReleaseDateLte'], '2024-12-31');
      expect(params.containsKey('firstAirDateGte'), isFalse);
      expect(params.containsKey('firstAirDateLte'), isFalse);
      expect(params['voteAverageGte'], 7.0);
      expect(params['voteAverageLte'], 9.5);
      expect(params['voteCountGte'], 200);
      expect(params['withRuntimeGte'], 90);
      expect(params['withRuntimeLte'], 160);
    });

    // Context: Building Seerr discovery query parameters for TV series with releaseDate ascending sort and year bounds.
    // Expected result: Emits first_air_date.asc sort key and firstAirDateGte/Lte date parameters without movie release keys.
    test('buildQueryParameters_tvFilters_usesFirstAirDateKeys', () {
      const DiscoverSeerrCatalogueRequest request =
          DiscoverSeerrCatalogueRequest(
            serverUrl: 'https://seerr.example.com',
            sessionCredential: 'connect.sid=abc',
            mediaType: SeerrMediaType.tv,
            languageCode: 'en',
            filters: SeerrCatalogueFilterCriteria(
              sortField: SeerrCatalogueSortField.releaseDate,
              sortOrder: SortOrder.ascending,
              genreId: 10765,
              releaseYearFrom: 2018,
              releaseYearTo: 2023,
            ),
          );

      final Map<String, Object?> params =
          SeerrDiscoverQueryBuilder.buildQueryParameters(request);

      expect(params['sortBy'], 'first_air_date.asc');
      expect(params['genre'], 10765);
      expect(params['firstAirDateGte'], '2018-01-01');
      expect(params['firstAirDateLte'], '2023-12-31');
      expect(params.containsKey('primaryReleaseDateGte'), isFalse);
      expect(params.containsKey('primaryReleaseDateLte'), isFalse);
    });

    // Context: Request specifies French UI locale and Japanese originalLanguage filter.
    // Expected result: Forwards trimmed language and originalLanguage query parameters cleanly.
    test('buildQueryParameters_forwardsLocaleAndOriginalLanguage', () {
      const DiscoverSeerrCatalogueRequest request =
          DiscoverSeerrCatalogueRequest(
            serverUrl: 'https://seerr.example.com',
            sessionCredential: 'connect.sid=abc',
            mediaType: SeerrMediaType.movie,
            languageCode: ' fr ',
            filters: SeerrCatalogueFilterCriteria(originalLanguage: ' ja '),
          );

      final Map<String, Object?> params =
          SeerrDiscoverQueryBuilder.buildQueryParameters(request);

      expect(params['language'], 'fr');
      expect(params['originalLanguage'], 'ja');
      expect(params['sortBy'], 'popularity.desc');
    });
  });
}
