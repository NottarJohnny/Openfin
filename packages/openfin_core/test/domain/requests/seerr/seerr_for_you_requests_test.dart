import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrForYouRequestsTest', () {
    const String secretCookie = 'connect.sid=super-secret-session-cookie';
    const String serverUrl = 'https://seerr.example.com';

    // Context: Creating a GetSeerrUpcomingMediaRequest with default pagination.
    // Expected result: Uses fetch actionType, default page=1/pageSize=20, supports value equality, and redacts sessionCredential in toString().
    test(
      'getSeerrUpcomingMediaRequest_defaultsAndRedaction_matchesContract',
      () {
        const GetSeerrUpcomingMediaRequest first = GetSeerrUpcomingMediaRequest(
          serverUrl: serverUrl,
          sessionCredential: secretCookie,
          mediaType: SeerrMediaType.movie,
          languageCode: 'en',
        );
        const GetSeerrUpcomingMediaRequest identicalCopy =
            GetSeerrUpcomingMediaRequest(
              serverUrl: serverUrl,
              sessionCredential: secretCookie,
              mediaType: SeerrMediaType.movie,
              languageCode: 'en',
            );

        expect(first.actionType, ResultActionType.fetch);
        expect(first.page, PaginatedRequest.defaultPage);
        expect(first.pageSize, 20);
        expect(first, equals(identicalCopy));
        expect(first.hashCode, equals(identicalCopy.hashCode));
        expect(first.toString(), isNot(contains(secretCookie)));
        expect(
          first.toString(),
          contains(SeerrSessionCredentials.redactedSecretPlaceholder),
        );
      },
    );

    // Context: Creating a GetSeerrRecommendationsRequest for a TV seed title.
    // Expected result: Stores tmdbId and mediaType, supports value equality, and redacts sessionCredential in toString().
    test(
      'getSeerrRecommendationsRequest_equalityAndRedaction_matchesContract',
      () {
        const GetSeerrRecommendationsRequest first =
            GetSeerrRecommendationsRequest(
              serverUrl: serverUrl,
              sessionCredential: secretCookie,
              mediaType: SeerrMediaType.tv,
              tmdbId: 1396,
              languageCode: 'fr',
              page: 2,
            );
        const GetSeerrRecommendationsRequest copy =
            GetSeerrRecommendationsRequest(
              serverUrl: serverUrl,
              sessionCredential: secretCookie,
              mediaType: SeerrMediaType.tv,
              tmdbId: 1396,
              languageCode: 'fr',
              page: 2,
            );

        expect(first.actionType, ResultActionType.fetch);
        expect(first.tmdbId, 1396);
        expect(first.page, 2);
        expect(first, equals(copy));
        expect(first.hashCode, equals(copy.hashCode));
        expect(first.toString(), isNot(contains(secretCookie)));
        expect(
          first.toString(),
          contains(SeerrSessionCredentials.redactedSecretPlaceholder),
        );
      },
    );

    // Context: Creating a GetSeerrUserWatchlistRequest for a specific userId.
    // Expected result: Preserves userId and pagination, supports equality, and redacts sessionCredential in toString().
    test(
      'getSeerrUserWatchlistRequest_equalityAndRedaction_matchesContract',
      () {
        const GetSeerrUserWatchlistRequest first = GetSeerrUserWatchlistRequest(
          serverUrl: serverUrl,
          sessionCredential: secretCookie,
          userId: 42,
          languageCode: 'en',
        );
        const GetSeerrUserWatchlistRequest copy = GetSeerrUserWatchlistRequest(
          serverUrl: serverUrl,
          sessionCredential: secretCookie,
          userId: 42,
          languageCode: 'en',
        );

        expect(first.actionType, ResultActionType.fetch);
        expect(first.userId, 42);
        expect(first, equals(copy));
        expect(first.hashCode, equals(copy.hashCode));
        expect(first.toString(), isNot(contains(secretCookie)));
        expect(
          first.toString(),
          contains(SeerrSessionCredentials.redactedSecretPlaceholder),
        );
      },
    );

    // Context: Creating a GetSeerrUserRequestsRequest scoped to a signed-in userId.
    // Expected result: Preserves userId, supports equality, and redacts sessionCredential in toString().
    test(
      'getSeerrUserRequestsRequest_equalityAndRedaction_matchesContract',
      () {
        const GetSeerrUserRequestsRequest first = GetSeerrUserRequestsRequest(
          serverUrl: serverUrl,
          sessionCredential: secretCookie,
          userId: 7,
          languageCode: 'fr',
          pageSize: 15,
        );
        const GetSeerrUserRequestsRequest copy = GetSeerrUserRequestsRequest(
          serverUrl: serverUrl,
          sessionCredential: secretCookie,
          userId: 7,
          languageCode: 'fr',
          pageSize: 15,
        );

        expect(first.actionType, ResultActionType.fetch);
        expect(first.userId, 7);
        expect(first.pageSize, 15);
        expect(first, equals(copy));
        expect(first.hashCode, equals(copy.hashCode));
        expect(first.toString(), isNot(contains(secretCookie)));
        expect(
          first.toString(),
          contains(SeerrSessionCredentials.redactedSecretPlaceholder),
        );
      },
    );

    // Context: Creating an AddSeerrWatchlistItemRequest for a movie title.
    // Expected result: Uses create actionType, preserves payload fields, supports equality, and redacts sessionCredential in toString().
    test(
      'addSeerrWatchlistItemRequest_createActionAndRedaction_matchesContract',
      () {
        const AddSeerrWatchlistItemRequest first = AddSeerrWatchlistItemRequest(
          serverUrl: serverUrl,
          sessionCredential: secretCookie,
          tmdbId: 693134,
          mediaType: SeerrMediaType.movie,
          title: 'Dune: Part Two',
        );
        const AddSeerrWatchlistItemRequest copy = AddSeerrWatchlistItemRequest(
          serverUrl: serverUrl,
          sessionCredential: secretCookie,
          tmdbId: 693134,
          mediaType: SeerrMediaType.movie,
          title: 'Dune: Part Two',
        );

        expect(first.actionType, ResultActionType.create);
        expect(first, equals(copy));
        expect(first.hashCode, equals(copy.hashCode));
        expect(first.toString(), isNot(contains(secretCookie)));
        expect(
          first.toString(),
          contains(SeerrSessionCredentials.redactedSecretPlaceholder),
        );
      },
    );

    // Context: Creating a RemoveSeerrWatchlistItemRequest for a TV title.
    // Expected result: Uses delete actionType, preserves tmdbId/mediaType, supports equality, and redacts sessionCredential in toString().
    test(
      'removeSeerrWatchlistItemRequest_deleteActionAndRedaction_matchesContract',
      () {
        const RemoveSeerrWatchlistItemRequest first =
            RemoveSeerrWatchlistItemRequest(
              serverUrl: serverUrl,
              sessionCredential: secretCookie,
              tmdbId: 94997,
              mediaType: SeerrMediaType.tv,
            );
        const RemoveSeerrWatchlistItemRequest copy =
            RemoveSeerrWatchlistItemRequest(
              serverUrl: serverUrl,
              sessionCredential: secretCookie,
              tmdbId: 94997,
              mediaType: SeerrMediaType.tv,
            );

        expect(first.actionType, ResultActionType.delete);
        expect(first, equals(copy));
        expect(first.hashCode, equals(copy.hashCode));
        expect(first.toString(), isNot(contains(secretCookie)));
        expect(
          first.toString(),
          contains(SeerrSessionCredentials.redactedSecretPlaceholder),
        );
      },
    );

    // Context: Calling the 6 new For You methods on UnconfiguredSeerrCatalogueService.
    // Expected result: Every method returns a structured failure with seerrConnectorNotConfigured instead of throwing.
    test(
      'unconfiguredSeerrCatalogueService_forYouMethods_returnNotConfiguredFailure',
      () async {
        const UnconfiguredSeerrCatalogueService service =
            UnconfiguredSeerrCatalogueService();

        final CollectionResult<SeerrCatalogueItem> upcomingResult =
            await service.getUpcomingMedia(
              const GetSeerrUpcomingMediaRequest(
                serverUrl: serverUrl,
                sessionCredential: secretCookie,
                mediaType: SeerrMediaType.movie,
                languageCode: 'en',
              ),
            );
        final CollectionResult<SeerrCatalogueItem> recommendationsResult =
            await service.getRecommendations(
              const GetSeerrRecommendationsRequest(
                serverUrl: serverUrl,
                sessionCredential: secretCookie,
                mediaType: SeerrMediaType.movie,
                tmdbId: 100,
                languageCode: 'en',
              ),
            );
        final CollectionResult<SeerrCatalogueItem> watchlistResult =
            await service.getUserWatchlist(
              const GetSeerrUserWatchlistRequest(
                serverUrl: serverUrl,
                sessionCredential: secretCookie,
                userId: 1,
                languageCode: 'en',
              ),
            );
        final CollectionResult<SeerrCatalogueItem> userRequestsResult =
            await service.getUserRequests(
              const GetSeerrUserRequestsRequest(
                serverUrl: serverUrl,
                sessionCredential: secretCookie,
                userId: 1,
                languageCode: 'en',
              ),
            );
        final ActionResult addResult = await service.addToWatchlist(
          const AddSeerrWatchlistItemRequest(
            serverUrl: serverUrl,
            sessionCredential: secretCookie,
            tmdbId: 100,
            mediaType: SeerrMediaType.movie,
            title: 'Dune',
          ),
        );
        final ActionResult removeResult = await service.removeFromWatchlist(
          const RemoveSeerrWatchlistItemRequest(
            serverUrl: serverUrl,
            sessionCredential: secretCookie,
            tmdbId: 100,
            mediaType: SeerrMediaType.movie,
          ),
        );

        for (final BaseResult result in <BaseResult>[
          upcomingResult,
          recommendationsResult,
          watchlistResult,
          userRequestsResult,
          addResult,
          removeResult,
        ]) {
          expect(result.isFailure, isTrue);
          expect(
            result.error?.code,
            OpenfinErrorCodes.seerrConnectorNotConfigured,
          );
        }
      },
    );
  });
}
