import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_catalogue/src/l10n/generated/feature_catalogue_localizations_en.dart';
import 'package:feature_catalogue/src/presentation/widgets/detail/catalogue_media_detail_contract_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('CatalogueMediaDetailContractMapperTest', () {
    final FeatureCatalogueLocalizations en = FeatureCatalogueLocalizationsEn();

    const CatalogueSeerrSessionState configuredSession =
        CatalogueSeerrSessionState(
          isConfigured: true,
          serverUrl: 'https://seerr.example.com',
          languageCode: 'en',
          userId: 1,
        );

    final SeerrMediaDetail seriesDetail = SeerrMediaDetail(
      tmdbId: 95396,
      mediaType: SeerrMediaType.tv,
      title: 'Severance',
      seasonCount: 1,
      seasons: const <SeerrSeasonSummary>[
        SeerrSeasonSummary(seasonNumber: 1, name: 'Season 1', episodeCount: 2),
      ],
    );

    final List<SeerrEpisodeItem> episodes = <SeerrEpisodeItem>[
      SeerrEpisodeItem(
        episodeNumber: 1,
        seasonNumber: 1,
        title: 'Good News About Hell',
        overview: 'Full-width synopsis for Seerr episode.',
        runtimeMinutes: 57,
        airDate: DateTime.utc(2022, 2, 18),
      ),
      SeerrEpisodeItem(
        episodeNumber: 2,
        seasonNumber: 1,
        title: 'Upcoming Episode',
        airDate: DateTime.utc(2099, 12, 31),
      ),
    ];

    // Context: A Seerr TV series with an unrequested season and both aired and upcoming episodes is mapped to MediaDetailContract.
    // Expected result: Episode cards adopt the full-width synopsis layout with canWatch==false, empty menuActions (no Play overlay or overflow button), and retain the Request Season 1 quick action.
    test(
      'mapToContract_seerrSeriesEpisodes_omitsPlayOverlayAndMenuActionsAndKeepsRequestSeason',
      () {
        List<int>? requestedSeasons;
        final CatalogueMediaDetailViewState state =
            CatalogueMediaDetailViewState(
              detail: seriesDetail,
              selectedSeasonNumber: 1,
              episodesBySeasonNumber: <int, List<SeerrEpisodeItem>>{
                1: episodes,
              },
            );

        final MediaDetailContract contract =
            CatalogueMediaDetailContractMapper.mapToContract(
              state: state,
              preferences: const MediaDetailDisplayPreferences(),
              session: configuredSession,
              localizations: en,
              onRequestMedia: () {},
              onRequestSpecificSeasons: (List<int> seasons) {
                requestedSeasons = seasons;
              },
              onCancelPendingRequest: (_) {},
              onRemoveMedia: () {},
              onSelectSeason: (_) {},
              onRetryEpisodes: () {},
            );

        final MediaDetailEpisodesSectionData section =
            contract.episodesSection!;
        expect(section.selectedSeasonQuickAction, isNotNull);
        expect(
          section.selectedSeasonQuickAction!.label,
          en.catalogueDetailActionRequestSeason(1),
        );
        section.selectedSeasonQuickAction!.onPressed!();
        expect(requestedSeasons, <int>[1]);

        expect(section.episodes, hasLength(2));
        final MediaDetailEpisodeData aired = section.episodes[0];
        expect(aired.overview, 'Full-width synopsis for Seerr episode.');
        expect(aired.canWatch, isFalse);
        expect(aired.onWatchPressed, isNull);
        expect(aired.menuActions, isEmpty);
        expect(aired.moreActionsTooltip, isNull);
        expect(aired.upcomingBadgeLabel, isNull);

        final MediaDetailEpisodeData upcoming = section.episodes[1];
        expect(upcoming.canWatch, isFalse);
        expect(upcoming.menuActions, isEmpty);
        expect(upcoming.upcomingBadgeLabel, en.catalogueDetailUpcomingBadge);
      },
    );
  });
}
