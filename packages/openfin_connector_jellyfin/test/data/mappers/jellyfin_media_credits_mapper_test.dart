import 'package:openfin_connector_jellyfin/src/data/dtos/jellyfin_person_dto.dart';
import 'package:openfin_connector_jellyfin/src/data/mappers/jellyfin_media_credits_mapper.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinMediaCreditsMapperTest', () {
    const String canonicalServerUrl = 'https://media.example.com';

    // Context: A Jellyfin movie provides People entries for Director, Writer, Actor, and ignored Producer plus Studios.
    // Expected result: toDomain maps primaryCrewRole=director, directors, writers, studios, and actor cast with portrait URLs.
    test(
      'toDomain_movieWithPeopleAndStudios_mapsDirectorsWritersStudiosAndCast',
      () {
        const List<JellyfinPersonDto> people = <JellyfinPersonDto>[
          JellyfinPersonDto(
            id: 'dir-1',
            name: 'Denis Villeneuve',
            type: 'Director',
          ),
          JellyfinPersonDto(id: 'wri-1', name: 'Jon Spaihts', type: 'Writer'),
          JellyfinPersonDto(
            id: 'wri-2',
            name: 'Denis Villeneuve',
            type: 'Writer',
          ),
          JellyfinPersonDto(
            id: 'prod-1',
            name: 'Mary Parent',
            type: 'Producer',
          ),
          JellyfinPersonDto(
            id: 'act-1',
            name: 'Timothée Chalamet',
            role: 'Paul Atreides',
            type: 'Actor',
            primaryImageTag: 'tag-timothee',
          ),
          JellyfinPersonDto(
            id: 'act-2',
            name: 'Zendaya',
            role: 'Chani',
            type: 'Actor',
            primaryImageTag: 'tag-zendaya',
          ),
        ];

        final MediaCredits credits = JellyfinMediaCreditsMapper.toDomain(
          people: people,
          studios: const <String>['Legendary Pictures', 'Warner Bros.'],
          isSeries: false,
          canonicalServerUrl: canonicalServerUrl,
        );

        expect(credits.primaryCrewRole, MediaPrimaryCrewRole.director);
        expect(credits.primaryCrewNames, <String>['Denis Villeneuve']);
        expect(credits.writers, <String>['Jon Spaihts', 'Denis Villeneuve']);
        expect(credits.studioRole, MediaStudioRole.studio);
        expect(credits.studios, <String>['Legendary Pictures', 'Warner Bros.']);
        expect(credits.cast, hasLength(2));
        expect(credits.cast[0].name, 'Timothée Chalamet');
        expect(credits.cast[0].role, 'Paul Atreides');
        expect(
          credits.cast[0].profileImageUrl,
          'https://media.example.com/Items/act-1/Images/Primary'
          '?maxWidth=300&quality=85&tag=tag-timothee',
        );
        expect(credits.cast[1].name, 'Zendaya');
        expect(credits.cast[1].role, 'Chani');
      },
    );

    // Context: A Jellyfin TV series includes both Creator and Director entries in People[].
    // Expected result: toDomain prefers Creators over Directors and sets primaryCrewRole to creator.
    test('toDomain_seriesWithCreators_prefersCreatorsOverDirectors', () {
      const List<JellyfinPersonDto> people = <JellyfinPersonDto>[
        JellyfinPersonDto(id: 'c-1', name: 'Dan Erickson', type: 'Creator'),
        JellyfinPersonDto(id: 'd-1', name: 'Ben Stiller', type: 'Director'),
      ];

      final MediaCredits credits = JellyfinMediaCreditsMapper.toDomain(
        people: people,
        studios: const <String>['Apple TV+'],
        isSeries: true,
        canonicalServerUrl: canonicalServerUrl,
      );

      expect(credits.primaryCrewRole, MediaPrimaryCrewRole.creator);
      expect(credits.primaryCrewNames, <String>['Dan Erickson']);
    });

    // Context: A Jellyfin TV series omits Creator entries and only lists Directors in People[].
    // Expected result: toDomain falls back to Directors and switches primaryCrewRole to director so labels stay accurate.
    test('toDomain_seriesWithoutCreators_fallsBackToDirectorsRole', () {
      const List<JellyfinPersonDto> people = <JellyfinPersonDto>[
        JellyfinPersonDto(id: 'd-1', name: 'Ben Stiller', type: 'Director'),
        JellyfinPersonDto(id: 'd-2', name: 'Aoife McArdle', type: 'Director'),
      ];

      final MediaCredits credits = JellyfinMediaCreditsMapper.toDomain(
        people: people,
        studios: const <String>[],
        isSeries: true,
        canonicalServerUrl: canonicalServerUrl,
      );

      expect(credits.primaryCrewRole, MediaPrimaryCrewRole.director);
      expect(credits.primaryCrewNames, <String>[
        'Ben Stiller',
        'Aoife McArdle',
      ]);
    });

    // Context: Jellyfin actors are missing either Id or PrimaryImageTag (or have whitespace-only values).
    // Expected result: toDomain keeps the cast members while omitting profileImageUrl (null) to avoid guaranteed 404 requests.
    test('toDomain_actorMissingIdOrImageTag_omitsPortraitUrl', () {
      const List<JellyfinPersonDto> people = <JellyfinPersonDto>[
        JellyfinPersonDto(
          id: 'act-no-tag',
          name: 'Actor Without Tag',
          role: 'Role A',
          type: 'Actor',
        ),
        JellyfinPersonDto(
          name: 'Actor Without Id',
          role: 'Role B',
          type: 'Actor',
          primaryImageTag: 'tag-orphan',
        ),
        JellyfinPersonDto(
          id: '   ',
          name: 'Actor Blank Id',
          type: 'Actor',
          primaryImageTag: '   ',
        ),
      ];

      final MediaCredits credits = JellyfinMediaCreditsMapper.toDomain(
        people: people,
        studios: const <String>[],
        isSeries: false,
        canonicalServerUrl: canonicalServerUrl,
      );

      expect(credits.cast, hasLength(3));
      expect(credits.cast[0].profileImageUrl, isNull);
      expect(credits.cast[1].profileImageUrl, isNull);
      expect(credits.cast[2].profileImageUrl, isNull);
    });

    // Context: A Jellyfin actor has both Id and PrimaryImageTag and the Jellyfin server is hosted under a /jellyfin reverse-proxy subpath.
    // Expected result: toDomain emits a subpath-preserving portrait URL with maxWidth=300, quality=85, and the tag query parameter.
    test(
      'toDomain_actorWithIdAndImageTagUnderReverseProxySubpath_buildsSubpathSafePortraitUrl',
      () {
        const List<JellyfinPersonDto> people = <JellyfinPersonDto>[
          JellyfinPersonDto(
            id: 'person-42',
            name: 'Rebecca Ferguson',
            role: 'Lady Jessica',
            type: 'Actor',
            primaryImageTag: 'portrait-tag-99',
          ),
        ];

        final MediaCredits credits = JellyfinMediaCreditsMapper.toDomain(
          people: people,
          studios: const <String>[],
          isSeries: false,
          canonicalServerUrl: 'https://media.example.com/jellyfin',
        );

        expect(credits.cast, hasLength(1));
        expect(
          credits.cast.single.profileImageUrl,
          'https://media.example.com/jellyfin/Items/person-42/Images/Primary'
          '?maxWidth=300&quality=85&tag=portrait-tag-99',
        );
      },
    );

    // Context: Jellyfin payload contains case-insensitive duplicate crew/studio names, duplicate actors, and 24 distinct actors.
    // Expected result: toDomain deduplicates crew/studios case-insensitively and caps cast at 20 unique entries.
    test(
      'toDomain_duplicateNamesAndOverTwentyActors_deduplicatesAndCapsCastAtTwenty',
      () {
        final List<JellyfinPersonDto> people = <JellyfinPersonDto>[
          const JellyfinPersonDto(name: 'Christopher Nolan', type: 'Director'),
          const JellyfinPersonDto(name: 'christopher nolan', type: 'Director'),
          const JellyfinPersonDto(
            id: 'dup-1',
            name: 'Cillian Murphy',
            role: 'Oppenheimer',
            type: 'Actor',
          ),
          const JellyfinPersonDto(
            id: 'dup-1',
            name: 'Cillian Murphy',
            role: 'Duplicate',
            type: 'Actor',
          ),
          for (int index = 0; index < 23; index += 1)
            JellyfinPersonDto(
              id: 'extra-$index',
              name: 'Actor $index',
              role: 'Character $index',
              type: 'Actor',
            ),
        ];

        final MediaCredits credits = JellyfinMediaCreditsMapper.toDomain(
          people: people,
          studios: const <String>['Syncopy', 'syncopy', 'Universal Pictures'],
          isSeries: false,
          canonicalServerUrl: canonicalServerUrl,
        );

        expect(credits.primaryCrewNames, <String>['Christopher Nolan']);
        expect(credits.studios, <String>['Syncopy', 'Universal Pictures']);
        expect(credits.cast, hasLength(20));
        expect(credits.cast.first.name, 'Cillian Murphy');
        expect(credits.cast.last.name, 'Actor 18');
      },
    );
  });
}
