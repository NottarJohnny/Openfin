import 'package:openfin_connector_seerr/src/data/dtos/seerr_cast_member_dto.dart';
import 'package:openfin_connector_seerr/src/data/dtos/seerr_crew_member_dto.dart';
import 'package:openfin_connector_seerr/src/data/mappers/seerr_media_credits_mapper.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrMediaCreditsMapperTest', () {
    // Context: A Seerr movie payload provides crew (Director, Story, Screenplay, Writer), productionCompanies, and unsorted cast.
    // Expected result: Maps directors, prioritizes Screenplay/Writer strictly before Story (deduplicated), maps productionCompanies as studios, and sorts cast ascending by order.
    test(
      'toDomain_movieWithCrewCastAndProductionCompanies_mapsDirectorsPrioritizedWritersStudiosAndOrderedCast',
      () {
        final MediaCredits credits = SeerrMediaCreditsMapper.toDomain(
          isSeries: false,
          createdBy: const <String>[],
          networks: const <String>[],
          productionCompanies: const <String>[
            'A24',
            'a24',
            'Plan B Entertainment',
          ],
          crew: const <SeerrCrewMemberDto>[
            SeerrCrewMemberDto(id: 1, name: 'Story Author', job: 'Story'),
            SeerrCrewMemberDto(
              id: 2,
              name: 'Denis Villeneuve',
              job: 'Director',
            ),
            SeerrCrewMemberDto(
              id: 3,
              name: 'Eric Heisserer',
              job: 'Screenplay',
            ),
            SeerrCrewMemberDto(id: 4, name: 'Ted Chiang', job: 'Writer'),
            SeerrCrewMemberDto(id: 5, name: 'eric heisserer', job: 'Story'),
            SeerrCrewMemberDto(id: 6, name: 'Shawn Levy', job: 'Producer'),
          ],
          cast: const <SeerrCastMemberDto>[
            SeerrCastMemberDto(
              id: 20,
              name: 'Jeremy Renner',
              character: 'Ian Donnelly',
              profilePath: '/renner.jpg',
              order: 1,
            ),
            SeerrCastMemberDto(
              id: 10,
              name: 'Amy Adams',
              character: 'Louise Banks',
              profilePath: '/adams.jpg',
              order: 0,
            ),
          ],
        );

        expect(credits.primaryCrewRole, MediaPrimaryCrewRole.director);
        expect(credits.primaryCrewNames, <String>['Denis Villeneuve']);
        expect(credits.writers, <String>[
          'Eric Heisserer',
          'Ted Chiang',
          'Story Author',
        ]);
        expect(credits.studioRole, MediaStudioRole.studio);
        expect(credits.studios, <String>['A24', 'Plan B Entertainment']);
        expect(credits.cast, hasLength(2));
        expect(credits.cast[0].name, 'Amy Adams');
        expect(credits.cast[0].role, 'Louise Banks');
        expect(credits.cast[1].name, 'Jeremy Renner');
      },
    );

    // Context: A Seerr TV series provides createdBy and networks alongside productionCompanies.
    // Expected result: Maps createdBy with primaryCrewRole=creator and prioritizes networks with studioRole=network.
    test('toDomain_tvWithCreatedByAndNetworks_mapsCreatorsAndNetworks', () {
      final MediaCredits credits = SeerrMediaCreditsMapper.toDomain(
        isSeries: true,
        createdBy: const <String>['Dan Erickson'],
        networks: const <String>['Apple TV+'],
        productionCompanies: const <String>['Red Hour Productions'],
        crew: const <SeerrCrewMemberDto>[
          SeerrCrewMemberDto(id: 1, name: 'Ben Stiller', job: 'Director'),
        ],
        cast: const <SeerrCastMemberDto>[],
      );

      expect(credits.primaryCrewRole, MediaPrimaryCrewRole.creator);
      expect(credits.primaryCrewNames, <String>['Dan Erickson']);
      expect(credits.studioRole, MediaStudioRole.network);
      expect(credits.studios, <String>['Apple TV+']);
    });

    // Context: A Seerr TV series omits createdBy; first case has a crew Showrunner, second case has only a crew Director.
    // Expected result: Falls back first to crew Showrunner/Creator (creator role), then to crew Director (director role).
    test(
      'toDomain_tvWithoutCreatedBy_fallsBackToCrewShowrunnerThenDirector',
      () {
        final MediaCredits showrunnerFallback =
            SeerrMediaCreditsMapper.toDomain(
              isSeries: true,
              createdBy: const <String>[],
              networks: const <String>[],
              productionCompanies: const <String>[],
              crew: const <SeerrCrewMemberDto>[
                SeerrCrewMemberDto(
                  id: 1,
                  name: 'Tony Gilroy',
                  job: 'Showrunner',
                ),
                SeerrCrewMemberDto(id: 2, name: 'Toby Haynes', job: 'Director'),
              ],
              cast: const <SeerrCastMemberDto>[],
            );

        expect(
          showrunnerFallback.primaryCrewRole,
          MediaPrimaryCrewRole.creator,
        );
        expect(showrunnerFallback.primaryCrewNames, <String>['Tony Gilroy']);

        final MediaCredits directorFallback = SeerrMediaCreditsMapper.toDomain(
          isSeries: true,
          createdBy: const <String>[],
          networks: const <String>[],
          productionCompanies: const <String>[],
          crew: const <SeerrCrewMemberDto>[
            SeerrCrewMemberDto(id: 2, name: 'Toby Haynes', job: 'Director'),
          ],
          cast: const <SeerrCastMemberDto>[],
        );

        expect(directorFallback.primaryCrewRole, MediaPrimaryCrewRole.director);
        expect(directorFallback.primaryCrewNames, <String>['Toby Haynes']);
      },
    );

    // Context: A Seerr TV series omits networks and provides productionCompanies.
    // Expected result: Falls back to productionCompanies with studioRole=studio.
    test(
      'toDomain_tvWithoutNetworks_fallsBackToProductionCompaniesAsStudios',
      () {
        final MediaCredits credits = SeerrMediaCreditsMapper.toDomain(
          isSeries: true,
          createdBy: const <String>['Vince Gilligan'],
          networks: const <String>[],
          productionCompanies: const <String>['Sony Pictures Television'],
          crew: const <SeerrCrewMemberDto>[],
          cast: const <SeerrCastMemberDto>[],
        );

        expect(credits.studioRole, MediaStudioRole.studio);
        expect(credits.studios, <String>['Sony Pictures Television']);
      },
    );

    // Context: Seerr cast entries contain null order values and tied integer orders mixed across the array.
    // Expected result: Sorts ordered entries ascending, breaks ties by original server order, and places null orders last preserving their original server order.
    test(
      'toDomain_castWithNullOrdersAndTies_placesNullOrdersLastPreservingServerOrder',
      () {
        final MediaCredits credits = SeerrMediaCreditsMapper.toDomain(
          isSeries: false,
          createdBy: const <String>[],
          networks: const <String>[],
          productionCompanies: const <String>[],
          crew: const <SeerrCrewMemberDto>[],
          cast: const <SeerrCastMemberDto>[
            SeerrCastMemberDto(id: 1, name: 'Null First'),
            SeerrCastMemberDto(id: 2, name: 'Order Two A', order: 2),
            SeerrCastMemberDto(id: 3, name: 'Null Second'),
            SeerrCastMemberDto(id: 4, name: 'Order Zero', order: 0),
            SeerrCastMemberDto(id: 5, name: 'Order Two B', order: 2),
          ],
        );

        expect(
          credits.cast.map((MediaCastMember member) => member.name).toList(),
          <String>[
            'Order Zero',
            'Order Two A',
            'Order Two B',
            'Null First',
            'Null Second',
          ],
        );
      },
    );

    // Context: Seerr cast entries contain TMDB relative profilePath, self-hosted /imageproxy path, and null path.
    // Expected result: Resolves standard TMDB paths to w185 CDN URLs, routes /imageproxy paths through canonicalServerUrl, and keeps null paths null.
    test(
      'toDomain_profilePaths_resolvesTmdbW185AndSelfHostedImageProxyUrls',
      () {
        final MediaCredits credits = SeerrMediaCreditsMapper.toDomain(
          isSeries: false,
          createdBy: const <String>[],
          networks: const <String>[],
          productionCompanies: const <String>[],
          crew: const <SeerrCrewMemberDto>[],
          canonicalServerUrl: 'https://seerr.example.com/subpath',
          cast: const <SeerrCastMemberDto>[
            SeerrCastMemberDto(
              id: 1,
              name: 'TMDB Actor',
              profilePath: '/abc123.jpg',
              order: 0,
            ),
            SeerrCastMemberDto(
              id: 2,
              name: 'Proxied Actor',
              profilePath: '/imageproxy/tmdb/t/p/w185/xyz.jpg',
              order: 1,
            ),
            SeerrCastMemberDto(id: 3, name: 'No Portrait Actor', order: 2),
          ],
        );

        expect(
          credits.cast[0].profileImageUrl,
          'https://image.tmdb.org/t/p/w185/abc123.jpg',
        );
        expect(
          credits.cast[1].profileImageUrl,
          'https://seerr.example.com/subpath/imageproxy/tmdb/t/p/w185/xyz.jpg',
        );
        expect(credits.cast[2].profileImageUrl, isNull);
      },
    );

    // Context: Seerr cast contains duplicate person IDs and 24 distinct actors.
    // Expected result: Deduplicates by person ID and caps the resulting cast list at exactly 20 entries.
    test(
      'toDomain_duplicateCastAndOverTwentyEntries_deduplicatesAndCapsAtTwenty',
      () {
        final List<SeerrCastMemberDto> cast = <SeerrCastMemberDto>[
          const SeerrCastMemberDto(
            id: 99,
            name: 'Lead Actor',
            character: 'Hero',
            order: 0,
          ),
          const SeerrCastMemberDto(
            id: 99,
            name: 'Lead Actor',
            character: 'Hero Duplicate',
            order: 1,
          ),
          for (int index = 0; index < 23; index += 1)
            SeerrCastMemberDto(
              id: 200 + index,
              name: 'Cast Member $index',
              character: 'Role $index',
              order: 10 + index,
            ),
        ];

        final MediaCredits credits = SeerrMediaCreditsMapper.toDomain(
          isSeries: false,
          createdBy: const <String>[],
          networks: const <String>[],
          productionCompanies: const <String>[],
          crew: const <SeerrCrewMemberDto>[],
          cast: cast,
        );

        expect(credits.cast, hasLength(20));
        expect(credits.cast.first.name, 'Lead Actor');
        expect(credits.cast.first.role, 'Hero');
        expect(credits.cast.last.name, 'Cast Member 18');
      },
    );
  });
}
