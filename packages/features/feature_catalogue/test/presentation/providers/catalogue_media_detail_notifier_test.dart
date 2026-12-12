import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../support/stub_seerr_catalogue_service.dart';
import '../../support/stub_seerr_media_detail_service.dart';

void main() {
  group('CatalogueMediaDetailNotifierTest', () {
    const CatalogueDetailTarget movieTarget = CatalogueDetailTarget(
      tmdbId: 329865,
      mediaType: SeerrMediaType.movie,
    );

    const CatalogueSeerrSessionState validSession = CatalogueSeerrSessionState(
      isConfigured: true,
      serverUrl: 'https://seerr.example.com',
      sessionCredential: 'connect.sid=user-session',
      languageCode: 'en',
      userId: 7,
      userPermissions: SeerrPermissionFlags.request,
    );

    Future<void> flushAsync() async {
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    }

    // Context: User toggles wishlist ON then OFF for a loaded movie detail.
    // Expected result: Calls addToWatchlist then removeFromWatchlist, sets actionSuccessKey, and updates the live My Wishlist rail without manual refresh.
    test(
      'toggleWatchlist_addAndRemoveSuccess_updatesStateAndSyncsWatchlistRail',
      () async {
        final StubSeerrMediaDetailService detailService =
            StubSeerrMediaDetailService();
        final StubSeerrCatalogueService catalogueService =
            StubSeerrCatalogueService();

        final ProviderContainer container = ProviderContainer(
          overrides: [
            seerrMediaDetailServiceProvider.overrideWithValue(detailService),
            seerrCatalogueServiceProvider.overrideWithValue(catalogueService),
            catalogueSeerrSessionProvider.overrideWithValue(validSession),
            catalogueFeatureFlagsProvider.overrideWithValue(
              CatalogueFeatureFlagsState.allEnabled,
            ),
          ],
        );
        addTearDown(container.dispose);

        container.listen(
          catalogueForYouRailProvider(CatalogueForYouRailId.watchlist),
          (_, _) {},
          fireImmediately: true,
        );
        container.listen(
          catalogueMediaDetailProvider(movieTarget),
          (_, _) {},
          fireImmediately: true,
        );
        await flushAsync();

        final CatalogueMediaDetailNotifier detailNotifier = container.read(
          catalogueMediaDetailProvider(movieTarget).notifier,
        );

        final bool added = await detailNotifier.toggleWatchlist();
        expect(added, isTrue);
        expect(catalogueService.addWatchlistRequests, hasLength(1));
        expect(
          container
              .read(catalogueMediaDetailProvider(movieTarget))
              .isOnWatchlist,
          isTrue,
        );
        expect(
          container
              .read(catalogueMediaDetailProvider(movieTarget))
              .actionSuccessKey,
          'watchlist_added',
        );
        expect(
          container
              .read(
                catalogueForYouRailProvider(CatalogueForYouRailId.watchlist),
              )
              .items
              .map((SeerrCatalogueItem item) => item.tmdbId),
          contains(329865),
        );

        final bool removed = await detailNotifier.toggleWatchlist();
        expect(removed, isTrue);
        expect(catalogueService.removeWatchlistRequests, hasLength(1));
        expect(
          container
              .read(catalogueMediaDetailProvider(movieTarget))
              .isOnWatchlist,
          isFalse,
        );
        expect(
          container
              .read(catalogueMediaDetailProvider(movieTarget))
              .actionSuccessKey,
          'watchlist_removed',
        );
        expect(
          container
              .read(
                catalogueForYouRailProvider(CatalogueForYouRailId.watchlist),
              )
              .items,
          isEmpty,
        );
      },
    );

    // Context: addToWatchlist fails with HTTP 401 Unauthorized.
    // Expected result: Reverts isOnWatchlist back to false, marks isAuthExpired=true, and exposes actionError.
    test(
      'toggleWatchlist_apiFailure_revertsToggleAndSetsActionError',
      () async {
        final StubSeerrMediaDetailService detailService =
            StubSeerrMediaDetailService();
        final StubSeerrCatalogueService catalogueService =
            StubSeerrCatalogueService(
              onAddToWatchlist: (AddSeerrWatchlistItemRequest request) async {
                return ActionResult.failure(
                  actionType: request.actionType,
                  status: ResultStatus.unauthorized,
                  error: const OpenfinError(
                    code: OpenfinErrorCodes.seerrSessionExpired,
                    localizationKey:
                        OpenfinErrorLocalizationKeys.seerrSessionExpired,
                    technicalMessage: 'Session expired',
                  ),
                );
              },
            );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            seerrMediaDetailServiceProvider.overrideWithValue(detailService),
            seerrCatalogueServiceProvider.overrideWithValue(catalogueService),
            catalogueSeerrSessionProvider.overrideWithValue(validSession),
            catalogueFeatureFlagsProvider.overrideWithValue(
              CatalogueFeatureFlagsState.allEnabled,
            ),
          ],
        );
        addTearDown(container.dispose);

        container.listen(
          catalogueMediaDetailProvider(movieTarget),
          (_, _) {},
          fireImmediately: true,
        );
        await flushAsync();

        final bool succeeded = await container
            .read(catalogueMediaDetailProvider(movieTarget).notifier)
            .toggleWatchlist();

        final CatalogueMediaDetailViewState state = container.read(
          catalogueMediaDetailProvider(movieTarget),
        );

        expect(succeeded, isFalse);
        expect(state.isOnWatchlist, isFalse);
        expect(state.isTogglingWatchlist, isFalse);
        expect(state.isAuthExpired, isTrue);
        expect(state.actionError, isNotNull);
      },
    );

    // Context: User submits a new Seerr media request while the My Recent Requests rail is mounted.
    // Expected result: Succeeds and triggers a fresh getUserRequests call on catalogueForYouRailProvider(CatalogueForYouRailId.recentRequests).
    test('submitMediaRequest_onSuccess_refreshesRecentRequestsRail', () async {
      final StubSeerrMediaDetailService detailService =
          StubSeerrMediaDetailService();
      final StubSeerrCatalogueService catalogueService =
          StubSeerrCatalogueService();

      final ProviderContainer container = ProviderContainer(
        overrides: [
          seerrMediaDetailServiceProvider.overrideWithValue(detailService),
          seerrCatalogueServiceProvider.overrideWithValue(catalogueService),
          catalogueSeerrSessionProvider.overrideWithValue(validSession),
          catalogueFeatureFlagsProvider.overrideWithValue(
            CatalogueFeatureFlagsState.allEnabled,
          ),
        ],
      );
      addTearDown(container.dispose);

      container.listen(
        catalogueForYouRailProvider(CatalogueForYouRailId.recentRequests),
        (_, _) {},
        fireImmediately: true,
      );
      container.listen(
        catalogueMediaDetailProvider(movieTarget),
        (_, _) {},
        fireImmediately: true,
      );
      await flushAsync();

      final int initialUserRequestsCount =
          catalogueService.userRequestsCalls.length;
      expect(initialUserRequestsCount, greaterThanOrEqualTo(1));

      final bool submitted = await container
          .read(catalogueMediaDetailProvider(movieTarget).notifier)
          .submitMediaRequest(is4k: false);
      await flushAsync();

      expect(submitted, isTrue);
      expect(detailService.createdRequests, hasLength(1));
      expect(
        catalogueService.userRequestsCalls.length,
        greaterThan(initialUserRequestsCount),
      );
    });

    // Context: User cancels a pending Seerr media request while the My Recent Requests rail is mounted.
    // Expected result: Succeeds and triggers a fresh getUserRequests call on catalogueForYouRailProvider(CatalogueForYouRailId.recentRequests).
    test(
      'cancelPendingRequest_onSuccess_refreshesRecentRequestsRail',
      () async {
        final List<CancelSeerrMediaRequest> cancelledRequests =
            <CancelSeerrMediaRequest>[];
        final StubSeerrMediaDetailService detailService =
            StubSeerrMediaDetailService(
              onCancelMediaRequest: (CancelSeerrMediaRequest request) async {
                cancelledRequests.add(request);
                return ActionResult.success(actionType: request.actionType);
              },
            );
        final StubSeerrCatalogueService catalogueService =
            StubSeerrCatalogueService();

        final ProviderContainer container = ProviderContainer(
          overrides: [
            seerrMediaDetailServiceProvider.overrideWithValue(detailService),
            seerrCatalogueServiceProvider.overrideWithValue(catalogueService),
            catalogueSeerrSessionProvider.overrideWithValue(validSession),
            catalogueFeatureFlagsProvider.overrideWithValue(
              CatalogueFeatureFlagsState.allEnabled,
            ),
          ],
        );
        addTearDown(container.dispose);

        container.listen(
          catalogueForYouRailProvider(CatalogueForYouRailId.recentRequests),
          (_, _) {},
          fireImmediately: true,
        );
        container.listen(
          catalogueMediaDetailProvider(movieTarget),
          (_, _) {},
          fireImmediately: true,
        );
        await flushAsync();

        final int initialUserRequestsCount =
            catalogueService.userRequestsCalls.length;
        expect(initialUserRequestsCount, greaterThanOrEqualTo(1));

        final bool cancelled = await container
            .read(catalogueMediaDetailProvider(movieTarget).notifier)
            .cancelPendingRequest(501);
        await flushAsync();

        expect(cancelled, isTrue);
        expect(cancelledRequests, hasLength(1));
        expect(cancelledRequests.single.requestId, 501);
        expect(
          catalogueService.userRequestsCalls.length,
          greaterThan(initialUserRequestsCount),
        );
      },
    );
  });
}
