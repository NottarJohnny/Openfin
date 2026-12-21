import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../support/stub_seerr_catalogue_service.dart';
import '../../../support/stub_seerr_media_detail_service.dart';
import '../../../support/test_catalogue_flags_notifier.dart';

void main() {
  group('CatalogueMediaDetailContainerWidgetTest', () {
    const CatalogueDetailTarget movieTarget = CatalogueDetailTarget(
      tmdbId: 329865,
      mediaType: SeerrMediaType.movie,
    );

    const CatalogueSeerrSessionState adminSession = CatalogueSeerrSessionState(
      isConfigured: true,
      serverUrl: 'https://seerr.example.com',
      sessionCredential: 'connect.sid=admin',
      languageCode: 'en',
      userId: 1,
      userPermissions: SeerrPermissionFlags.admin,
    );

    const CatalogueSeerrSessionState standardUserSession =
        CatalogueSeerrSessionState(
          isConfigured: true,
          serverUrl: 'https://seerr.example.com',
          sessionCredential: 'connect.sid=user',
          languageCode: 'en',
          userId: 7,
          userPermissions: SeerrPermissionFlags.request,
        );

    final NotifierProvider<
      TestCatalogueFlagsNotifier,
      CatalogueFeatureFlagsState
    >
    testFlagsProvider =
        NotifierProvider<
          TestCatalogueFlagsNotifier,
          CatalogueFeatureFlagsState
        >(TestCatalogueFlagsNotifier.new);

    Widget buildHarness({
      required StubSeerrMediaDetailService detailService,
      StubSeerrCatalogueService? catalogueService,
      CatalogueSeerrSessionState session = standardUserSession,
      CatalogueJellyfinCrossLinkResolver? crossLinkResolver,
      ValueChanged<JellyfinCrossLinkMatch>? onOpenOnJellyfin,
      List<GlassSlotEntry> actionSlotEntries = const <GlassSlotEntry>[],
    }) {
      return ProviderScope(
        overrides: [
          seerrMediaDetailServiceProvider.overrideWithValue(detailService),
          if (catalogueService != null)
            seerrCatalogueServiceProvider.overrideWithValue(catalogueService),
          catalogueSeerrSessionProvider.overrideWithValue(session),
          catalogueFeatureFlagsProvider.overrideWith(
            (Ref ref) => ref.watch(testFlagsProvider),
          ),
          if (crossLinkResolver != null)
            catalogueJellyfinCrossLinkResolverProvider.overrideWithValue(
              crossLinkResolver,
            ),
          if (onOpenOnJellyfin != null)
            catalogueOpenOnJellyfinCallbackProvider.overrideWithValue(
              onOpenOnJellyfin,
            ),
          if (actionSlotEntries.isNotEmpty)
            catalogueSlotEntriesProvider.overrideWith(
              (Ref ref, String slotId) => slotId == UiSlotIds.mediaDetailActions
                  ? actionSlotEntries
                  : const <GlassSlotEntry>[],
            ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: FeatureCatalogueLocalizations.supportedLocales,
          localizationsDelegates:
              FeatureCatalogueLocalizations.localizationsDelegates,
          theme: OpenfinThemeBuilder.buildThemeData(
            configuration: const OpenfinThemeConfiguration(),
            brightness: Brightness.dark,
          ),
          home: Scaffold(
            body: GlassDockInsetScope(
              bottomInset: 84,
              child: CatalogueMediaDetailContainerWidget(
                target: movieTarget,
                onOpenIntegrations: () {},
              ),
            ),
          ),
        ),
      );
    }

    // Context: User opens the Request modal and Seerr responds with HTTP 403 Forbidden on /service/radarr.
    // Expected result: Gracefully falls back to the default profile hint without error and submits a default request cleanly.
    testWidgets(
      'requestModal_arrServers403_fallsBackToDefaultProfileWithoutError',
      (WidgetTester tester) async {
        final StubSeerrMediaDetailService detailService =
            StubSeerrMediaDetailService(
              onGetArrServers: (GetSeerrArrServersRequest request) async {
                return CollectionResult<SeerrArrServerConfig>.failure(
                  actionType: request.actionType,
                  status: ResultStatus.unauthorized,
                  error: const OpenfinError(
                    code: OpenfinErrorCodes.seerrInsufficientPermissions,
                    localizationKey: OpenfinErrorLocalizationKeys
                        .seerrInsufficientPermissions,
                    technicalMessage: '403 Forbidden',
                  ),
                );
              },
            );

        await tester.pumpWidget(buildHarness(detailService: detailService));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Request'));
        await tester.pumpAndSettle();

        expect(
          find.text(
            "This request will use your Seerr server's default quality profile.",
          ),
          findsOneWidget,
        );
        expect(find.text('Quality Profile'), findsNothing);

        await tester.tap(find.text('Submit Request'));
        await tester.pumpAndSettle();

        expect(detailService.createdRequests, hasLength(1));
        expect(detailService.createdRequests.single.profileId, isNull);
        expect(detailService.createdRequests.single.arrServerId, isNull);
      },
    );

    // Context: An admin user taps Remove Media on an available Seerr movie and enables "Also delete files from Radarr / Sonarr".
    // Expected result: Opens SeerrAdminRemoveMediaDialogWidget with the file deletion toggle and calls deleteMedia(deleteFiles: true).
    testWidgets(
      'removeAction_adminUser_opensDirectDeleteDialogWithFileToggle',
      (WidgetTester tester) async {
        final StubSeerrMediaDetailService detailService =
            StubSeerrMediaDetailService(
              onGetMovieDetail: (GetSeerrMovieDetailRequest request) async {
                return ObjectResult<SeerrMediaDetail>.success(
                  actionType: request.actionType,
                  data: StubSeerrMediaDetailService.buildDefaultMovieDetail(
                    mediaInfoId: 77,
                    availabilityStatus: SeerrMediaAvailabilityStatus.available,
                  ),
                );
              },
            );

        await tester.pumpWidget(
          buildHarness(detailService: detailService, session: adminSession),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Remove from Seerr'));
        await tester.pumpAndSettle();

        expect(find.text('Remove Arrival?'), findsOneWidget);
        expect(
          find.text('Also delete files from Radarr / Sonarr'),
          findsOneWidget,
        );

        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();

        expect(detailService.deletedMediaRequests, hasLength(1));
        expect(detailService.deletedMediaRequests.single.mediaId, 77);
        expect(detailService.deletedMediaRequests.single.deleteFiles, isTrue);
      },
    );

    // Context: A standard (non-admin) user taps Request Removal on an available Seerr movie and enters an optional note.
    // Expected result: Opens SeerrUserRemovalIssueDialogWidget and submits a prefixed Seerr issue via createIssue.
    testWidgets(
      'removeAction_standardUser_opensRemovalRequestIssueDialogWithNote',
      (WidgetTester tester) async {
        final StubSeerrMediaDetailService detailService =
            StubSeerrMediaDetailService(
              onGetMovieDetail: (GetSeerrMovieDetailRequest request) async {
                return ObjectResult<SeerrMediaDetail>.success(
                  actionType: request.actionType,
                  data: StubSeerrMediaDetailService.buildDefaultMovieDetail(
                    mediaInfoId: 77,
                    availabilityStatus: SeerrMediaAvailabilityStatus.available,
                  ),
                );
              },
            );

        await tester.pumpWidget(buildHarness(detailService: detailService));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Request removal'));
        await tester.pumpAndSettle();

        expect(find.text('Request removal of Arrival?'), findsOneWidget);
        await tester.enterText(
          find.byType(TextField),
          'Already watched, safe to clean up.',
        );
        await tester.tap(find.text('Send Removal Request'));
        await tester.pumpAndSettle();

        expect(detailService.createdIssues, hasLength(1));
        expect(detailService.createdIssues.single.mediaId, 77);
        expect(
          detailService.createdIssues.single.message,
          contains('Already watched, safe to clean up.'),
        );
      },
    );

    // Context: Jellyfin cross-link matches an available movie, then section.detail.jellyfin_cross_link is toggled OFF live.
    // Expected result: "On Jellyfin" badge and "Open on Jellyfin" action button disappear immediately without reloading the detail view.
    testWidgets(
      'crossLinkFlag_toggledOffLive_hidesJellyfinBadgeAndOpenActionImmediately',
      (WidgetTester tester) async {
        final StubSeerrMediaDetailService detailService =
            StubSeerrMediaDetailService(
              onGetMovieDetail: (GetSeerrMovieDetailRequest request) async {
                return ObjectResult<SeerrMediaDetail>.success(
                  actionType: request.actionType,
                  data: StubSeerrMediaDetailService.buildDefaultMovieDetail(
                    mediaInfoId: 77,
                    availabilityStatus: SeerrMediaAvailabilityStatus.available,
                  ),
                );
              },
            );

        JellyfinCrossLinkMatch? openedMatch;

        await tester.pumpWidget(
          buildHarness(
            detailService: detailService,
            crossLinkResolver:
                ({
                  required int tmdbId,
                  required SeerrMediaType mediaType,
                  String? imdbId,
                }) async {
                  return const ObjectResult<JellyfinCrossLinkMatch?>.success(
                    actionType: ResultActionType.fetch,
                    data: JellyfinCrossLinkMatch(
                      jellyfinItemId: 'jf-arrival',
                      isSeries: false,
                      title: 'Arrival',
                    ),
                  );
                },
            onOpenOnJellyfin: (JellyfinCrossLinkMatch match) {
              openedMatch = match;
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('On Jellyfin'), findsOneWidget);
        expect(find.text('Open on Jellyfin'), findsOneWidget);

        await tester.tap(find.text('Open on Jellyfin'));
        await tester.pump();
        expect(openedMatch?.jellyfinItemId, 'jf-arrival');

        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(CatalogueMediaDetailContainerWidget)),
        );
        container
            .read(testFlagsProvider.notifier)
            .setJellyfinCrossLinkEnabled(false);
        await tester.pumpAndSettle();

        expect(find.text('On Jellyfin'), findsNothing);
        expect(find.text('Open on Jellyfin'), findsNothing);
        expect(find.text('Arrival'), findsOneWidget);
      },
    );

    // Context: An injected detail action slot throws a runtime error while rendering inside CatalogueMediaDetailContainerWidget.
    // Expected result: ModuleErrorBoundaryWidget catches the exception and renders the fallback card without crashing the surrounding detail shell.
    testWidgets(
      'detailErrorBoundary_throwingVariant_rendersFallbackWithoutCrashingShell',
      (WidgetTester tester) async {
        final StubSeerrMediaDetailService detailService =
            StubSeerrMediaDetailService();

        await tester.pumpWidget(
          buildHarness(
            detailService: detailService,
            actionSlotEntries: <GlassSlotEntry>[
              GlassSlotEntry(
                id: 'crashing.detail.action',
                title: 'Crashing Action',
                priority: 1,
                builder: (BuildContext context) {
                  throw StateError('Simulated detail action crash');
                },
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isA<StateError>());
        expect(find.text('Arrival'), findsOneWidget);
        expect(find.text('Unable to load catalogue'), findsOneWidget);
      },
    );

    // Context: User taps Add to Wishlist and then Remove from Wishlist inside Media Detail.
    // Expected result: Calls Seerr addToWatchlist and removeFromWatchlist APIs, toggles the action tooltip, and displays localized confirmation banners.
    testWidgets(
      'wishlistAction_tapAddAndRemove_callsSeerrWatchlistApiAndShowsFeedbackBanner',
      (WidgetTester tester) async {
        final StubSeerrMediaDetailService detailService =
            StubSeerrMediaDetailService();
        final StubSeerrCatalogueService catalogueService =
            StubSeerrCatalogueService();

        await tester.pumpWidget(
          buildHarness(
            detailService: detailService,
            catalogueService: catalogueService,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Add to Wishlist'), findsOneWidget);

        await tester.tap(find.byTooltip('Add to Wishlist'));
        await tester.pumpAndSettle();

        expect(catalogueService.addWatchlistRequests, hasLength(1));
        expect(find.byTooltip('Remove from Wishlist'), findsOneWidget);
        expect(find.text('Added to your Seerr wishlist.'), findsWidgets);

        await tester.tap(find.byTooltip('Remove from Wishlist'));
        await tester.pumpAndSettle();

        expect(catalogueService.removeWatchlistRequests, hasLength(1));
        expect(find.byTooltip('Add to Wishlist'), findsOneWidget);
        expect(find.text('Removed from your Seerr wishlist.'), findsWidgets);
      },
    );

    // Context: Seerr movie detail includes a prioritized YouTube trailer while capability.detail.trailers is enabled, then toggled OFF live.
    // Expected result: Shows the "Watch Trailer" CTA and invokes the fullscreen trailer callback when enabled; hides "Watch Trailer" immediately when capability.detail.trailers is toggled OFF.
    testWidgets(
      'watchTrailerAction_trailerPresentAndCapabilityToggled_showsThenHidesLive',
      (WidgetTester tester) async {
        final MediaTrailerSource trailer = MediaTrailerSource(
          id: 'tFMo3UJ4B4g',
          origin: MediaTrailerOrigin.youtube,
          kind: MediaTrailerKind.trailer,
          name: 'Official Trailer',
          isOfficial: true,
          languageCode: 'en',
          youtubeVideoKey: 'tFMo3UJ4B4g',
          externalLaunchUrl: 'https://www.youtube.com/watch?v=tFMo3UJ4B4g',
        );
        final StubSeerrMediaDetailService
        detailService = StubSeerrMediaDetailService(
          onGetMovieDetail: (GetSeerrMovieDetailRequest request) async {
            return ObjectResult<SeerrMediaDetail>.success(
              actionType: request.actionType,
              data: SeerrMediaDetail(
                tmdbId: 329865,
                mediaType: SeerrMediaType.movie,
                title: 'Arrival',
                overview:
                    'A linguist works to communicate with extraterrestrials.',
                releaseYear: 2016,
                runtimeMinutes: 116,
                trailers: <MediaTrailerSource>[trailer],
              ),
            );
          },
        );

        TrailerPlaybackIntent? launchedIntent;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              seerrMediaDetailServiceProvider.overrideWithValue(detailService),
              catalogueSeerrSessionProvider.overrideWithValue(
                standardUserSession,
              ),
              catalogueFeatureFlagsProvider.overrideWith(
                (Ref ref) => ref.watch(testFlagsProvider),
              ),
              catalogueOpenTrailerCallbackProvider.overrideWithValue((
                TrailerPlaybackIntent intent,
              ) async {
                launchedIntent = intent;
              }),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              supportedLocales: FeatureCatalogueLocalizations.supportedLocales,
              localizationsDelegates:
                  FeatureCatalogueLocalizations.localizationsDelegates,
              theme: OpenfinThemeBuilder.buildThemeData(
                configuration: const OpenfinThemeConfiguration(),
                brightness: Brightness.dark,
              ),
              home: Scaffold(
                body: GlassDockInsetScope(
                  bottomInset: 84,
                  child: CatalogueMediaDetailContainerWidget(
                    target: movieTarget,
                    onOpenIntegrations: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Watch Trailer'), findsOneWidget);

        await tester.ensureVisible(find.text('Watch Trailer'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Watch Trailer'));
        await tester.pump();
        expect(launchedIntent, isNotNull);
        expect(launchedIntent!.mediaTitle, equals('Arrival'));
        expect(launchedIntent!.trailer.youtubeVideoKey, equals('tFMo3UJ4B4g'));

        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(CatalogueMediaDetailContainerWidget)),
        );
        container
            .read(testFlagsProvider.notifier)
            .setFlags(
              const CatalogueFeatureFlagsState(
                isDetailTrailersEnabled: false,
                isBackgroundTrailerAutoplayEnabled: false,
              ),
            );
        await tester.pumpAndSettle();

        expect(find.text('Watch Trailer'), findsNothing);
      },
    );

    // Context: Seerr movie detail includes populated MediaCredits while capability.detail.credits is ON, then toggled OFF -> ON live.
    // Expected result: Credits block and Cast rail render initially, disappear immediately with zero refetch when toggled OFF, and reappear when toggled back ON.
    testWidgets(
      'build_hotToggleCapabilityDetailCreditsOff_hidesCreditsSectionLive',
      (WidgetTester tester) async {
        int fetchCount = 0;
        final StubSeerrMediaDetailService
        detailService = StubSeerrMediaDetailService(
          onGetMovieDetail: (GetSeerrMovieDetailRequest request) async {
            fetchCount += 1;
            return ObjectResult<SeerrMediaDetail>.success(
              actionType: request.actionType,
              data: SeerrMediaDetail(
                tmdbId: 329865,
                mediaType: SeerrMediaType.movie,
                title: 'Arrival',
                overview:
                    'A linguist works to communicate with extraterrestrials.',
                releaseYear: 2016,
                runtimeMinutes: 116,
                credits: MediaCredits(
                  primaryCrewNames: const <String>['Denis Villeneuve'],
                  writers: const <String>['Eric Heisserer'],
                  studios: const <String>['21 Laps Entertainment'],
                  cast: const <MediaCastMember>[
                    MediaCastMember(
                      id: '10',
                      name: 'Amy Adams',
                      role: 'Louise Banks',
                    ),
                  ],
                ),
              ),
            );
          },
        );

        await tester.pumpWidget(buildHarness(detailService: detailService));
        await tester.pumpAndSettle();

        expect(fetchCount, 1);
        expect(find.byType(MediaDetailCreditsSectionWidget), findsOneWidget);
        expect(find.text('Amy Adams'), findsOneWidget);
        expect(find.text('Louise Banks'), findsOneWidget);

        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(CatalogueMediaDetailContainerWidget)),
        );
        container
            .read(testFlagsProvider.notifier)
            .setFlags(
              const CatalogueFeatureFlagsState(isDetailCreditsEnabled: false),
            );
        await tester.pumpAndSettle();

        expect(find.byType(MediaDetailCreditsSectionWidget), findsNothing);
        expect(find.text('Amy Adams'), findsNothing);
        expect(fetchCount, 1);

        container
            .read(testFlagsProvider.notifier)
            .setFlags(CatalogueFeatureFlagsState.allEnabled);
        await tester.pumpAndSettle();

        expect(find.byType(MediaDetailCreditsSectionWidget), findsOneWidget);
        expect(find.text('Amy Adams'), findsOneWidget);
        expect(fetchCount, 1);
      },
    );
  });
}
